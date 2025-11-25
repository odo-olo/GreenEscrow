;; title: GreenEscrow
;; version: 1.0.0
;; summary: Carbon credits escrow system with milestone-based releases
;; description: Holds carbon credits in escrow for project milestone-based releases.
;;              Allows buyers to deposit credits, sellers to claim after milestone completion,
;;              and includes dispute resolution mechanisms.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-milestone-not-completed (err u106))
(define-constant err-already-released (err u107))
(define-constant err-escrow-locked (err u108))
(define-constant err-invalid-milestone (err u109))

;; data vars
(define-data-var escrow-id-nonce uint u0)

;; data maps
;; Stores escrow details
(define-map escrows
  { escrow-id: uint }
  {
    buyer: principal,
    seller: principal,
    total-credits: uint,
    released-credits: uint,
    created-at: uint,
    is-active: bool
  }
)

;; Stores milestone information for each escrow
(define-map milestones
  { escrow-id: uint, milestone-id: uint }
  {
    description: (string-ascii 256),
    credits-amount: uint,
    is-completed: bool,
    is-released: bool,
    completed-at: (optional uint),
    released-at: (optional uint)
  }
)

;; Tracks the total number of milestones for each escrow
(define-map escrow-milestone-count
  { escrow-id: uint }
  { count: uint }
)

;; Tracks disputes
(define-map disputes
  { escrow-id: uint }
  {
    raised-by: principal,
    reason: (string-ascii 512),
    is-resolved: bool,
    raised-at: uint
  }
)

;; private functions

;; Generate next escrow ID
(define-private (get-next-escrow-id)
  (let ((current-id (var-get escrow-id-nonce)))
    (var-set escrow-id-nonce (+ current-id u1))
    current-id
  )
)

;; public functions

;; Create a new escrow with milestones
(define-public (create-escrow (seller principal) (total-credits uint) (milestone-count uint))
  (let
    (
      (escrow-id (get-next-escrow-id))
      (buyer tx-sender)
    )
    (asserts! (> total-credits u0) err-invalid-amount)
    (asserts! (> milestone-count u0) err-invalid-milestone)

    ;; Create the escrow
    (map-set escrows
      { escrow-id: escrow-id }
      {
        buyer: buyer,
        seller: seller,
        total-credits: total-credits,
        released-credits: u0,
        created-at: stacks-block-height,
        is-active: true
      }
    )

    ;; Set milestone count
    (map-set escrow-milestone-count
      { escrow-id: escrow-id }
      { count: milestone-count }
    )

    (ok escrow-id)
  )
)

;; Add milestone details to an escrow
(define-public (add-milestone
  (escrow-id uint)
  (milestone-id uint)
  (description (string-ascii 256))
  (credits-amount uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) err-not-found))
      (milestone-count-data (unwrap! (map-get? escrow-milestone-count { escrow-id: escrow-id }) err-not-found))
    )
    ;; Only buyer can add milestones
    (asserts! (is-eq tx-sender (get buyer escrow-data)) err-unauthorized)
    (asserts! (> credits-amount u0) err-invalid-amount)
    (asserts! (< milestone-id (get count milestone-count-data)) err-invalid-milestone)

    ;; Check if milestone already exists
    (asserts! (is-none (map-get? milestones { escrow-id: escrow-id, milestone-id: milestone-id }))
              err-already-exists)

    ;; Add milestone
    (map-set milestones
      { escrow-id: escrow-id, milestone-id: milestone-id }
      {
        description: description,
        credits-amount: credits-amount,
        is-completed: false,
        is-released: false,
        completed-at: none,
        released-at: none
      }
    )

    (ok true)
  )
)

;; Deposit carbon credits into escrow (by buyer)
(define-public (deposit-credits (escrow-id uint) (amount uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) err-not-found))
    )
    ;; Only buyer can deposit
    (asserts! (is-eq tx-sender (get buyer escrow-data)) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get is-active escrow-data) err-escrow-locked)

    ;; In a real implementation, this would interact with an SIP-010 token
    ;; For now, we'll just track the deposit symbolically

    (ok true)
  )
)

;; Mark milestone as completed (by seller)
(define-public (complete-milestone (escrow-id uint) (milestone-id uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) err-not-found))
      (milestone-data (unwrap! (map-get? milestones { escrow-id: escrow-id, milestone-id: milestone-id })
                                err-not-found))
    )
    ;; Only seller can mark as completed
    (asserts! (is-eq tx-sender (get seller escrow-data)) err-unauthorized)
    (asserts! (not (get is-completed milestone-data)) err-already-released)
    (asserts! (get is-active escrow-data) err-escrow-locked)

    ;; Update milestone status
    (map-set milestones
      { escrow-id: escrow-id, milestone-id: milestone-id }
      (merge milestone-data {
        is-completed: true,
        completed-at: (some stacks-block-height)
      })
    )

    (ok true)
  )
)

