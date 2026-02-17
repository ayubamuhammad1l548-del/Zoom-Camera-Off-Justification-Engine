;; Bandwidth Issue Randomizer Contract
;; Generates rotating technical excuses for camera-off scenarios

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-cooldown-active (err u103))
(define-constant err-invalid-excuse-type (err u104))
(define-constant err-rate-limit-exceeded (err u105))
(define-constant err-insufficient-balance (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-invalid-input (err u108))
(define-constant err-system-paused (err u109))

;; Excuse type constants
(define-constant excuse-type-network u1)
(define-constant excuse-type-bandwidth u2)
(define-constant excuse-type-isp u3)
(define-constant excuse-type-router u4)
(define-constant excuse-type-vpn u5)
(define-constant excuse-type-firewall u6)
(define-constant excuse-type-dns u7)
(define-constant excuse-type-latency u8)

;; Cooldown and rate limit settings
(define-constant cooldown-blocks u144) ;; Approximately 24 hours
(define-constant max-daily-uses u5)
(define-constant reputation-threshold u100)

;; Data Variables
(define-data-var total-excuses-generated uint u0)
(define-data-var contract-paused bool false)
(define-data-var excuse-cost uint u1000)
(define-data-var randomness-seed uint u42)

;; Data Maps
(define-map user-profiles
  principal
  {
    total-uses: uint,
    last-use-block: uint,
    reputation-score: uint,
    is-premium: bool,
    daily-use-count: uint,
    last-reset-day: uint
  }
)

(define-map excuse-registry
  uint ;; excuse-id
  {
    excuse-type: uint,
    usage-count: uint,
    description: (string-ascii 256),
    severity-level: uint,
    believability-score: uint,
    active: bool
  }
)

(define-map excuse-history
  { user: principal, block: uint }
  {
    excuse-id: uint,
    excuse-type: uint,
    timestamp: uint,
    success: bool
  }
)

(define-map cooldown-timers
  principal
  {
    last-excuse-block: uint,
    cooldown-until: uint,
    remaining-uses: uint
  }
)

(define-map excuse-type-stats
  uint ;; excuse-type
  {
    total-uses: uint,
    success-rate: uint,
    average-believability: uint,
    last-updated: uint
  }
)

;; Private Functions

(define-private (generate-pseudo-random (seed uint) (max uint))
  (mod (+ seed stacks-block-height (var-get randomness-seed)) max)
)

(define-private (calculate-believability (excuse-type uint) (user-reputation uint))
  (let
    (
      (base-score (if (>= user-reputation u50) u80 u60))
      (type-modifier (if (or (is-eq excuse-type excuse-type-network) (is-eq excuse-type excuse-type-bandwidth)) u10 u5))
    )
    (+ base-score type-modifier)
  )
)

(define-private (update-reputation (user principal) (success bool))
  (let
    (
      (profile (get-user-profile user))
      (current-reputation (get reputation-score profile))
      (new-reputation (if success 
        (+ current-reputation u5) 
        (if (>= current-reputation u5) (- current-reputation u5) u0)
      ))
    )
    (map-set user-profiles user (merge profile { reputation-score: new-reputation }))
    (ok new-reputation)
  )
)

(define-private (is-cooldown-expired (user principal))
  (let
    (
      (timer (default-to 
        { last-excuse-block: u0, cooldown-until: u0, remaining-uses: max-daily-uses }
        (map-get? cooldown-timers user)
      ))
    )
    (>= stacks-block-height (get cooldown-until timer))
  )
)

(define-private (get-user-profile (user principal))
  (default-to
    {
      total-uses: u0,
      last-use-block: u0,
      reputation-score: u50,
      is-premium: false,
      daily-use-count: u0,
      last-reset-day: u0
    }
    (map-get? user-profiles user)
  )
)

;; Read-only Functions

(define-read-only (get-excuse-details (excuse-id uint))
  (ok (map-get? excuse-registry excuse-id))
)

(define-read-only (get-user-stats (user principal))
  (ok (get-user-profile user))
)

(define-read-only (get-cooldown-status (user principal))
  (ok (map-get? cooldown-timers user))
)

(define-read-only (check-cooldown-expired (user principal))
  (ok (is-cooldown-expired user))
)

(define-read-only (get-excuse-type-statistics (excuse-type uint))
  (ok (map-get? excuse-type-stats excuse-type))
)

(define-read-only (get-total-excuses)
  (ok (var-get total-excuses-generated))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-excuse-cost)
  (ok (var-get excuse-cost))
)

(define-read-only (calculate-user-believability (user principal) (excuse-type uint))
  (let
    (
      (profile (get-user-profile user))
      (reputation (get reputation-score profile))
    )
    (ok (calculate-believability excuse-type reputation))
  )
)

