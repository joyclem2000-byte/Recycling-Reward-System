;; title: reward-mechanism
;; version: 1.0.0
;; summary: Token-based reward system for environmental waste management activities
;; description: This contract manages the distribution of EcoTokens as rewards for verified
;;              waste disposal and recycling activities, implementing a comprehensive reward
;;              structure based on environmental impact and user engagement.

;; Error constants
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_INSUFFICIENT_BALANCE (err u201))
(define-constant ERR_INVALID_AMOUNT (err u202))
(define-constant ERR_REWARD_ALREADY_CLAIMED (err u203))
(define-constant ERR_ACTIVITY_NOT_VERIFIED (err u204))
(define-constant ERR_REWARD_POOL_EMPTY (err u205))
(define-constant ERR_INVALID_MULTIPLIER (err u206))
(define-constant ERR_REWARD_EXPIRED (err u207))
(define-constant ERR_USER_SUSPENDED (err u208))
(define-constant ERR_DAILY_LIMIT_EXCEEDED (err u209))

;; Token constants
(define-constant TOKEN_NAME "EcoToken")
(define-constant TOKEN_SYMBOL "ECO")
(define-constant TOKEN_DECIMALS u6)
(define-constant TOKEN_MAX_SUPPLY u1000000000000) ;; 1 million tokens with 6 decimals

;; Reward calculation constants
(define-constant BASE_REWARD_MULTIPLIER u100)
(define-constant STREAK_BONUS_MULTIPLIER u150)
(define-constant VERIFICATION_BONUS u50)
(define-constant WEEKLY_BONUS_THRESHOLD u5)
(define-constant MONTHLY_BONUS_THRESHOLD u20)
(define-constant DAILY_REWARD_LIMIT u10000) ;; Max tokens per user per day

;; Reward tiers and multipliers
(define-constant BRONZE_TIER_THRESHOLD u1000)
(define-constant SILVER_TIER_THRESHOLD u5000)
(define-constant GOLD_TIER_THRESHOLD u15000)
(define-constant PLATINUM_TIER_THRESHOLD u50000)

(define-constant BRONZE_MULTIPLIER u110)
(define-constant SILVER_MULTIPLIER u125)
(define-constant GOLD_MULTIPLIER u150)
(define-constant PLATINUM_MULTIPLIER u200)

;; Time constants
(define-constant BLOCKS_PER_DAY u144)
(define-constant BLOCKS_PER_WEEK u1008)
(define-constant BLOCKS_PER_MONTH u4320)

;; Contract owner
(define-constant CONTRACT_OWNER tx-sender)

;; Token supply and distribution tracking
(define-data-var total-supply uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var total-unique-recipients uint u0)
(define-data-var reward-pool-balance uint u0)
(define-data-var daily-reward-budget uint u50000)
(define-data-var reward-distribution-active bool true)

;; Token balances
(define-map token-balances
  principal
  {
    balance: uint,
    last-updated: uint,
    total-earned: uint,
    total-spent: uint,
    tier: (string-ascii 10),
    tier-updated: uint
  }
)

;; Reward claims tracking
(define-map reward-claims
  { user: principal, activity-id: (string-ascii 64) }
  {
    reward-amount: uint,
    claim-timestamp: uint,
    environmental-impact-score: uint,
    bonus-multipliers: (list 5 (string-ascii 30)),
    claim-status: (string-ascii 20)
  }
)

;; Daily user reward tracking
(define-map daily-user-rewards
  { user: principal, date: uint }
  {
    total-claimed: uint,
    activities-count: uint,
    bonus-earned: uint,
    streak-maintained: bool
  }
)

;; User reward statistics
(define-map user-reward-stats
  principal
  {
    total-activities-rewarded: uint,
    current-streak-days: uint,
    longest-streak-days: uint,
    last-activity-date: uint,
    weekly-activity-count: uint,
    monthly-activity-count: uint,
    lifetime-environmental-impact: uint,
    reward-tier: (string-ascii 10),
    achievements: (list 20 (string-ascii 50))
  }
)

;; Reward multiplier rules
(define-map reward-multipliers
  (string-ascii 30)
  {
    multiplier-value: uint,
    description: (string-utf8 200),
    active: bool,
    admin-only: bool
  }
)

;; Reward pool contributions
(define-map reward-pool-contributions
  { contributor: principal, contribution-id: uint }
  {
    amount: uint,
    contribution-date: uint,
    contribution-type: (string-ascii 30),
    notes: (string-utf8 200)
  }
)

;; Admin and operator permissions
(define-map authorized-operators
  principal
  {
    operator-name: (string-utf8 100),
    permissions: (list 10 (string-ascii 30)),
    authorized-date: uint,
    active: bool
  }
)

