;; Unlikely Convenience Orchestrator Contract
;; Arranges last-minute coincidences that resolve blockers right on cue

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-insufficient-credits (err u201))
(define-constant err-invalid-probability (err u202))
(define-constant err-blocker-not-found (err u203))
(define-constant err-already-resolved (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-timing-invalid (err u206))
(define-constant err-max-convenience-reached (err u207))

;; Data Variables
(define-data-var next-convenience-id uint u1)
(define-data-var next-blocker-id uint u1)
(define-data-var base-convenience-cost uint u150)
(define-data-var min-probability-score uint u100)
(define-data-var max-probability-score uint u1000)
(define-data-var resolution-reward uint u75)

;; Data Maps
(define-map user-convenience-credits principal uint)
(define-map convenience-events
  uint
  {
    orchestrator: principal,
    description: (string-ascii 256),
    probability-score: uint,
    timestamp: uint,
    timing-window: uint,
    blocker-id: (optional uint),
    executed: bool
  }
)
(define-map blocker-registry
  uint
  {
    owner: principal,
    description: (string-ascii 256),
    severity: uint,
    created-at: uint,
    resolved: bool,
    resolution-convenience-id: (optional uint)
  }
)
(define-map user-convenience-history principal (list 50 uint))
(define-map user-blocker-list principal (list 50 uint))
(define-map convenience-count-by-user principal uint)

;; Private Functions

(define-private (calculate-convenience-cost (probability-score uint) (timing-window uint))
  (let
    (
      (base-cost (var-get base-convenience-cost))
      (urgency-multiplier (if (<= timing-window u1) u3 (if (<= timing-window u5) u2 u1)))
      (probability-factor (/ probability-score u100))
    )
    (+ base-cost (* urgency-multiplier probability-factor))
  )
)

(define-private (is-valid-probability-score (score uint))
  (and (>= score (var-get min-probability-score)) 
       (<= score (var-get max-probability-score)))
)

(define-private (get-user-convenience-balance (user principal))
  (default-to u0 (map-get? user-convenience-credits user))
)

(define-private (update-convenience-credits (user principal) (amount uint) (operation (string-ascii 10)))
  (let
    (
      (current-balance (get-user-convenience-balance user))
    )
    (if (is-eq operation "add")
      (ok (map-set user-convenience-credits user (+ current-balance amount)))
      (if (>= current-balance amount)
        (ok (map-set user-convenience-credits user (- current-balance amount)))
        err-insufficient-credits
      )
    )
  )
)

(define-private (increment-convenience-count (user principal))
  (let
    (
      (current-count (default-to u0 (map-get? convenience-count-by-user user)))
    )
    (map-set convenience-count-by-user user (+ current-count u1))
  )
)

(define-private (is-timing-valid (timing-window uint))
  (and (>= timing-window u1) (<= timing-window u30))
)

;; Public Functions

(define-public (allocate-convenience-credits (user principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (update-convenience-credits user amount "add")
  )
)

(define-public (register-blocker 
  (description (string-ascii 256))
  (severity uint)
)
  (let
    (
      (blocker-id (var-get next-blocker-id))
      (user-blockers (default-to (list) (map-get? user-blocker-list tx-sender)))
    )
    (asserts! (and (>= severity u1) (<= severity u10)) err-invalid-probability)
    
    (map-set blocker-registry blocker-id {
      owner: tx-sender,
      description: description,
      severity: severity,
      created-at: stacks-block-height,
      resolved: false,
      resolution-convenience-id: none
    })
    
    (map-set user-blocker-list tx-sender (unwrap-panic (as-max-len? (append user-blockers blocker-id) u50)))
    (var-set next-blocker-id (+ blocker-id u1))
    
    (ok blocker-id)
  )
)

(define-public (orchestrate-convenience
  (description (string-ascii 256))
  (probability-score uint)
  (timing-window uint)
  (blocker-id (optional uint))
)
  (let
    (
      (convenience-id (var-get next-convenience-id))
      (cost (calculate-convenience-cost probability-score timing-window))
      (user-history (default-to (list) (map-get? user-convenience-history tx-sender)))
    )
    (asserts! (is-valid-probability-score probability-score) err-invalid-probability)
    (asserts! (is-timing-valid timing-window) err-timing-invalid)
    (try! (update-convenience-credits tx-sender cost "subtract"))
    
    (map-set convenience-events convenience-id {
      orchestrator: tx-sender,
      description: description,
      probability-score: probability-score,
      timestamp: stacks-block-height,
      timing-window: timing-window,
      blocker-id: blocker-id,
      executed: false
    })
    
    (map-set user-convenience-history tx-sender (unwrap-panic (as-max-len? (append user-history convenience-id) u50)))
    (increment-convenience-count tx-sender)
    (var-set next-convenience-id (+ convenience-id u1))
    
    (ok convenience-id)
  )
)

(define-public (resolve-blocker (blocker-id uint) (convenience-id uint))
  (let
    (
      (blocker (unwrap! (map-get? blocker-registry blocker-id) err-blocker-not-found))
      (convenience (unwrap! (map-get? convenience-events convenience-id) err-blocker-not-found))
      (blocker-owner (get owner blocker))
    )
    (asserts! (is-eq tx-sender blocker-owner) err-unauthorized)
    (asserts! (not (get resolved blocker)) err-already-resolved)
    
    (map-set blocker-registry blocker-id
      (merge blocker {
        resolved: true,
        resolution-convenience-id: (some convenience-id)
      })
    )
    
    (map-set convenience-events convenience-id
      (merge convenience {
        executed: true
      })
    )
    
    (try! (update-convenience-credits blocker-owner (var-get resolution-reward) "add"))
    
    (ok true)
  )
)

(define-public (update-base-convenience-cost (new-cost uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set base-convenience-cost new-cost))
  )
)

(define-public (update-resolution-reward (new-reward uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set resolution-reward new-reward))
  )
)

(define-public (update-probability-bounds (min-score uint) (max-score uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (< min-score max-score) err-invalid-probability)
    (var-set min-probability-score min-score)
    (ok (var-set max-probability-score max-score))
  )
)

;; Read-only Functions

(define-read-only (get-user-convenience-credits (user principal))
  (ok (get-user-convenience-balance user))
)

(define-read-only (get-convenience-details (convenience-id uint))
  (ok (map-get? convenience-events convenience-id))
)

(define-read-only (get-blocker-details (blocker-id uint))
  (ok (map-get? blocker-registry blocker-id))
)

(define-read-only (get-convenience-history (user principal))
  (ok (map-get? user-convenience-history user))
)

(define-read-only (get-user-blockers (user principal))
  (ok (map-get? user-blocker-list user))
)

(define-read-only (get-convenience-count (user principal))
  (ok (default-to u0 (map-get? convenience-count-by-user user)))
)

(define-read-only (get-next-convenience-id)
  (ok (var-get next-convenience-id))
)

(define-read-only (get-next-blocker-id)
  (ok (var-get next-blocker-id))
)

(define-read-only (get-base-cost)
  (ok (var-get base-convenience-cost))
)

(define-read-only (get-resolution-reward-amount)
  (ok (var-get resolution-reward))
)

(define-read-only (calculate-cost (probability-score uint) (timing-window uint))
  (ok (calculate-convenience-cost probability-score timing-window))
)

(define-read-only (get-probability-bounds)
  (ok {
    min: (var-get min-probability-score),
    max: (var-get max-probability-score)
  })
)