;; Public Functions

(define-public (generate-excuse (seed uint))
  (let
    (
      (user tx-sender)
      (profile (get-user-profile user))
      (random-type (+ u1 (generate-pseudo-random seed u8)))
      (excuse-id (+ (var-get total-excuses-generated) u1))
      (believability (calculate-believability random-type (get reputation-score profile)))
    )
    ;; Check if contract is paused
    (asserts! (not (var-get contract-paused)) err-system-paused)
    
    ;; Check cooldown
    (asserts! (is-cooldown-expired user) err-cooldown-active)
    
    ;; Check rate limit
    (asserts! (< (get daily-use-count profile) max-daily-uses) err-rate-limit-exceeded)
    
    ;; Update randomness seed
    (var-set randomness-seed (+ (var-get randomness-seed) seed))
    
    ;; Create excuse entry
    (map-set excuse-registry excuse-id
      {
        excuse-type: random-type,
        usage-count: u1,
        description: "Technical difficulties detected",
        severity-level: (mod seed u10),
        believability-score: believability,
        active: true
      }
    )
    
    ;; Record history
    (map-set excuse-history { user: user, block: stacks-block-height }
      {
        excuse-id: excuse-id,
        excuse-type: random-type,
        timestamp: stacks-block-height,
        success: true
      }
    )
    
    ;; Update user profile
    (map-set user-profiles user
      (merge profile
        {
          total-uses: (+ (get total-uses profile) u1),
          last-use-block: stacks-block-height,
          daily-use-count: (+ (get daily-use-count profile) u1)
        }
      )
    )
    
    ;; Set cooldown
    (map-set cooldown-timers user
      {
        last-excuse-block: stacks-block-height,
        cooldown-until: (+ stacks-block-height cooldown-blocks),
        remaining-uses: (- max-daily-uses (+ (get daily-use-count profile) u1))
      }
    )
    
    ;; Update type stats
    (let
      (
        (type-stats (default-to
          { total-uses: u0, success-rate: u100, average-believability: u70, last-updated: u0 }
          (map-get? excuse-type-stats random-type)
        ))
      )
      (map-set excuse-type-stats random-type
        (merge type-stats
          {
            total-uses: (+ (get total-uses type-stats) u1),
            last-updated: stacks-block-height
          }
        )
      )
    )
    
    ;; Increment total
    (var-set total-excuses-generated excuse-id)
    
    ;; Update reputation (inline)
    (let
      (
        (current-reputation (get reputation-score profile))
        (new-reputation (+ current-reputation u5))
      )
      (map-set user-profiles user (merge profile { reputation-score: new-reputation }))
    )
    
    (ok { excuse-id: excuse-id, excuse-type: random-type, believability: believability })
  )
)

(define-public (validate-excuse (excuse-id uint))
  (let
    (
      (excuse (unwrap! (map-get? excuse-registry excuse-id) err-not-found))
    )
    (asserts! (get active excuse) err-invalid-excuse-type)
    (ok (get believability-score excuse))
  )
)

(define-public (reset-cooldown (user principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set cooldown-timers user
      {
        last-excuse-block: u0,
        cooldown-until: u0,
        remaining-uses: max-daily-uses
      }
    )
    (ok true)
  )
)

(define-public (add-excuse-type (excuse-id uint) (excuse-type uint) (description (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? excuse-registry excuse-id)) err-already-exists)
    (map-set excuse-registry excuse-id
      {
        excuse-type: excuse-type,
        usage-count: u0,
        description: description,
        severity-level: u5,
        believability-score: u75,
        active: true
      }
    )
    (ok true)
  )
)

(define-public (upgrade-to-premium)
  (let
    (
      (profile (get-user-profile tx-sender))
    )
    (map-set user-profiles tx-sender (merge profile { is-premium: true }))
    (ok true)
  )
)

(define-public (reset-daily-limit)
  (let
    (
      (profile (get-user-profile tx-sender))
      (current-day (/ stacks-block-height u144))
    )
    (if (not (is-eq (get last-reset-day profile) current-day))
      (begin
        (map-set user-profiles tx-sender
          (merge profile
            {
              daily-use-count: u0,
              last-reset-day: current-day
            }
          )
        )
        (ok true)
      )
      (ok false)
    )
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-public (update-excuse-cost (new-cost uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set excuse-cost new-cost)
    (ok true)
  )
)

(define-public (deactivate-excuse (excuse-id uint))
  (let
    (
      (excuse (unwrap! (map-get? excuse-registry excuse-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set excuse-registry excuse-id (merge excuse { active: false }))
    (ok true)
  )
)

;; title: bandwidth-issue-randomizer
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