;; Suspended users
(define-map suspended-users
  principal
  {
    suspension-date: uint,
    suspension-reason: (string-utf8 300),
    suspended-by: principal,
    suspension-expires: (optional uint)
  }
)

;; Global reward statistics
(define-data-var reward-stats-counter uint u0)
(define-data-var contribution-counter uint u0)

;; Initialize reward multipliers
(map-set reward-multipliers "VERIFICATION_BONUS" {
  multiplier-value: u150,
  description: u"Bonus for verified activities",
  active: true,
  admin-only: false
})

(map-set reward-multipliers "STREAK_BONUS" {
  multiplier-value: u120,
  description: u"Daily activity streak bonus",
  active: true,
  admin-only: false
})

(map-set reward-multipliers "FIRST_TIME_BONUS" {
  multiplier-value: u200,
  description: u"First-time user welcome bonus",
  active: true,
  admin-only: false
})

;; Core reward functions

;; Claim reward for a verified waste disposal activity
(define-public (claim-activity-reward 
    (activity-id (string-ascii 64))
    (environmental-impact-score uint)
    (waste-type (string-ascii 20))
    (weight-grams uint)
  )
  (let (
    (user tx-sender)
    (current-date (get-current-date))
    (base-reward (calculate-base-reward environmental-impact-score weight-grams waste-type))
    (user-stats (get-user-stats user))
    (user-balance (get-user-balance user))
    (daily-rewards (get-daily-user-rewards user current-date))
  )
    ;; Validation checks
    (asserts! (var-get reward-distribution-active) ERR_UNAUTHORIZED)
    (asserts! (not (is-user-suspended user)) ERR_USER_SUSPENDED)
    (asserts! (is-none (map-get? reward-claims { user: user, activity-id: activity-id })) ERR_REWARD_ALREADY_CLAIMED)
    (asserts! (> environmental-impact-score u0) ERR_ACTIVITY_NOT_VERIFIED)
    (asserts! (>= (var-get reward-pool-balance) base-reward) ERR_REWARD_POOL_EMPTY)
    (asserts! (< (+ (get total-claimed daily-rewards) base-reward) DAILY_REWARD_LIMIT) ERR_DAILY_LIMIT_EXCEEDED)
    
    ;; Calculate final reward with bonuses and multipliers
    (let (
      (tier-multiplier (get-user-tier-multiplier user))
      (streak-bonus (if (> (get current-streak-days user-stats) u7) STREAK_BONUS_MULTIPLIER u100))
      (verification-bonus VERIFICATION_BONUS)
      (final-reward (calculate-final-reward base-reward tier-multiplier streak-bonus))
      (bonus-list (list "TIER_BONUS" "STREAK_BONUS" "VERIFICATION_BONUS"))
    )
      
      ;; Record the reward claim
      (map-set reward-claims
        { user: user, activity-id: activity-id }
        {
          reward-amount: final-reward,
          claim-timestamp: stacks-block-height,
          environmental-impact-score: environmental-impact-score,
          bonus-multipliers: bonus-list,
          claim-status: "COMPLETED"
        }
      )
      
      ;; Update user balance and statistics
      (update-user-balance user final-reward)
      (update-user-stats user environmental-impact-score)
      (update-daily-rewards user current-date final-reward)
      
      ;; Update global statistics
      (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) final-reward))
      (var-set reward-pool-balance (- (var-get reward-pool-balance) final-reward))
      
      (ok final-reward)
    )
  )
)

;; Add tokens to reward pool
(define-public (add-to-reward-pool (amount uint) (contribution-type (string-ascii 30)))
  (let (
    (contributor tx-sender)
    (contribution-id (+ (var-get contribution-counter) u1))
  )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    
    ;; Record the contribution
    (map-set reward-pool-contributions
      { contributor: contributor, contribution-id: contribution-id }
      {
        amount: amount,
        contribution-date: stacks-block-height,
        contribution-type: contribution-type,
        notes: u"Pool contribution for reward distribution"
      }
    )
    
    ;; Update reward pool and total supply
    (var-set reward-pool-balance (+ (var-get reward-pool-balance) amount))
    (var-set total-supply (+ (var-get total-supply) amount))
    (var-set contribution-counter contribution-id)
    
    (ok "Tokens added to reward pool successfully")
  )
)

;; Transfer tokens between users
(define-public (transfer (amount uint) (recipient principal) (memo (optional (string-utf8 34))))
  (let (
    (sender tx-sender)
    (sender-balance (get-user-balance sender))
  )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= (get balance sender-balance) amount) ERR_INSUFFICIENT_BALANCE)
    (asserts! (not (is-user-suspended sender)) ERR_USER_SUSPENDED)
    (asserts! (not (is-user-suspended recipient)) ERR_USER_SUSPENDED)
    
    ;; Update balances
    (update-user-balance sender (- u0 amount)) ;; Deduct from sender
    (update-user-balance recipient amount)      ;; Add to recipient
    
    ;; Update spending statistics
    (update-user-spending sender amount)
    
    (ok "Transfer completed successfully")
  )
)

