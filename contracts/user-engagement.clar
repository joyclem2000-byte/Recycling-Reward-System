;; title: user-engagement
;; version: 1.0.0
;; summary: User engagement and community features for the Recycling Reward System
;; description: This contract manages user interactions, achievements, leaderboards, challenges,
;;              and community features to enhance user engagement and promote sustainable behaviors.

;; Error constants
(define-constant ERR_UNAUTHORIZED (err u300))
(define-constant ERR_NOT_FOUND (err u301))
(define-constant ERR_ALREADY_EXISTS (err u302))
(define-constant ERR_INVALID_INPUT (err u303))
(define-constant ERR_CHALLENGE_EXPIRED (err u304))
(define-constant ERR_CHALLENGE_NOT_ACTIVE (err u305))
(define-constant ERR_ALREADY_PARTICIPATED (err u306))
(define-constant ERR_INSUFFICIENT_LEVEL (err u307))
(define-constant ERR_GROUP_FULL (err u308))
(define-constant ERR_NOT_GROUP_MEMBER (err u309))
(define-constant ERR_BADGE_ALREADY_EARNED (err u310))

;; Achievement and badge constants
(define-constant ACHIEVEMENT_FIRST_RECYCLE "FIRST_RECYCLE")
(define-constant ACHIEVEMENT_STREAK_MASTER "STREAK_MASTER")
(define-constant ACHIEVEMENT_ECO_WARRIOR "ECO_WARRIOR")
(define-constant ACHIEVEMENT_COMMUNITY_LEADER "COMMUNITY_LEADER")
(define-constant ACHIEVEMENT_CHALLENGE_CHAMPION "CHALLENGE_CHAMPION")
(define-constant ACHIEVEMENT_WASTE_WIZARD "WASTE_WIZARD")
(define-constant ACHIEVEMENT_GREEN_GURU "GREEN_GURU")
(define-constant ACHIEVEMENT_PLANET_PROTECTOR "PLANET_PROTECTOR")

;; Level thresholds and experience points
(define-constant LEVEL_1_THRESHOLD u0)
(define-constant LEVEL_2_THRESHOLD u100)
(define-constant LEVEL_3_THRESHOLD u300)
(define-constant LEVEL_4_THRESHOLD u600)
(define-constant LEVEL_5_THRESHOLD u1000)
(define-constant LEVEL_6_THRESHOLD u1500)
(define-constant LEVEL_7_THRESHOLD u2200)
(define-constant LEVEL_8_THRESHOLD u3000)
(define-constant LEVEL_9_THRESHOLD u4000)
(define-constant LEVEL_10_THRESHOLD u5500)

;; Experience point rewards
(define-constant XP_ACTIVITY_COMPLETE u10)
(define-constant XP_CHALLENGE_COMPLETE u50)
(define-constant XP_ACHIEVEMENT_UNLOCK u25)
(define-constant XP_DAILY_LOGIN u5)
(define-constant XP_WEEKLY_GOAL u30)
(define-constant XP_MONTHLY_GOAL u100)
(define-constant XP_REFERRAL_BONUS u20)

;; Challenge types
(define-constant CHALLENGE_INDIVIDUAL "INDIVIDUAL")
(define-constant CHALLENGE_TEAM "TEAM")
(define-constant CHALLENGE_GLOBAL "GLOBAL")
(define-constant CHALLENGE_WEEKLY "WEEKLY")
(define-constant CHALLENGE_MONTHLY "MONTHLY")

;; Group size limits
(define-constant MAX_GROUP_SIZE u50)
(define-constant MAX_CHALLENGES_PER_USER u10)
(define-constant MAX_ACHIEVEMENTS_PER_USER u50)

;; Contract owner for admin functions
(define-constant CONTRACT_OWNER tx-sender)

;; Data variables for system-wide tracking
(define-data-var total-users uint u0)
(define-data-var total-achievements-earned uint u0)
(define-data-var total-challenges-completed uint u0)
(define-data-var total-community-groups uint u0)
(define-data-var challenge-counter uint u0)
(define-data-var group-counter uint u0)
(define-data-var leaderboard-season uint u1)

