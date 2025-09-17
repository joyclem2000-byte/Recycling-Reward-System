;; title: waste-tracking
;; version: 1.0.0
;; summary: Track waste disposal and recycling activities with comprehensive monitoring
;; description: This contract records and validates all waste disposal activities, tracks recycling
;;              behaviors, and provides detailed analytics for environmental impact assessment.

;; Error constants
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_INPUT (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_INSUFFICIENT_WEIGHT (err u104))
(define-constant ERR_LOCATION_NOT_VERIFIED (err u105))
(define-constant ERR_DISPOSAL_LIMIT_EXCEEDED (err u106))

;; Waste type constants
(define-constant WASTE_PLASTIC "PLASTIC")
(define-constant WASTE_GLASS "GLASS")
(define-constant WASTE_METAL "METAL")
(define-constant WASTE_PAPER "PAPER")
(define-constant WASTE_ORGANIC "ORGANIC")
(define-constant WASTE_ELECTRONIC "ELECTRONIC")
(define-constant WASTE_HAZARDOUS "HAZARDOUS")
(define-constant WASTE_TEXTILE "TEXTILE")

;; Disposal method constants
(define-constant METHOD_RECYCLING "RECYCLING")
(define-constant METHOD_COMPOSTING "COMPOSTING")
(define-constant METHOD_PROPER_DISPOSAL "PROPER_DISPOSAL")
(define-constant METHOD_UPCYCLING "UPCYCLING")
(define-constant METHOD_DONATION "DONATION")

;; Status constants
(define-constant STATUS_PENDING "PENDING")
(define-constant STATUS_VERIFIED "VERIFIED")
(define-constant STATUS_REJECTED "REJECTED")
(define-constant STATUS_PROCESSED "PROCESSED")

;; Location type constants
(define-constant LOCATION_COLLECTION_POINT "COLLECTION_POINT")
(define-constant LOCATION_RECYCLING_CENTER "RECYCLING_CENTER")
(define-constant LOCATION_HOME "HOME")
(define-constant LOCATION_WORKPLACE "WORKPLACE")
(define-constant LOCATION_PUBLIC "PUBLIC")

;; Contract owner for administrative functions
(define-constant CONTRACT_OWNER tx-sender)

;; Minimum weight requirements for different materials (in grams)
(define-constant MIN_PLASTIC_WEIGHT u10)
(define-constant MIN_GLASS_WEIGHT u50)
(define-constant MIN_METAL_WEIGHT u5)
(define-constant MIN_PAPER_WEIGHT u20)
(define-constant MIN_ORGANIC_WEIGHT u100)

;; Data structures

;; Waste disposal activities
(define-map waste-activities
  { activity-id: (string-ascii 64) }
  {
    user: principal,
    waste-type: (string-ascii 20),
    disposal-method: (string-ascii 30),
    weight-grams: uint,
    location: (string-utf8 200),
    location-type: (string-ascii 30),
    coordinates: { lat: (string-ascii 20), lng: (string-ascii 20) },
    timestamp: uint,
    verification-status: (string-ascii 20),
    environmental-impact-score: uint,
    verified-by: (optional principal),
    verification-date: (optional uint),
    notes: (string-utf8 500)
  }
)

;; User recycling profiles
(define-map user-profiles
  principal
  {
    total-activities: uint,
    total-weight-recycled: uint,
    favorite-waste-type: (string-ascii 20),
    registration-date: uint,
    last-activity-date: uint,
    verification-level: uint,
    environmental-score: uint,
    streak-days: uint,
    achievements: (list 20 (string-ascii 50))
  }
)

;; Collection points and recycling centers
(define-map collection-points
  { location-id: (string-ascii 64) }
  {
    name: (string-utf8 100),
    location-type: (string-ascii 30),
    address: (string-utf8 300),
    coordinates: { lat: (string-ascii 20), lng: (string-ascii 20) },
    accepted-waste-types: (list 10 (string-ascii 20)),
    operating-hours: (string-utf8 200),
    capacity-status: (string-ascii 20),
    manager: principal,
    verified: bool,
    total-collections: uint
  }
)