;; Authorize operator
(define-public (authorize-operator
    (operator principal)
    (operator-name (string-utf8 100))
    (permissions (list 10 (string-ascii 30)))
  )
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (map-set authorized-operators
      operator
      {
        operator-name: operator-name,
        permissions: permissions,
        authorized-date: stacks-block-height,
        active: true
      }
    )
    
    (ok "Operator authorized successfully")
  )
)

;; Suspend user
(define-public (suspend-user
    (user principal)
    (reason (string-utf8 300))
    (duration-blocks (optional uint))
  )
  (let (
    (suspension-expires (match duration-blocks
      some-duration (some (+ stacks-block-height some-duration))
      none
    ))
  )
    (asserts! (is-authorized-operator tx-sender) ERR_UNAUTHORIZED)
    
    (map-set suspended-users
      user
      {
        suspension-date: stacks-block-height,
        suspension-reason: reason,
        suspended-by: tx-sender,
        suspension-expires: suspension-expires
      }
    )
    
    (ok "User suspended successfully")
  )
)

;; Private helper functions

;; Calculate base reward amount
(define-private (calculate-base-reward (impact-score uint) (weight uint) (waste-type (string-ascii 20)))
  (let (
    (weight-factor-raw (/ weight u20))
    (weight-factor (if (> weight-factor-raw u50) u50 weight-factor-raw)) ;; Weight contributes up to 50 tokens
    (impact-factor-raw (/ impact-score u10))
    (impact-factor (if (> impact-factor-raw u100) u100 impact-factor-raw)) ;; Impact score contributes up to 100 tokens
    (type-bonus (get-waste-type-bonus waste-type))
  )
    (+ weight-factor impact-factor type-bonus)
  )
)

;; Get waste type specific bonus
(define-private (get-waste-type-bonus (waste-type (string-ascii 20)))
  (if (is-eq waste-type "ELECTRONIC")
      u100
      (if (is-eq waste-type "HAZARDOUS")
          u80
          (if (is-eq waste-type "METAL")
              u60
              (if (is-eq waste-type "PLASTIC")
                  u40
                  (if (is-eq waste-type "GLASS")
                      u30
                      u20 ;; Default for other types
                  )
              )
          )
      )
  )
)

;; Calculate final reward with multipliers
(define-private (calculate-final-reward (base uint) (tier-mult uint) (streak-mult uint))
  (let (
    (tier-bonus (/ (* base tier-mult) u100))
    (streak-bonus (/ (* tier-bonus streak-mult) u100))
  )
    streak-bonus
  )
)

;; Get user tier multiplier
(define-private (get-user-tier-multiplier (user principal))
  (let (
    (user-balance (get-user-balance user))
    (total-earned (get total-earned user-balance))
  )
    (if (>= total-earned PLATINUM_TIER_THRESHOLD)
        PLATINUM_MULTIPLIER
        (if (>= total-earned GOLD_TIER_THRESHOLD)
            GOLD_MULTIPLIER
            (if (>= total-earned SILVER_TIER_THRESHOLD)
                SILVER_MULTIPLIER
                (if (>= total-earned BRONZE_TIER_THRESHOLD)
                    BRONZE_MULTIPLIER
                    u100 ;; Base multiplier
                )
            )
        )
    )
  )
)

;; Update user balance
(define-private (update-user-balance (user principal) (amount-change uint))
  (let (
    (current-balance (default-to {
      balance: u0,
      last-updated: stacks-block-height,
      total-earned: u0,
      total-spent: u0,
      tier: "BRONZE",
      tier-updated: stacks-block-height
    } (map-get? token-balances user)))
    (new-balance (if (> amount-change u0)
                    (+ (get balance current-balance) amount-change)
                    (- (get balance current-balance) amount-change)))
    (new-earned (if (> amount-change u0)
                   (+ (get total-earned current-balance) amount-change)
                   (get total-earned current-balance)))
  )
    (map-set token-balances
      user
      (merge current-balance {
        balance: new-balance,
        last-updated: stacks-block-height,
        total-earned: new-earned
      })
    )
    
    ;; Update unique recipients counter if new user
    (if (is-none (map-get? token-balances user))
        (var-set total-unique-recipients (+ (var-get total-unique-recipients) u1))
        true
    )
    
    true
  )
)

