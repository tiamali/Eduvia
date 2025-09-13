;; Eduvia Smart Contract
;; A decentralized scholarship funding platform for students and educators

;; Constants
(define-constant fund-administrator tx-sender)
(define-constant err-administrator-only (err u300))
(define-constant err-invalid-donation-amount (err u301))
(define-constant err-insufficient-wallet-balance (err u302))
(define-constant err-scholarship-not-found (err u303))
(define-constant err-already-disbursed (err u304))
(define-constant err-unauthorized-access (err u305))

;; Data Variables
(define-data-var operational-fee-rate uint u200) ;; 2% = 200 basis points
(define-data-var total-scholarships-created uint u0)
(define-data-var total-operational-fees uint u0)
(define-data-var fund-operational bool true)

;; Data Maps
(define-map scholarships
  { scholarship-id: uint }
  {
    donor: principal,
    student: principal,
    donation-amount: uint,
    motivation-note: (string-ascii 280),
    creation-time: uint,
    disbursed: bool
  }
)

(define-map student-scholarship-count principal uint)
(define-map student-total-received principal uint)
(define-map donor-total-contributed principal uint)

;; Private Functions
(define-private (get-next-scholarship-id)
  (+ (var-get total-scholarships-created) u1)
)

(define-private (calculate-operational-fee (donation-amount uint))
  (/ (* donation-amount (var-get operational-fee-rate)) u10000)
)

(define-private (calculate-student-allocation (donation-amount uint))
  (- donation-amount (calculate-operational-fee donation-amount))
)

;; Read-only Functions
(define-read-only (get-scholarship-details (scholarship-id uint))
  (map-get? scholarships { scholarship-id: scholarship-id })
)

(define-read-only (get-student-scholarship-count (student principal))
  (default-to u0 (map-get? student-scholarship-count student))
)

(define-read-only (get-student-total-received (student principal))
  (default-to u0 (map-get? student-total-received student))
)

(define-read-only (get-donor-total-contributed (donor principal))
  (default-to u0 (map-get? donor-total-contributed donor))
)

(define-read-only (get-operational-fee-rate)
  (var-get operational-fee-rate)
)

(define-read-only (get-total-scholarships-created)
  (var-get total-scholarships-created)
)

(define-read-only (get-total-operational-fees)
  (var-get total-operational-fees)
)

(define-read-only (is-fund-operational)
  (var-get fund-operational)
)

(define-read-only (get-fund-balance)
  (stx-get-balance (as-contract tx-sender))
)

;; Public Functions
(define-public (create-scholarship (student principal) (donation-amount uint) (motivation-note (string-ascii 280)))
  (let
    (
      (scholarship-id (get-next-scholarship-id))
      (operational-fee (calculate-operational-fee donation-amount))
      (student-allocation (calculate-student-allocation donation-amount))
    )
    (asserts! (var-get fund-operational) (err u306))
    (asserts! (> donation-amount u0) err-invalid-donation-amount)
    (asserts! (>= (stx-get-balance tx-sender) donation-amount) err-insufficient-wallet-balance)
    (asserts! (not (is-eq tx-sender student)) (err u307))
    
    ;; Transfer STX from donor to contract
    (try! (stx-transfer? donation-amount tx-sender (as-contract tx-sender)))
    
    ;; Store scholarship details
    (map-set scholarships
      { scholarship-id: scholarship-id }
      {
        donor: tx-sender,
        student: student,
        donation-amount: donation-amount,
        motivation-note: motivation-note,
        creation-time: burn-block-height,
        disbursed: false
      }
    )
    
    ;; Update student statistics
    (map-set student-scholarship-count student (+ (get-student-scholarship-count student) u1))
    (map-set student-total-received student (+ (get-student-total-received student) student-allocation))
    (map-set donor-total-contributed tx-sender (+ (get-donor-total-contributed tx-sender) donation-amount))
    
    ;; Update contract statistics
    (var-set total-scholarships-created scholarship-id)
    (var-set total-operational-fees (+ (var-get total-operational-fees) operational-fee))
    
    (print {
      event: "scholarship-created",
      scholarship-id: scholarship-id,
      donor: tx-sender,
      student: student,
      donation-amount: donation-amount,
      student-allocation: student-allocation,
      operational-fee: operational-fee,
      motivation-note: motivation-note
    })
    
    (ok scholarship-id)
  )
)