;; Daily waste statistics
(define-map daily-stats
  { date: uint }
  {
    total-activities: uint,
    total-weight: uint,
    unique-users: uint,
    plastic-weight: uint,
    glass-weight: uint,
    metal-weight: uint,
    paper-weight: uint,
    organic-weight: uint,
    electronic-weight: uint,
    recycling-rate: uint
  }
)

;; Verification requests
(define-map verification-requests
  { request-id: (string-ascii 64) }
  {
    activity-id: (string-ascii 64),
    requested-by: principal,
    request-date: uint,
    verification-type: (string-ascii 30),
    evidence-hash: (string-ascii 64),
    status: (string-ascii 20),
    assigned-verifier: (optional principal),
    verification-notes: (string-utf8 500)
  }
)

;; Authorized verifiers
(define-map authorized-verifiers
  principal
  {
    verifier-name: (string-utf8 100),
    specialization: (string-ascii 30),
    verification-count: uint,
    success-rate: uint,
    authorization-date: uint,
    active: bool
  }
)

;; Global counters and statistics
(define-data-var total-activities uint u0)
(define-data-var total-users uint u0)
(define-data-var total-weight-recycled uint u0)
(define-data-var total-collection-points uint u0)
(define-data-var activity-counter uint u0)
(define-data-var verification-counter uint u0)

;; Waste tracking functions

;; Record a new waste disposal activity
(define-public (record-waste-activity
    (waste-type (string-ascii 20))
    (disposal-method (string-ascii 30))
    (weight-grams uint)
    (location (string-utf8 200))
    (location-type (string-ascii 30))
    (lat (string-ascii 20))
    (lng (string-ascii 20))
    (notes (string-utf8 500))
  )
  (let (
    (user tx-sender)
    (activity-id (int-to-ascii (+ (var-get activity-counter) u1)))
    (current-block stacks-block-height)
    (environmental-score (calculate-environmental-impact waste-type weight-grams disposal-method))
    (min-weight (get-minimum-weight waste-type))
  )
    ;; Validation checks
    (asserts! (>= weight-grams min-weight) ERR_INSUFFICIENT_WEIGHT)
    (asserts! (> (len waste-type) u0) ERR_INVALID_INPUT)
    (asserts! (> (len disposal-method) u0) ERR_INVALID_INPUT)
    (asserts! (> (len location) u0) ERR_INVALID_INPUT)
    
    ;; Record the activity
    (map-set waste-activities
      { activity-id: activity-id }
      {
        user: user,
        waste-type: waste-type,
        disposal-method: disposal-method,
        weight-grams: weight-grams,
        location: location,
        location-type: location-type,
        coordinates: { lat: lat, lng: lng },
        timestamp: current-block,
        verification-status: STATUS_PENDING,
        environmental-impact-score: environmental-score,
        verified-by: none,
        verification-date: none,
        notes: notes
      }
    )
    
    ;; Update user profile
    (update-user-profile user waste-type weight-grams)
    
    ;; Update daily statistics
    (update-daily-statistics current-block waste-type weight-grams)
    
    ;; Update global counters
    (var-set total-activities (+ (var-get total-activities) u1))
    (var-set total-weight-recycled (+ (var-get total-weight-recycled) weight-grams))
    (var-set activity-counter (+ (var-get activity-counter) u1))
    
    (ok activity-id)
  )
)

;; Verify a waste disposal activity
(define-public (verify-activity
    (activity-id (string-ascii 64))
    (approved bool)
    (verification-notes (string-utf8 500))
  )
  (let (
    (verifier tx-sender)
    (activity (unwrap! (map-get? waste-activities { activity-id: activity-id }) ERR_NOT_FOUND))
    (verifier-info (unwrap! (map-get? authorized-verifiers verifier) ERR_UNAUTHORIZED))
  )
    ;; Validation checks
    (asserts! (get active verifier-info) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get verification-status activity) STATUS_PENDING) ERR_INVALID_INPUT)
    
    ;; Update activity verification status
    (map-set waste-activities
      { activity-id: activity-id }
      (merge activity {
        verification-status: (if approved STATUS_VERIFIED STATUS_REJECTED),
        verified-by: (some verifier),
        verification-date: (some stacks-block-height)
      })
    )
    
    ;; Update verifier statistics
    (map-set authorized-verifiers
      verifier
      (merge verifier-info {
        verification-count: (+ (get verification-count verifier-info) u1)
      })
    )
    
    (ok "Activity verification updated")
  )
)

