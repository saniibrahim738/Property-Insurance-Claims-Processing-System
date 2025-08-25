;; Claims Manager Contract
;; Central management for insurance claims processing

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CLAIM-NOT-FOUND (err u101))
(define-constant ERR-INVALID-STATUS (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-CLAIM-EXISTS (err u104))

;; Claim status constants
(define-constant STATUS-SUBMITTED u1)
(define-constant STATUS-UNDER-ASSESSMENT u2)
(define-constant STATUS-UNDER-REVIEW u3)
(define-constant STATUS-APPROVED u4)
(define-constant STATUS-REJECTED u5)
(define-constant STATUS-IN-REPAIR u6)
(define-constant STATUS-COMPLETED u7)

;; Data structures
(define-map claims
  { claim-id: uint }
  {
    policy-holder: principal,
    property-address: (string-ascii 200),
    damage-type: (string-ascii 50),
    estimated-cost: uint,
    status: uint,
    created-at: uint,
    updated-at: uint,
    assessor: (optional principal),
    contractor: (optional principal)
  }
)

(define-map claim-timeline
  { claim-id: uint, event-id: uint }
  {
    event-type: (string-ascii 50),
    description: (string-ascii 200),
    timestamp: uint,
    actor: principal
  }
)

;; Data variables
(define-data-var next-claim-id uint u1)
(define-data-var contract-admin principal CONTRACT-OWNER)

;; Authorization functions
(define-private (is-authorized (caller principal))
  (or (is-eq caller (var-get contract-admin))
      (is-eq caller CONTRACT-OWNER))
)

;; Claim management functions
(define-public (submit-claim
  (property-address (string-ascii 200))
  (damage-type (string-ascii 50))
  (estimated-cost uint))
  (let ((claim-id (var-get next-claim-id)))
    (asserts! (> estimated-cost u0) ERR-INVALID-AMOUNT)
    (asserts! (is-none (map-get? claims { claim-id: claim-id })) ERR-CLAIM-EXISTS)

    (map-set claims
      { claim-id: claim-id }
      {
        policy-holder: tx-sender,
        property-address: property-address,
        damage-type: damage-type,
        estimated-cost: estimated-cost,
        status: STATUS-SUBMITTED,
        created-at: block-height,
        updated-at: block-height,
        assessor: none,
        contractor: none
      }
    )

    (map-set claim-timeline
      { claim-id: claim-id, event-id: u1 }
      {
        event-type: "CLAIM_SUBMITTED",
        description: "Initial claim submission",
        timestamp: block-height,
        actor: tx-sender
      }
    )

    (var-set next-claim-id (+ claim-id u1))
    (ok claim-id)
  )
)

(define-public (update-claim-status (claim-id uint) (new-status uint))
  (let ((claim (unwrap! (map-get? claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND)))
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= new-status u1) (<= new-status u7)) ERR-INVALID-STATUS)

    (map-set claims
      { claim-id: claim-id }
      (merge claim { status: new-status, updated-at: block-height })
    )

    (ok true)
  )
)

(define-public (assign-assessor (claim-id uint) (assessor principal))
  (let ((claim (unwrap! (map-get? claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND)))
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)

    (map-set claims
      { claim-id: claim-id }
      (merge claim {
        assessor: (some assessor),
        status: STATUS-UNDER-ASSESSMENT,
        updated-at: block-height
      })
    )

    (ok true)
  )
)

(define-public (assign-contractor (claim-id uint) (contractor principal))
  (let ((claim (unwrap! (map-get? claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND)))
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)

    (map-set claims
      { claim-id: claim-id }
      (merge claim {
        contractor: (some contractor),
        status: STATUS-IN-REPAIR,
        updated-at: block-height
      })
    )

    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-claim (claim-id uint))
  (map-get? claims { claim-id: claim-id })
)

(define-read-only (get-claim-timeline (claim-id uint) (event-id uint))
  (map-get? claim-timeline { claim-id: claim-id, event-id: event-id })
)

(define-read-only (get-next-claim-id)
  (var-get next-claim-id)
)

(define-read-only (is-claim-owner (claim-id uint) (caller principal))
  (match (map-get? claims { claim-id: claim-id })
    claim (is-eq (get policy-holder claim) caller)
    false
  )
)