(define-public (disburse-scholarship (scholarship-id uint))
  (let
    (
      (scholarship-data (unwrap! (get-scholarship-details scholarship-id) err-scholarship-not-found))
      (student (get student scholarship-data))
      (donation-amount (get donation-amount scholarship-data))
      (disbursed (get disbursed scholarship-data))
      (operational-fee (calculate-operational-fee donation-amount))
      (student-allocation (calculate-student-allocation donation-amount))
    )
    (asserts! (is-eq tx-sender student) err-unauthorized-access)
    (asserts! (not disbursed) err-already-disbursed)
    
    ;; Transfer allocation to student
    (try! (as-contract (stx-transfer? student-allocation tx-sender student)))
    
    ;; Mark scholarship as disbursed
    (map-set scholarships
      { scholarship-id: scholarship-id }
      (merge scholarship-data { disbursed: true })
    )
    
    (print {
      event: "scholarship-disbursed",
      scholarship-id: scholarship-id,
      student: student,
      amount: student-allocation
    })
    
    (ok student-allocation)
  )
)

(define-public (batch-disburse-scholarships (scholarship-ids (list 50 uint)))
  (let
    (
      (results (map disburse-scholarship scholarship-ids))
    )
    (fold check-disbursement-result results (ok u0))
  )
)

(define-private (check-disbursement-result (result (response uint uint)) (acc (response uint uint)))
  (match result
    success (match acc
      acc-success (ok (+ success acc-success))
      acc-error (err acc-error)
    )
    error (err error)
  )
)

;; Admin Functions
(define-public (adjust-operational-fee-rate (new-fee-rate uint))
  (begin
    (asserts! (is-eq tx-sender fund-administrator) err-administrator-only)
    (asserts! (<= new-fee-rate u1000) (err u308)) ;; Max 10%
    (var-set operational-fee-rate new-fee-rate)
    (print { event: "operational-fee-rate-adjusted", new-fee-rate: new-fee-rate })
    (ok true)
  )
)

(define-public (suspend-fund-operations)
  (begin
    (asserts! (is-eq tx-sender fund-administrator) err-administrator-only)
    (var-set fund-operational false)
    (print { event: "fund-operations-suspended" })
    (ok true)
  )
)

(define-public (resume-fund-operations)
  (begin
    (asserts! (is-eq tx-sender fund-administrator) err-administrator-only)
    (var-set fund-operational true)
    (print { event: "fund-operations-resumed" })
    (ok true)
  )
)

(define-public (withdraw-operational-fees)
  (let
    (
      (fees-to-withdraw (var-get total-operational-fees))
    )
    (asserts! (is-eq tx-sender fund-administrator) err-administrator-only)
    (asserts! (> fees-to-withdraw u0) (err u309))
    
    (try! (as-contract (stx-transfer? fees-to-withdraw tx-sender fund-administrator)))
    (var-set total-operational-fees u0)
    
    (print {
      event: "operational-fees-withdrawn",
      amount: fees-to-withdraw,
      recipient: fund-administrator
    })
    
    (ok fees-to-withdraw)
  )
)

;; Emergency function to withdraw all funds (only administrator)
(define-public (emergency-fund-withdrawal)
  (let
    (
      (fund-balance (get-fund-balance))
    )
    (asserts! (is-eq tx-sender fund-administrator) err-administrator-only)
    (asserts! (> fund-balance u0) (err u310))
    
    (try! (as-contract (stx-transfer? fund-balance tx-sender fund-administrator)))
    
    (print {
      event: "emergency-fund-withdrawal",
      amount: fund-balance,
      recipient: fund-administrator
    })
    
    (ok fund-balance)
  )
)