;; Register a new collection point
(define-public (register-collection-point
    (location-id (string-ascii 64))
    (name (string-utf8 100))
    (location-type (string-ascii 30))
    (address (string-utf8 300))
    (lat (string-ascii 20))
    (lng (string-ascii 20))
    (accepted-waste-types (list 10 (string-ascii 20)))
    (operating-hours (string-utf8 200))
  )
  (let (
    (manager tx-sender)
  )
    ;; Validation checks
    (asserts! (> (len location-id) u0) ERR_INVALID_INPUT)
    (asserts! (> (len name) u0) ERR_INVALID_INPUT)
    (asserts! (is-none (map-get? collection-points { location-id: location-id })) ERR_ALREADY_EXISTS)
    
    ;; Register collection point
    (map-set collection-points
      { location-id: location-id }
      {
        name: name,
        location-type: location-type,
        address: address,
        coordinates: { lat: lat, lng: lng },
        accepted-waste-types: accepted-waste-types,
        operating-hours: operating-hours,
        capacity-status: "AVAILABLE",
        manager: manager,
        verified: false,
        total-collections: u0
      }
    )
    
    ;; Update global counter
    (var-set total-collection-points (+ (var-get total-collection-points) u1))
    
    (ok location-id)
  )
)

;; Authorize a verifier
(define-public (authorize-verifier
    (verifier principal)
    (verifier-name (string-utf8 100))
    (specialization (string-ascii 30))
  )
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? authorized-verifiers verifier)) ERR_ALREADY_EXISTS)
    
    (map-set authorized-verifiers
      verifier
      {
        verifier-name: verifier-name,
        specialization: specialization,
        verification-count: u0,
        success-rate: u100,
        authorization-date: stacks-block-height,
        active: true
      }
    )
    
    (ok "Verifier authorized successfully")
  )
)

;; Private helper functions

;; Calculate environmental impact score
(define-private (calculate-environmental-impact (waste-type (string-ascii 20)) (weight uint) (method (string-ascii 30)))
  (let (
    (base-score (get-waste-type-score waste-type))
    (method-multiplier (get-disposal-method-multiplier method))
    (weight-factor-raw (/ weight u10))
    (weight-factor (if (> weight-factor-raw u100) u100 weight-factor-raw)) ;; Weight factor capped at 100
    (raw-score (* (* base-score method-multiplier) weight-factor))
  )
    (if (> raw-score u1000) u1000 raw-score)
  )
)

;; Get waste type base score
(define-private (get-waste-type-score (waste-type (string-ascii 20)))
  (if (is-eq waste-type WASTE_PLASTIC)
      u8
      (if (is-eq waste-type WASTE_GLASS)
          u6
          (if (is-eq waste-type WASTE_METAL)
              u10
              (if (is-eq waste-type WASTE_PAPER)
                  u4
                  (if (is-eq waste-type WASTE_ORGANIC)
                      u3
                      (if (is-eq waste-type WASTE_ELECTRONIC)
                          u15
                          u5
                      )
                  )
              )
          )
      )
  )
)

;; Get disposal method multiplier
(define-private (get-disposal-method-multiplier (method (string-ascii 30)))
  (if (is-eq method METHOD_RECYCLING)
      u3
      (if (is-eq method METHOD_COMPOSTING)
          u2
          (if (is-eq method METHOD_UPCYCLING)
              u4
              (if (is-eq method METHOD_DONATION)
                  u2
                  u1
              )
          )
      )
  )
)

;; Get minimum weight requirement for waste type
(define-private (get-minimum-weight (waste-type (string-ascii 20)))
  (if (is-eq waste-type WASTE_PLASTIC)
      MIN_PLASTIC_WEIGHT
      (if (is-eq waste-type WASTE_GLASS)
          MIN_GLASS_WEIGHT
          (if (is-eq waste-type WASTE_METAL)
              MIN_METAL_WEIGHT
              (if (is-eq waste-type WASTE_PAPER)
                  MIN_PAPER_WEIGHT
                  (if (is-eq waste-type WASTE_ORGANIC)
                      MIN_ORGANIC_WEIGHT
                      u1 ;; Default minimum weight
                  )
              )
          )
      )
  )
)