;; User profiles and engagement data
(define-map user-profiles
  principal
  {
    username: (string-utf8 50),
    level: uint,
    experience-points: uint,
    total-activities: uint,
    current-streak: uint,
    longest-streak: uint,
    registration-date: uint,
    last-active-date: uint,
    preferred-categories: (list 10 (string-ascii 20)),
    privacy-settings: {
      profile-public: bool,
      show-statistics: bool,
      show-achievements: bool,
      allow-challenges: bool
    },
    social-impact-score: uint
  }
)

;; User achievements and badges
(define-map user-achievements
  { user: principal, achievement-id: (string-ascii 50) }
  {
    achievement-name: (string-utf8 100),
    achievement-description: (string-utf8 300),
    earned-date: uint,
    achievement-tier: (string-ascii 20),
    experience-reward: uint,
    badge-icon: (string-utf8 200)
  }
)

;; Available achievements and their criteria
(define-map achievement-definitions
  (string-ascii 50)
  {
    name: (string-utf8 100),
    description: (string-utf8 300),
    criteria-type: (string-ascii 30),
    criteria-value: uint,
    tier: (string-ascii 20),
    xp-reward: uint,
    badge-icon: (string-utf8 200),
    active: bool
  }
)

;; Challenges and competitions
(define-map challenges
  { challenge-id: (string-ascii 64) }
  {
    title: (string-utf8 100),
    description: (string-utf8 500),
    challenge-type: (string-ascii 20),
    start-date: uint,
    end-date: uint,
    target-metric: (string-ascii 30),
    target-value: uint,
    reward-xp: uint,
    reward-tokens: uint,
    max-participants: uint,
    current-participants: uint,
    created-by: principal,
    status: (string-ascii 20),
    difficulty-level: uint
  }
)

;; Challenge participation tracking
(define-map challenge-participants
  { user: principal, challenge-id: (string-ascii 64) }
  {
    participation-date: uint,
    progress-value: uint,
    completion-status: (string-ascii 20),
    completion-date: (optional uint),
    rank-position: (optional uint),
    rewards-claimed: bool
  }
)

;; Community groups and teams
(define-map community-groups
  { group-id: (string-ascii 64) }
  {
    group-name: (string-utf8 100),
    description: (string-utf8 500),
    group-type: (string-ascii 30),
    creator: principal,
    creation-date: uint,
    member-count: uint,
    max-members: uint,
    total-group-impact: uint,
    group-level: uint,
    privacy-setting: (string-ascii 20),
    group-goals: (list 5 (string-utf8 200)),
    active: bool
  }
)

;; Group membership tracking
(define-map group-memberships
  { user: principal, group-id: (string-ascii 64) }
  {
    join-date: uint,
    role: (string-ascii 20),
    contribution-score: uint,
    active-member: bool,
    last-activity-date: uint
  }
)

;; Leaderboards for different metrics
(define-map leaderboards
  { season: uint, category: (string-ascii 30) }
  {
    top-users: (list 100 principal),
    scores: (list 100 uint),
    last-updated: uint,
    season-start: uint,
    season-end: uint
  }
)

;; User social interactions
(define-map user-interactions
  { user: principal, interaction-id: uint }
  {
    interaction-type: (string-ascii 30),
    target-user: (optional principal),
    target-group: (optional (string-ascii 64)),
    interaction-date: uint,
    content: (string-utf8 500),
    visibility: (string-ascii 20)
  }
)

;; User referral tracking
(define-map user-referrals
  { referrer: principal, referred: principal }
  {
    referral-date: uint,
    referral-code: (string-ascii 20),
    bonus-earned: uint,
    referred-active: bool
  }
)

;; Daily engagement tracking
(define-map daily-engagement
  { user: principal, date: uint }
  {
    login-count: uint,
    activities-completed: uint,
    challenges-participated: uint,
    social-interactions: uint,
    engagement-score: uint
  }
)

;; Global engagement counters
(define-data-var interaction-counter uint u0)
(define-data-var daily-active-users uint u0)
(define-data-var weekly-active-users uint u0)
(define-data-var monthly-active-users uint u0)

;; Initialize default achievements
(map-set achievement-definitions ACHIEVEMENT_FIRST_RECYCLE {
  name: u"First Steps",
  description: u"Complete your first recycling activity",
  criteria-type: "ACTIVITY_COUNT",
  criteria-value: u1,
  tier: "BRONZE",
  xp-reward: u25,
  badge-icon: u"first-recycle-badge.svg",
  active: true
})

