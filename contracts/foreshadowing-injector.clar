;; Foreshadowing Injector Contract
;; Subtly inserts clues into calendars and chats to justify later successes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-credits (err u101))
(define-constant err-invalid-foreshadowing (err u102))
(define-constant err-already-validated (err u103))
(define-constant err-not-found (err u104))
(define-constant err-expired (err u105))
(define-constant err-invalid-timestamp (err u106))
(define-constant err-unauthorized (err u107))

;; Data Variables
(define-data-var next-foreshadowing-id uint u1)
(define-data-var base-credit-cost uint u100)
(define-data-var max-foreshadowing-duration uint u30) ;; days
(define-data-var validation-reward uint u50)

;; Data Maps
(define-map user-credits principal uint)
(define-map foreshadowing-events
  uint
  {
    creator: principal,
    clue: (string-ascii 256),
    timestamp: uint,
    expiry: uint,
    plausibility-score: uint,
    validated: bool,
    outcome: (optional (string-ascii 256))
  }
)
(define-map user-foreshadowing-list principal (list 50 uint))
(define-map active-foreshadowing-count principal uint)

;; Private Functions

(define-private (calculate-credit-cost (plausibility-score uint) (duration uint))
  (let
    (
      (base-cost (var-get base-credit-cost))
      (duration-multiplier (/ duration u7))
      (plausibility-factor (/ plausibility-score u100))
    )
    (+ base-cost (* duration-multiplier plausibility-factor))
  )
)

(define-private (is-valid-plausibility (score uint))
  (and (>= score u1) (<= score u1000))
)

(define-private (is-expired (expiry uint))
  (> stacks-block-height expiry)
)

(define-private (get-user-credit-balance (user principal))
  (default-to u0 (map-get? user-credits user))
)

(define-private (update-user-credits (user principal) (amount uint) (operation (string-ascii 10)))
  (let
    (
      (current-balance (get-user-credit-balance user))
    )
    (if (is-eq operation "add")
      (ok (map-set user-credits user (+ current-balance amount)))
      (if (>= current-balance amount)
        (ok (map-set user-credits user (- current-balance amount)))
        err-insufficient-credits
      )
    )
  )
)

(define-private (increment-foreshadowing-count (user principal))
  (let
    (
      (current-count (default-to u0 (map-get? active-foreshadowing-count user)))
    )
    (map-set active-foreshadowing-count user (+ current-count u1))
  )
)

(define-private (decrement-foreshadowing-count (user principal))
  (let
    (
      (current-count (default-to u0 (map-get? active-foreshadowing-count user)))
    )
    (if (> current-count u0)
      (map-set active-foreshadowing-count user (- current-count u1))
      false
    )
  )
)

;; Public Functions

(define-public (allocate-credits (user principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (update-user-credits user amount "add")
  )
)

(define-public (inject-foreshadowing 
  (clue (string-ascii 256))
  (plausibility-score uint)
  (duration uint)
)
  (let
    (
      (foreshadowing-id (var-get next-foreshadowing-id))
      (cost (calculate-credit-cost plausibility-score duration))
      (expiry (+ stacks-block-height duration))
      (user-list (default-to (list) (map-get? user-foreshadowing-list tx-sender)))
    )
    (asserts! (is-valid-plausibility plausibility-score) err-invalid-foreshadowing)
    (asserts! (<= duration (var-get max-foreshadowing-duration)) err-invalid-timestamp)
    (try! (update-user-credits tx-sender cost "subtract"))
    
    (map-set foreshadowing-events foreshadowing-id {
      creator: tx-sender,
      clue: clue,
      timestamp: stacks-block-height,
      expiry: expiry,
      plausibility-score: plausibility-score,
      validated: false,
      outcome: none
    })
    
    (map-set user-foreshadowing-list tx-sender (unwrap-panic (as-max-len? (append user-list foreshadowing-id) u50)))
    (increment-foreshadowing-count tx-sender)
    (var-set next-foreshadowing-id (+ foreshadowing-id u1))
    
    (ok foreshadowing-id)
  )
)

(define-public (validate-outcome (foreshadowing-id uint) (outcome (string-ascii 256)))
  (let
    (
      (foreshadowing (unwrap! (map-get? foreshadowing-events foreshadowing-id) err-not-found))
      (creator (get creator foreshadowing))
    )
    (asserts! (is-eq tx-sender creator) err-unauthorized)
    (asserts! (not (get validated foreshadowing)) err-already-validated)
    (asserts! (not (is-expired (get expiry foreshadowing))) err-expired)
    
    (map-set foreshadowing-events foreshadowing-id
      (merge foreshadowing {
        validated: true,
        outcome: (some outcome)
      })
    )
    
    (try! (update-user-credits creator (var-get validation-reward) "add"))
    (decrement-foreshadowing-count creator)
    
    (ok true)
  )
)

(define-public (cancel-foreshadowing (foreshadowing-id uint))
  (let
    (
      (foreshadowing (unwrap! (map-get? foreshadowing-events foreshadowing-id) err-not-found))
      (creator (get creator foreshadowing))
    )
    (asserts! (is-eq tx-sender creator) err-unauthorized)
    (asserts! (not (get validated foreshadowing)) err-already-validated)
    
    (map-delete foreshadowing-events foreshadowing-id)
    (decrement-foreshadowing-count creator)
    
    (ok true)
  )
)

(define-public (update-base-credit-cost (new-cost uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set base-credit-cost new-cost))
  )
)

(define-public (update-validation-reward (new-reward uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set validation-reward new-reward))
  )
)

;; Read-only Functions

(define-read-only (get-user-credits (user principal))
  (ok (get-user-credit-balance user))
)

(define-read-only (get-foreshadowing-details (foreshadowing-id uint))
  (ok (map-get? foreshadowing-events foreshadowing-id))
)

(define-read-only (get-user-foreshadowing (user principal))
  (ok (map-get? user-foreshadowing-list user))
)

(define-read-only (get-active-count (user principal))
  (ok (default-to u0 (map-get? active-foreshadowing-count user)))
)

(define-read-only (get-next-id)
  (ok (var-get next-foreshadowing-id))
)

(define-read-only (get-base-cost)
  (ok (var-get base-credit-cost))
)

(define-read-only (get-validation-reward-amount)
  (ok (var-get validation-reward))
)

(define-read-only (calculate-foreshadowing-cost (plausibility-score uint) (duration uint))
  (ok (calculate-credit-cost plausibility-score duration))
)