;; Update user spending statistics
(define-private (update-user-spending (user principal) (amount uint))
  (let (
    (current-balance (unwrap-panic (map-get? token-balances user)))
  )
    (map-set token-balances
      user
      (merge current-balance {
        total-spent: (+ (get total-spent current-balance) amount),
        last-updated: stacks-block-height
      })
    )
    true
  )
)

;; Update user reward statistics
(define-private (update-user-stats (user principal) (impact-score uint))
  (let (
    (current-stats (default-to {
      total-activities-rewarded: u0,
      current-streak-days: u0,
      longest-streak-days: u0,
      last-activity-date: u0,
      weekly-activity-count: u0,
      monthly-activity-count: u0,
      lifetime-environmental-impact: u0,
      reward-tier: "BRONZE",
      achievements: (list)
    } (map-get? user-reward-stats user)))
    (current-date (get-current-date))
    (is-consecutive (is-consecutive-day (get last-activity-date current-stats) current-date))
    (new-streak (if is-consecutive
                   (+ (get current-streak-days current-stats) u1)
                   u1))
  )
    (map-set user-reward-stats
      user
      (merge current-stats {
        total-activities-rewarded: (+ (get total-activities-rewarded current-stats) u1),
        current-streak-days: new-streak,
        longest-streak-days: (if (> new-streak (get longest-streak-days current-stats)) new-streak (get longest-streak-days current-stats)),
        last-activity-date: current-date,
        lifetime-environmental-impact: (+ (get lifetime-environmental-impact current-stats) impact-score)
      })
    )
    true
  )
)

;; Update daily reward tracking
(define-private (update-daily-rewards (user principal) (date uint) (amount uint))
  (let (
    (current-daily (default-to {
      total-claimed: u0,
      activities-count: u0,
      bonus-earned: u0,
      streak-maintained: false
    } (map-get? daily-user-rewards { user: user, date: date })))
  )
    (map-set daily-user-rewards
      { user: user, date: date }
      (merge current-daily {
        total-claimed: (+ (get total-claimed current-daily) amount),
        activities-count: (+ (get activities-count current-daily) u1)
      })
    )
    true
  )
)

;; Check if consecutive day activity
(define-private (is-consecutive-day (last-date uint) (current-date uint))
  (is-eq (+ last-date u1) current-date)
)

;; Get current date (approximation based on block height)
(define-private (get-current-date)
  (/ stacks-block-height BLOCKS_PER_DAY)
)

;; Read-only functions

;; Get user balance information
(define-read-only (get-user-balance (user principal))
  (default-to {
    balance: u0,
    last-updated: u0,
    total-earned: u0,
    total-spent: u0,
    tier: "BRONZE",
    tier-updated: u0
  } (map-get? token-balances user))
)

;; Get user reward statistics
(define-read-only (get-user-stats (user principal))
  (default-to {
    total-activities-rewarded: u0,
    current-streak-days: u0,
    longest-streak-days: u0,
    last-activity-date: u0,
    weekly-activity-count: u0,
    monthly-activity-count: u0,
    lifetime-environmental-impact: u0,
    reward-tier: "BRONZE",
    achievements: (list)
  } (map-get? user-reward-stats user))
)

;; Get daily user rewards
(define-read-only (get-daily-user-rewards (user principal) (date uint))
  (default-to {
    total-claimed: u0,
    activities-count: u0,
    bonus-earned: u0,
    streak-maintained: false
  } (map-get? daily-user-rewards { user: user, date: date }))
)

;; Get reward claim details
(define-read-only (get-reward-claim (user principal) (activity-id (string-ascii 64)))
  (map-get? reward-claims { user: user, activity-id: activity-id })
)

;; Get system statistics
(define-read-only (get-system-stats)
  {
    total-supply: (var-get total-supply),
    total-rewards-distributed: (var-get total-rewards-distributed),
    total-unique-recipients: (var-get total-unique-recipients),
    reward-pool-balance: (var-get reward-pool-balance),
    daily-reward-budget: (var-get daily-reward-budget),
    distribution-active: (var-get reward-distribution-active)
  }
)

;; Check if user is suspended
(define-read-only (is-user-suspended (user principal))
  (match (map-get? suspended-users user)
    some-suspension (
      match (get suspension-expires some-suspension)
        some-expiry (< stacks-block-height some-expiry)
        true ;; No expiry means permanent suspension
    )
    false ;; Not suspended
  )
)

;; Check if user is authorized operator
(define-read-only (is-authorized-operator (user principal))
  (match (map-get? authorized-operators user)
    some-operator (get active some-operator)
    false
  )
)

;; Get token information
(define-read-only (get-token-info)
  {
    name: TOKEN_NAME,
    symbol: TOKEN_SYMBOL,
    decimals: TOKEN_DECIMALS,
    max-supply: TOKEN_MAX_SUPPLY,
    current-supply: (var-get total-supply)
  }
)