(map-set achievement-definitions ACHIEVEMENT_STREAK_MASTER {
  name: u"Streak Master",
  description: u"Maintain a 30-day recycling streak",
  criteria-type: "STREAK_DAYS",
  criteria-value: u30,
  tier: "GOLD",
  xp-reward: u100,
  badge-icon: u"streak-master-badge.svg",
  active: true
})

(map-set achievement-definitions ACHIEVEMENT_ECO_WARRIOR {
  name: u"Eco Warrior",
  description: u"Recycle 1000kg of waste materials",
  criteria-type: "WEIGHT_RECYCLED",
  criteria-value: u1000000, ;; 1000kg in grams
  tier: "PLATINUM",
  xp-reward: u200,
  badge-icon: u"eco-warrior-badge.svg",
  active: true
})

;; Core user engagement functions

;; Register new user profile
(define-public (register-user-profile
    (username (string-utf8 50))
    (preferred-categories (list 10 (string-ascii 20)))
    (privacy-public bool)
  )
  (let (
    (user tx-sender)
  )
    (asserts! (is-none (map-get? user-profiles user)) ERR_ALREADY_EXISTS)
    (asserts! (> (len username) u0) ERR_INVALID_INPUT)
    
    (map-set user-profiles
      user
      {
        username: username,
        level: u1,
        experience-points: u0,
        total-activities: u0,
        current-streak: u0,
        longest-streak: u0,
        registration-date: stacks-block-height,
        last-active-date: stacks-block-height,
        preferred-categories: preferred-categories,
        privacy-settings: {
          profile-public: privacy-public,
          show-statistics: true,
          show-achievements: true,
          allow-challenges: true
        },
        social-impact-score: u0
      }
    )
    
    ;; Award first user achievement
    (award-achievement user ACHIEVEMENT_FIRST_RECYCLE)
    
    ;; Update global counter
    (var-set total-users (+ (var-get total-users) u1))
    
    (ok "User profile registered successfully")
  )
)

;; Update user activity and experience
(define-public (update-user-activity
    (activity-type (string-ascii 30))
    (impact-score uint)
    (weight-recycled uint)
  )
  (let (
    (user tx-sender)
    (current-profile (unwrap! (map-get? user-profiles user) ERR_NOT_FOUND))
    (xp-gained (calculate-activity-xp activity-type impact-score))
    (new-xp (+ (get experience-points current-profile) xp-gained))
    (new-level (calculate-user-level new-xp))
    (current-date (get-current-date))
  )
    ;; Update user profile
    (map-set user-profiles
      user
      (merge current-profile {
        experience-points: new-xp,
        level: new-level,
        total-activities: (+ (get total-activities current-profile) u1),
        last-active-date: stacks-block-height,
        social-impact-score: (+ (get social-impact-score current-profile) impact-score)
      })
    )
    
    ;; Update daily engagement
    (update-daily-engagement user current-date u1 u0 u0)
    
    ;; Check for achievements
    (check-and-award-achievements user (merge current-profile { experience-points: new-xp, level: new-level, total-activities: (+ (get total-activities current-profile) u1) }))
    
    (ok xp-gained)
  )
)

;; Create a new challenge
(define-public (create-challenge
    (title (string-utf8 100))
    (description (string-utf8 500))
    (challenge-type (string-ascii 20))
    (duration-blocks uint)
    (target-metric (string-ascii 30))
    (target-value uint)
    (reward-xp uint)
    (reward-tokens uint)
    (max-participants uint)
  )
  (let (
    (creator tx-sender)
    (challenge-id (int-to-ascii (+ (var-get challenge-counter) u1)))
    (start-date stacks-block-height)
    (end-date (+ start-date duration-blocks))
  )
    (asserts! (> (len title) u0) ERR_INVALID_INPUT)
    (asserts! (> duration-blocks u0) ERR_INVALID_INPUT)
    (asserts! (> target-value u0) ERR_INVALID_INPUT)
    
    (map-set challenges
      { challenge-id: challenge-id }
      {
        title: title,
        description: description,
        challenge-type: challenge-type,
        start-date: start-date,
        end-date: end-date,
        target-metric: target-metric,
        target-value: target-value,
        reward-xp: reward-xp,
        reward-tokens: reward-tokens,
        max-participants: max-participants,
        current-participants: u0,
        created-by: creator,
        status: "ACTIVE",
        difficulty-level: (calculate-challenge-difficulty target-value reward-xp)
      }
    )
    
    (var-set challenge-counter (+ (var-get challenge-counter) u1))
    
    (ok challenge-id)
  )
)