;; Release credits for a completed milestone (by buyer)
(define-public (release-milestone-credits (escrow-id uint) (milestone-id uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) err-not-found))
      (milestone-data (unwrap! (map-get? milestones { escrow-id: escrow-id, milestone-id: milestone-id })
                                err-not-found))
    )
    ;; Only buyer can release credits
    (asserts! (is-eq tx-sender (get buyer escrow-data)) err-unauthorized)
    (asserts! (get is-completed milestone-data) err-milestone-not-completed)
    (asserts! (not (get is-released milestone-data)) err-already-released)
    (asserts! (get is-active escrow-data) err-escrow-locked)

    ;; Update milestone as released
    (map-set milestones
      { escrow-id: escrow-id, milestone-id: milestone-id }
      (merge milestone-data {
        is-released: true,
        released-at: (some stacks-block-height)
      })
    )

    ;; Update escrow released credits
    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow-data {
        released-credits: (+ (get released-credits escrow-data) (get credits-amount milestone-data))
      })
    )

    ;; In a real implementation, this would transfer SIP-010 tokens to the seller

    (ok true)
  )
)

;; Raise a dispute on an escrow
(define-public (raise-dispute (escrow-id uint) (reason (string-ascii 512)))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) err-not-found))
    )
    ;; Either buyer or seller can raise a dispute
    (asserts! (or (is-eq tx-sender (get buyer escrow-data))
                  (is-eq tx-sender (get seller escrow-data)))
              err-unauthorized)
    (asserts! (is-none (map-get? disputes { escrow-id: escrow-id })) err-already-exists)

    ;; Create dispute
    (map-set disputes
      { escrow-id: escrow-id }
      {
        raised-by: tx-sender,
        reason: reason,
        is-resolved: false,
        raised-at: stacks-block-height
      }
    )

    ;; Lock the escrow
    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow-data { is-active: false })
    )

    (ok true)
  )
)

;; Resolve a dispute (by contract owner)
(define-public (resolve-dispute (escrow-id uint) (activate-escrow bool))
  (let
    (
      (dispute-data (unwrap! (map-get? disputes { escrow-id: escrow-id }) err-not-found))
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) err-not-found))
    )
    ;; Only contract owner can resolve disputes
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get is-resolved dispute-data)) err-already-released)

    ;; Mark dispute as resolved
    (map-set disputes
      { escrow-id: escrow-id }
      (merge dispute-data { is-resolved: true })
    )

    ;; Optionally reactivate the escrow
    (if activate-escrow
      (map-set escrows
        { escrow-id: escrow-id }
        (merge escrow-data { is-active: true })
      )
      true
    )

    (ok true)
  )
)

;; Cancel escrow (only if no milestones released)
(define-public (cancel-escrow (escrow-id uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) err-not-found))
    )
    ;; Only buyer can cancel
    (asserts! (is-eq tx-sender (get buyer escrow-data)) err-unauthorized)
    (asserts! (is-eq (get released-credits escrow-data) u0) err-already-released)

    ;; Deactivate escrow
    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow-data { is-active: false })
    )

    (ok true)
  )
)

;; read only functions

;; Get escrow details
(define-read-only (get-escrow (escrow-id uint))
  (map-get? escrows { escrow-id: escrow-id })
)

;; Get milestone details
(define-read-only (get-milestone (escrow-id uint) (milestone-id uint))
  (map-get? milestones { escrow-id: escrow-id, milestone-id: milestone-id })
)

;; Get total milestone count for an escrow
(define-read-only (get-milestone-count (escrow-id uint))
  (map-get? escrow-milestone-count { escrow-id: escrow-id })
)

;; Get dispute details
(define-read-only (get-dispute (escrow-id uint))
  (map-get? disputes { escrow-id: escrow-id })
)

;; Check if milestone is completed
(define-read-only (is-milestone-completed (escrow-id uint) (milestone-id uint))
  (match (map-get? milestones { escrow-id: escrow-id, milestone-id: milestone-id })
    milestone-data (ok (get is-completed milestone-data))
    err-not-found
  )
)

;; Check if milestone is released
(define-read-only (is-milestone-released (escrow-id uint) (milestone-id uint))
  (match (map-get? milestones { escrow-id: escrow-id, milestone-id: milestone-id })
    milestone-data (ok (get is-released milestone-data))
    err-not-found
  )
)

;; Get escrow progress (released vs total credits)
(define-read-only (get-escrow-progress (escrow-id uint))
  (match (map-get? escrows { escrow-id: escrow-id })
    escrow-data (ok {
      total-credits: (get total-credits escrow-data),
      released-credits: (get released-credits escrow-data),
      progress-percentage: (/ (* (get released-credits escrow-data) u100) (get total-credits escrow-data))
    })
    err-not-found
  )
)

;; Get current escrow ID nonce
(define-read-only (get-current-escrow-id)
  (ok (var-get escrow-id-nonce))
)
