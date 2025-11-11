;; SecureEscrow: Enterprise-Grade Multi-Signature Escrow System
;; Time-locked escrow with multi-party authorization and dispute resolution

;; Error Definitions
(define-constant ERR_INVALID_AMOUNT (err u2000))
(define-constant ERR_ESCROW_NOT_FOUND (err u2001))
(define-constant ERR_UNAUTHORIZED_SIGNER (err u2002))
(define-constant ERR_INSUFFICIENT_SIGNATURES (err u2003))
(define-constant ERR_INVALID_STATE (err u2004))
(define-constant ERR_TIMELOCK_ACTIVE (err u2005))
(define-constant ERR_RELEASE_BLOCKED (err u2006))

(define-constant MIN_REQUIRED_SIGNERS u2)
(define-constant MAX_SIGNERS u10)
(define-constant DISPUTE_PERIOD u288) ;; ~48 hours

(define-data-var next-escrow-id uint u1)
(define-data-var total-escrows uint u0)

(define-map escrows
  { escrow-id: uint }
  {
    initiator: principal,
    recipient: principal,
    amount: uint,
    required-signers: uint,
    created-at: uint,
    release-block: uint,
    status: (string-ascii 20), ;; "pending", "signed", "locked", "released", "disputed"
    signatures-count: uint
  }
)

(define-map escrow-signers
  { escrow-id: uint }
  { signers: (list 10 principal) }
)

(define-map escrow-approvals
  { escrow-id: uint, signer: principal }
  { approved: bool, approval-block: uint }
)

;; Validation Functions
(define-private (is-valid-principal-list (principals (list 10 principal)))
  (and (>= (len principals) MIN_REQUIRED_SIGNERS) (<= (len principals) MAX_SIGNERS))
)

(define-private (is-authorized-signer (escrow-id uint) (signer principal))
  (match (map-get? escrow-signers { escrow-id: escrow-id })
    signers-list (is-some (index-of? (get signers signers-list) signer))
    false
  )
)

;; Create Escrow
(define-public (create-escrow
  (recipient principal)
  (amount uint)
  (signers (list 10 principal))
  (lock-blocks uint))
  (let ((eid (var-get next-escrow-id)))
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (is-valid-principal-list signers) ERR_INVALID_AMOUNT)
    (asserts! (> lock-blocks u0) ERR_INVALID_AMOUNT)
    (map-set escrows { escrow-id: eid }
      {
        initiator: tx-sender,
        recipient: recipient,
        amount: amount,
        required-signers: (len signers),
        created-at: stacks-block-height,
        release-block: (+ stacks-block-height lock-blocks),
        status: "pending",
        signatures-count: u0
      }
    )
    (map-set escrow-signers { escrow-id: eid } { signers: signers })
    (var-set next-escrow-id (+ eid u1))
    (var-set total-escrows (+ (var-get total-escrows) u1))
    (ok eid)
  )
)

;; Sign Escrow Release
(define-public (approve-release (escrow-id uint))
  (let ((escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR_ESCROW_NOT_FOUND)))
    (asserts! (is-authorized-signer escrow-id tx-sender) ERR_UNAUTHORIZED_SIGNER)
    (asserts! (is-none (map-get? escrow-approvals { escrow-id: escrow-id, signer: tx-sender })) ERR_INVALID_STATE)
    (asserts! (or (is-eq (get status escrow) "pending") (is-eq (get status escrow) "signed")) ERR_INVALID_STATE)
    (map-set escrow-approvals { escrow-id: escrow-id, signer: tx-sender } { approved: true, approval-block: stacks-block-height })
    (let ((new-count (+ (get signatures-count escrow) u1)))
      (map-set escrows { escrow-id: escrow-id }
        (merge escrow { signatures-count: new-count, status: (if (>= new-count (get required-signers escrow)) "locked" "signed") })
      )
      (ok new-count)
    )
  )
)

;; Release Funds
(define-public (release-funds (escrow-id uint))
  (let ((escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR_ESCROW_NOT_FOUND)))
    (asserts! (is-eq (get status escrow) "locked") ERR_INVALID_STATE)
    (asserts! (>= stacks-block-height (get release-block escrow)) ERR_TIMELOCK_ACTIVE)
    (map-set escrows { escrow-id: escrow-id }
      (merge escrow { status: "released" })
    )
    (ok true)
  )
)

;; Dispute Resolution
(define-public (raise-dispute (escrow-id uint))
  (let ((escrow (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR_ESCROW_NOT_FOUND)))
    (asserts! (or (is-eq tx-sender (get initiator escrow)) (is-eq tx-sender (get recipient escrow))) ERR_UNAUTHORIZED_SIGNER)
    (asserts! (is-eq (get status escrow) "locked") ERR_INVALID_STATE)
    (asserts! (< (- stacks-block-height (get release-block escrow)) DISPUTE_PERIOD) ERR_RELEASE_BLOCKED)
    (map-set escrows { escrow-id: escrow-id }
      (merge escrow { status: "disputed" })
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-escrow (escrow-id uint))
  (map-get? escrows { escrow-id: escrow-id })
)

(define-read-only (get-escrow-signers (escrow-id uint))
  (map-get? escrow-signers { escrow-id: escrow-id })
)

(define-read-only (get-signer-approval (escrow-id uint) (signer principal))
  (map-get? escrow-approvals { escrow-id: escrow-id, signer: signer })
)

(define-read-only (get-total-escrows)
  (var-get total-escrows)
)