;; Join a challenge
(define-public (join-challenge (challenge-id (string-ascii 64)))
  (let (
    (user tx-sender)
    (challenge (unwrap! (map-get? challenges { challenge-id: challenge-id }) ERR_NOT_FOUND))
    (user-profile (unwrap! (map-get? user-profiles user) ERR_NOT_FOUND))
  )
    (asserts! (is-eq (get status challenge) "ACTIVE") ERR_CHALLENGE_NOT_ACTIVE)
    (asserts! (< stacks-block-height (get end-date challenge)) ERR_CHALLENGE_EXPIRED)
    (asserts! (< (get current-participants challenge) (get max-participants challenge)) ERR_GROUP_FULL)
    (asserts! (is-none (map-get? challenge-participants { user: user, challenge-id: challenge-id })) ERR_ALREADY_PARTICIPATED)
    (asserts! (get allow-challenges (get privacy-settings user-profile)) ERR_UNAUTHORIZED)
    
    ;; Add user to challenge
    (map-set challenge-participants
      { user: user, challenge-id: challenge-id }
      {
        participation-date: stacks-block-height,
        progress-value: u0,
        completion-status: "IN_PROGRESS",
        completion-date: none,
        rank-position: none,
        rewards-claimed: false
      }
    )
    
    ;; Update challenge participant count
    (map-set challenges
      { challenge-id: challenge-id }
      (merge challenge {
        current-participants: (+ (get current-participants challenge) u1)
      })
    )
    
    (ok "Successfully joined challenge")
  )
)

;; Create a community group
(define-public (create-community-group
    (group-name (string-utf8 100))
    (description (string-utf8 500))
    (group-type (string-ascii 30))
    (max-members uint)
    (privacy-setting (string-ascii 20))
    (group-goals (list 5 (string-utf8 200)))
  )
  (let (
    (creator tx-sender)
    (group-id (int-to-ascii (+ (var-get group-counter) u1)))
  )
    (asserts! (> (len group-name) u0) ERR_INVALID_INPUT)
    (asserts! (<= max-members MAX_GROUP_SIZE) ERR_INVALID_INPUT)
    
    (map-set community-groups
      { group-id: group-id }
      {
        group-name: group-name,
        description: description,
        group-type: group-type,
        creator: creator,
        creation-date: stacks-block-height,
        member-count: u1,
        max-members: max-members,
        total-group-impact: u0,
        group-level: u1,
        privacy-setting: privacy-setting,
        group-goals: group-goals,
        active: true
      }
    )
    
    ;; Add creator as first member with admin role
    (map-set group-memberships
      { user: creator, group-id: group-id }
      {
        join-date: stacks-block-height,
        role: "ADMIN",
        contribution-score: u0,
        active-member: true,
        last-activity-date: stacks-block-height
      }
    )
    
    (var-set group-counter (+ (var-get group-counter) u1))
    (var-set total-community-groups (+ (var-get total-community-groups) u1))
    
    (ok group-id)
  )
)

;; Join a community group
(define-public (join-community-group (group-id (string-ascii 64)))
  (let (
    (user tx-sender)
    (group (unwrap! (map-get? community-groups { group-id: group-id }) ERR_NOT_FOUND))
  )
    (asserts! (get active group) ERR_NOT_FOUND)
    (asserts! (< (get member-count group) (get max-members group)) ERR_GROUP_FULL)
    (asserts! (is-none (map-get? group-memberships { user: user, group-id: group-id })) ERR_ALREADY_EXISTS)
    
    ;; Add user to group
    (map-set group-memberships
      { user: user, group-id: group-id }
      {
        join-date: stacks-block-height,
        role: "MEMBER",
        contribution-score: u0,
        active-member: true,
        last-activity-date: stacks-block-height
      }
    )
    
    ;; Update group member count
    (map-set community-groups
      { group-id: group-id }
      (merge group {
        member-count: (+ (get member-count group) u1)
      })
    )
    
    (ok "Successfully joined community group")
  )
)