;; Update user profile after activity
(define-private (update-user-profile (user principal) (waste-type (string-ascii 20)) (weight uint))
  (let (
    (current-profile (default-to {
      total-activities: u0,
      total-weight-recycled: u0,
      favorite-waste-type: waste-type,
      registration-date: stacks-block-height,
      last-activity-date: stacks-block-height,
      verification-level: u1,
      environmental-score: u0,
      streak-days: u1,
      achievements: (list)
    } (map-get? user-profiles user)))
  )
    (map-set user-profiles
      user
      (merge current-profile {
        total-activities: (+ (get total-activities current-profile) u1),
        total-weight-recycled: (+ (get total-weight-recycled current-profile) weight),
        last-activity-date: stacks-block-height,
        environmental-score: (+ (get environmental-score current-profile) 
                                (calculate-environmental-impact waste-type weight METHOD_RECYCLING))
      })
    )
    
    ;; Update total users counter if new user
    (if (is-none (map-get? user-profiles user))
        (var-set total-users (+ (var-get total-users) u1))
        true
    )
    
    true
  )
)

;; Update daily statistics
(define-private (update-daily-statistics (timestamp uint) (waste-type (string-ascii 20)) (weight uint))
  (let (
    (date-key (/ timestamp u144)) ;; Approximate daily grouping
    (current-stats (default-to {
      total-activities: u0,
      total-weight: u0,
      unique-users: u0,
      plastic-weight: u0,
      glass-weight: u0,
      metal-weight: u0,
      paper-weight: u0,
      organic-weight: u0,
      electronic-weight: u0,
      recycling-rate: u0
    } (map-get? daily-stats { date: date-key })))
  )
    (map-set daily-stats
      { date: date-key }
      (merge current-stats {
        total-activities: (+ (get total-activities current-stats) u1),
        total-weight: (+ (get total-weight current-stats) weight),
        plastic-weight: (if (is-eq waste-type WASTE_PLASTIC)
                           (+ (get plastic-weight current-stats) weight)
                           (get plastic-weight current-stats)),
        glass-weight: (if (is-eq waste-type WASTE_GLASS)
                         (+ (get glass-weight current-stats) weight)
                         (get glass-weight current-stats)),
        metal-weight: (if (is-eq waste-type WASTE_METAL)
                         (+ (get metal-weight current-stats) weight)
                         (get metal-weight current-stats)),
        paper-weight: (if (is-eq waste-type WASTE_PAPER)
                         (+ (get paper-weight current-stats) weight)
                         (get paper-weight current-stats)),
        organic-weight: (if (is-eq waste-type WASTE_ORGANIC)
                           (+ (get organic-weight current-stats) weight)
                           (get organic-weight current-stats))
      })
    )
    true
  )
)

;; Read-only functions

;; Get waste activity details
(define-read-only (get-activity (activity-id (string-ascii 64)))
  (map-get? waste-activities { activity-id: activity-id })
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles user)
)

;; Get collection point information
(define-read-only (get-collection-point (location-id (string-ascii 64)))
  (map-get? collection-points { location-id: location-id })
)

;; Get daily statistics
(define-read-only (get-daily-stats (date uint))
  (map-get? daily-stats { date: date })
)

;; Get system statistics
(define-read-only (get-system-stats)
  {
    total-activities: (var-get total-activities),
    total-users: (var-get total-users),
    total-weight-recycled: (var-get total-weight-recycled),
    total-collection-points: (var-get total-collection-points)
  }
)

;; Check if user is authorized verifier
(define-read-only (is-authorized-verifier (user principal))
  (match (map-get? authorized-verifiers user)
    some-verifier (get active some-verifier)
    false
  )
)

;; Calculate user's environmental impact
(define-read-only (get-user-environmental-impact (user principal))
  (match (get-user-profile user)
    some-profile {
      total-score: (get environmental-score some-profile),
      total-weight: (get total-weight-recycled some-profile),
      total-activities: (get total-activities some-profile),
      average-impact: (if (> (get total-activities some-profile) u0)
                         (/ (get environmental-score some-profile) (get total-activities some-profile))
                         u0)
    }
    {
      total-score: u0,
      total-weight: u0,
      total-activities: u0,
      average-impact: u0
    }
  )
)