;; Record user referral
(define-public (record-referral
    (referred-user principal)
    (referral-code (string-ascii 20))
  )
  (let (
    (referrer tx-sender)
  )
    (asserts! (not (is-eq referrer referred-user)) ERR_INVALID_INPUT)
    (asserts! (is-some (map-get? user-profiles referred-user)) ERR_NOT_FOUND)
    (asserts! (is-none (map-get? user-referrals { referrer: referrer, referred: referred-user })) ERR_ALREADY_EXISTS)
    
    (map-set user-referrals
      { referrer: referrer, referred: referred-user }
      {
        referral-date: stacks-block-height,
        referral-code: referral-code,
        bonus-earned: XP_REFERRAL_BONUS,
        referred-active: true
      }
    )
    
    ;; Award referral XP bonus
    (award-experience-points referrer XP_REFERRAL_BONUS)
    
    (ok "Referral recorded successfully")
  )
)

;; Private helper functions

;; Calculate experience points for activity
(define-private (calculate-activity-xp (activity-type (string-ascii 30)) (impact-score uint))
  (let (
    (base-xp XP_ACTIVITY_COMPLETE)
    (impact-bonus-raw (/ impact-score u20))
    (impact-bonus (if (> impact-bonus-raw u50) u50 impact-bonus-raw)) ;; Up to 50 bonus XP
  )
    (+ base-xp impact-bonus)
  )
)

;; Calculate user level based on experience points
(define-private (calculate-user-level (xp uint))
  (if (>= xp LEVEL_10_THRESHOLD)
      u10
      (if (>= xp LEVEL_9_THRESHOLD)
          u9
          (if (>= xp LEVEL_8_THRESHOLD)
              u8
              (if (>= xp LEVEL_7_THRESHOLD)
                  u7
                  (if (>= xp LEVEL_6_THRESHOLD)
                      u6
                      (if (>= xp LEVEL_5_THRESHOLD)
                          u5
                          (if (>= xp LEVEL_4_THRESHOLD)
                              u4
                              (if (>= xp LEVEL_3_THRESHOLD)
                                  u3
                                  (if (>= xp LEVEL_2_THRESHOLD)
                                      u2
                                      u1
                                  )
                              )
                          )
                      )
                  )
              )
          )
      )
  )
)

;; Calculate challenge difficulty
(define-private (calculate-challenge-difficulty (target-value uint) (reward-xp uint))
  (let (
    (difficulty-score (/ target-value u100))
    (reward-factor (/ reward-xp u10))
    (raw-difficulty (/ (+ difficulty-score reward-factor) u2))
    (min-capped (if (< raw-difficulty u1) u1 raw-difficulty))
    (final-difficulty (if (> min-capped u5) u5 min-capped))
  )
    final-difficulty
  )
)

;; Award achievement to user
(define-private (award-achievement (user principal) (achievement-id (string-ascii 50)))
  (let (
    (achievement-def (unwrap! (map-get? achievement-definitions achievement-id) false))
  )
    (if (is-none (map-get? user-achievements { user: user, achievement-id: achievement-id }))
        (begin
          (map-set user-achievements
            { user: user, achievement-id: achievement-id }
            {
              achievement-name: (get name achievement-def),
              achievement-description: (get description achievement-def),
              earned-date: stacks-block-height,
              achievement-tier: (get tier achievement-def),
              experience-reward: (get xp-reward achievement-def),
              badge-icon: (get badge-icon achievement-def)
            }
          )
          (award-experience-points user (get xp-reward achievement-def))
          (var-set total-achievements-earned (+ (var-get total-achievements-earned) u1))
          true
        )
        false
    )
  )
)

;; Award experience points to user
(define-private (award-experience-points (user principal) (xp uint))
  (let (
    (current-profile (unwrap! (map-get? user-profiles user) false))
    (new-xp (+ (get experience-points current-profile) xp))
    (new-level (calculate-user-level new-xp))
  )
    (map-set user-profiles
      user
      (merge current-profile {
        experience-points: new-xp,
        level: new-level
      })
    )
    true
  )
)

;; Check and award achievements
(define-private (check-and-award-achievements (user principal) (profile { username: (string-utf8 50), level: uint, experience-points: uint, total-activities: uint, current-streak: uint, longest-streak: uint, registration-date: uint, last-active-date: uint, preferred-categories: (list 10 (string-ascii 20)), privacy-settings: { profile-public: bool, show-statistics: bool, show-achievements: bool, allow-challenges: bool }, social-impact-score: uint }))
  (begin
    ;; Check first recycle achievement
    (if (and (>= (get total-activities profile) u1)
             (is-none (map-get? user-achievements { user: user, achievement-id: ACHIEVEMENT_FIRST_RECYCLE })))
        (award-achievement user ACHIEVEMENT_FIRST_RECYCLE)
        false
    )
    
    ;; Check streak master achievement
    (if (and (>= (get longest-streak profile) u30)
             (is-none (map-get? user-achievements { user: user, achievement-id: ACHIEVEMENT_STREAK_MASTER })))
        (award-achievement user ACHIEVEMENT_STREAK_MASTER)
        false
    )
    
    true
  )
)

;; Update daily engagement metrics
(define-private (update-daily-engagement (user principal) (date uint) (activities uint) (challenges-count uint) (interactions uint))
  (let (
    (current-engagement (default-to {
      login-count: u0,
      activities-completed: u0,
      challenges-participated: u0,
      social-interactions: u0,
      engagement-score: u0
    } (map-get? daily-engagement { user: user, date: date })))
  )
    (map-set daily-engagement
      { user: user, date: date }
      (merge current-engagement {
        login-count: (+ (get login-count current-engagement) u1),
        activities-completed: (+ (get activities-completed current-engagement) activities),
        challenges-participated: (+ (get challenges-participated current-engagement) challenges-count),
        social-interactions: (+ (get social-interactions current-engagement) interactions),
        engagement-score: (calculate-engagement-score 
                          (+ (get login-count current-engagement) u1)
                          (+ (get activities-completed current-engagement) activities)
                          (+ (get challenges-participated current-engagement) challenges-count)
                          (+ (get social-interactions current-engagement) interactions))
      })
    )
    true
  )
)

;; Calculate engagement score
(define-private (calculate-engagement-score (logins uint) (activities uint) (challenges-count uint) (interactions uint))
  (+ (* logins u1) (* activities u3) (* challenges-count u5) (* interactions u2))
)

;; Get current date approximation
(define-private (get-current-date)
  (/ stacks-block-height u144) ;; Approximate blocks per day
)

;; Read-only functions

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles user)
)

;; Get user achievements
(define-read-only (get-user-achievement (user principal) (achievement-id (string-ascii 50)))
  (map-get? user-achievements { user: user, achievement-id: achievement-id })
)

;; Get challenge details
(define-read-only (get-challenge (challenge-id (string-ascii 64)))
  (map-get? challenges { challenge-id: challenge-id })
)

;; Get challenge participation
(define-read-only (get-challenge-participation (user principal) (challenge-id (string-ascii 64)))
  (map-get? challenge-participants { user: user, challenge-id: challenge-id })
)

;; Get community group
(define-read-only (get-community-group (group-id (string-ascii 64)))
  (map-get? community-groups { group-id: group-id })
)

;; Get group membership
(define-read-only (get-group-membership (user principal) (group-id (string-ascii 64)))
  (map-get? group-memberships { user: user, group-id: group-id })
)

;; Get daily engagement
(define-read-only (get-daily-engagement (user principal) (date uint))
  (map-get? daily-engagement { user: user, date: date })
)

;; Get system statistics
(define-read-only (get-system-engagement-stats)
  {
    total-users: (var-get total-users),
    total-achievements-earned: (var-get total-achievements-earned),
    total-challenges-completed: (var-get total-challenges-completed),
    total-community-groups: (var-get total-community-groups),
    current-season: (var-get leaderboard-season)
  }
)

;; Get user engagement summary
(define-read-only (get-user-engagement-summary (user principal))
  (let (
    (profile (map-get? user-profiles user))
    (current-date (get-current-date))
    (today-engagement (map-get? daily-engagement { user: user, date: current-date }))
  )
    (match profile
      some-profile {
        level: (get level some-profile),
        experience-points: (get experience-points some-profile),
        total-activities: (get total-activities some-profile),
        current-streak: (get current-streak some-profile),
        social-impact-score: (get social-impact-score some-profile),
        today-engagement-score: (match today-engagement
                                some-engagement (get engagement-score some-engagement)
                                u0)
      }
      {
        level: u0,
        experience-points: u0,
        total-activities: u0,
        current-streak: u0,
        social-impact-score: u0,
        today-engagement-score: u0
      }
    )
  )
)
