;; Event Security Staff Hiring Contract
;; Manages security personnel recruitment, attendance verification, and milestone payments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-invalid-time (err u106))
(define-constant err-already-processed (err u107))
(define-constant err-not-verified (err u108))
(define-constant err-invalid-amount (err u109))

;; Job status constants
(define-constant status-open u1)
(define-constant status-filled u2)
(define-constant status-in-progress u3)
(define-constant status-completed u4)
(define-constant status-cancelled u5)

;; Application status constants
(define-constant app-status-pending u1)
(define-constant app-status-approved u2)
(define-constant app-status-rejected u3)

;; Payment status constants
(define-constant payment-status-pending u1)
(define-constant payment-status-released u2)
(define-constant payment-status-disputed u3)

;; Data Variables
(define-data-var job-nonce uint u0)
(define-data-var application-nonce uint u0)
(define-data-var attendance-nonce uint u0)
(define-data-var payment-nonce uint u0)

;; Data Maps
(define-map jobs
  { job-id: uint }
  {
    organizer: principal,
    event-name: (string-ascii 100),
    location: (string-ascii 100),
    shift-start: uint,
    shift-end: uint,
    pay-rate: uint,
    positions-available: uint,
    positions-filled: uint,
    requirements: (string-ascii 200),
    status: uint,
    total-escrow: uint,
    created-at: uint
  }
)

(define-map applications
  { application-id: uint }
  {
    job-id: uint,
    applicant: principal,
    experience-years: uint,
    certifications: (string-ascii 200),
    status: uint,
    applied-at: uint,
    reviewed-at: (optional uint)
  }
)

(define-map attendance-records
  { attendance-id: uint }
  {
    job-id: uint,
    staff-member: principal,
    clock-in-time: uint,
    clock-out-time: (optional uint),
    verified-by: (optional principal),
    hours-worked: uint,
    is-verified: bool,
    created-at: uint
  }
)

(define-map payment-milestones
  { payment-id: uint }
  {
    job-id: uint,
    staff-member: principal,
    attendance-id: uint,
    amount: uint,
    status: uint,
    released-at: (optional uint),
    dispute-reason: (optional (string-ascii 200))
  }
)

(define-map job-assignments
  { job-id: uint, staff-member: principal }
  { is-assigned: bool, assignment-date: uint }
)

(define-map staff-applications
  { job-id: uint, applicant: principal }
  { application-id: uint }
)

;; Read-only functions
(define-read-only (get-job (job-id uint))
  (map-get? jobs { job-id: job-id })
)

(define-read-only (get-application (application-id uint))
  (map-get? applications { application-id: application-id })
)

(define-read-only (get-attendance-record (attendance-id uint))
  (map-get? attendance-records { attendance-id: attendance-id })
)

(define-read-only (get-payment-milestone (payment-id uint))
  (map-get? payment-milestones { payment-id: payment-id })
)

(define-read-only (get-job-assignment (job-id uint) (staff-member principal))
  (map-get? job-assignments { job-id: job-id, staff-member: staff-member })
)

(define-read-only (get-staff-application (job-id uint) (applicant principal))
  (map-get? staff-applications { job-id: job-id, applicant: applicant })
)

(define-read-only (get-job-nonce)
  (ok (var-get job-nonce))
)

(define-read-only (get-application-nonce)
  (ok (var-get application-nonce))
)

(define-read-only (get-attendance-nonce)
  (ok (var-get attendance-nonce))
)

(define-read-only (get-payment-nonce)
  (ok (var-get payment-nonce))
)

;; Private functions
(define-private (is-job-organizer (job-id uint) (caller principal))
  (match (map-get? jobs { job-id: job-id })
    job (is-eq (get organizer job) caller)
    false
  )
)


(define-private (calculate-payment (hours uint) (rate uint))
  (* hours rate)
)

;; Public functions
(define-public (create-job 
  (event-name (string-ascii 100))
  (location (string-ascii 100))
  (shift-start uint)
  (shift-end uint)
  (pay-rate uint)
  (positions-available uint)
  (requirements (string-ascii 200))
)
  (let
    (
      (job-id (+ (var-get job-nonce) u1))
      (current-time burn-block-height)
    )
    (asserts! (> shift-end shift-start) err-invalid-time)
    (asserts! (> pay-rate u0) err-invalid-amount)
    (asserts! (> positions-available u0) err-invalid-amount)
    
    (map-set jobs
      { job-id: job-id }
      {
        organizer: tx-sender,
        event-name: event-name,
        location: location,
        shift-start: shift-start,
        shift-end: shift-end,
        pay-rate: pay-rate,
        positions-available: positions-available,
        positions-filled: u0,
        requirements: requirements,
        status: status-open,
        total-escrow: u0,
        created-at: current-time
      }
    )
    (var-set job-nonce job-id)
    (ok job-id)
  )
)

(define-public (apply-for-job
  (job-id uint)
  (experience-years uint)
  (certifications (string-ascii 200))
)
  (let
    (
      (application-id (+ (var-get application-nonce) u1))
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
    )
    (asserts! (is-eq (get status job) status-open) err-invalid-status)
    (asserts! (is-none (map-get? staff-applications { job-id: job-id, applicant: tx-sender })) err-already-exists)
    
    (map-set applications
      { application-id: application-id }
      {
        job-id: job-id,
        applicant: tx-sender,
        experience-years: experience-years,
        certifications: certifications,
        status: app-status-pending,
        applied-at: burn-block-height,
        reviewed-at: none
      }
    )
    
    (map-set staff-applications
      { job-id: job-id, applicant: tx-sender }
      { application-id: application-id }
    )
    
    (var-set application-nonce application-id)
    (ok application-id)
  )
)

(define-public (review-application
  (application-id uint)
  (approved bool)
)
  (let
    (
      (application (unwrap! (map-get? applications { application-id: application-id }) err-not-found))
      (job-id (get job-id application))
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
      (applicant (get applicant application))
    )
    (asserts! (is-job-organizer job-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status application) app-status-pending) err-already-processed)
    (asserts! (< (get positions-filled job) (get positions-available job)) err-invalid-status)
    
    (if approved
      (begin
        (map-set applications
          { application-id: application-id }
          (merge application {
            status: app-status-approved,
            reviewed-at: (some burn-block-height)
          })
        )
        (map-set job-assignments
          { job-id: job-id, staff-member: applicant }
          { is-assigned: true, assignment-date: burn-block-height }
        )
        (map-set jobs
          { job-id: job-id }
          (merge job {
            positions-filled: (+ (get positions-filled job) u1),
            status: (if (is-eq (+ (get positions-filled job) u1) (get positions-available job))
              status-filled
              status-open
            )
          })
        )
        (ok true)
      )
      (begin
        (map-set applications
          { application-id: application-id }
          (merge application {
            status: app-status-rejected,
            reviewed-at: (some burn-block-height)
          })
        )
        (ok false)
      )
    )
  )
)

(define-public (fund-job (job-id uint) (amount uint))
  (let
    (
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
    )
    (asserts! (is-job-organizer job-id tx-sender) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set jobs
      { job-id: job-id }
      (merge job {
        total-escrow: (+ (get total-escrow job) amount)
      })
    )
    (ok true)
  )
)

(define-public (clock-in (job-id uint))
  (let
    (
      (attendance-id (+ (var-get attendance-nonce) u1))
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
      (assignment (unwrap! (map-get? job-assignments { job-id: job-id, staff-member: tx-sender }) err-unauthorized))
    )
    (asserts! (get is-assigned assignment) err-unauthorized)
    (asserts! (or (is-eq (get status job) status-filled) (is-eq (get status job) status-in-progress)) err-invalid-status)
    
    (map-set attendance-records
      { attendance-id: attendance-id }
      {
        job-id: job-id,
        staff-member: tx-sender,
        clock-in-time: burn-block-height,
        clock-out-time: none,
        verified-by: none,
        hours-worked: u0,
        is-verified: false,
        created-at: burn-block-height
      }
    )
    
    (if (is-eq (get status job) status-filled)
      (map-set jobs
        { job-id: job-id }
        (merge job { status: status-in-progress })
      )
      true
    )
    
    (var-set attendance-nonce attendance-id)
    (ok attendance-id)
  )
)

(define-public (clock-out (attendance-id uint))
  (let
    (
      (record (unwrap! (map-get? attendance-records { attendance-id: attendance-id }) err-not-found))
      (clock-out-time burn-block-height)
      (hours (if (> burn-block-height (get clock-in-time record))
               (/ (- burn-block-height (get clock-in-time record)) u3600)
               u0))
    )
    (asserts! (is-eq (get staff-member record) tx-sender) err-unauthorized)
    (asserts! (is-none (get clock-out-time record)) err-already-processed)
    (asserts! (> clock-out-time (get clock-in-time record)) err-invalid-time)
    
    (map-set attendance-records
      { attendance-id: attendance-id }
      (merge record {
        clock-out-time: (some clock-out-time),
        hours-worked: hours
      })
    )
    (ok hours)
  )
)

(define-public (verify-attendance (attendance-id uint))
  (let
    (
      (record (unwrap! (map-get? attendance-records { attendance-id: attendance-id }) err-not-found))
      (job-id (get job-id record))
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
    )
    (asserts! (is-job-organizer job-id tx-sender) err-unauthorized)
    (asserts! (is-some (get clock-out-time record)) err-invalid-status)
    (asserts! (not (get is-verified record)) err-already-processed)
    
    (map-set attendance-records
      { attendance-id: attendance-id }
      (merge record {
        verified-by: (some tx-sender),
        is-verified: true
      })
    )
    (ok true)
  )
)

(define-public (create-payment-milestone (attendance-id uint))
  (let
    (
      (payment-id (+ (var-get payment-nonce) u1))
      (record (unwrap! (map-get? attendance-records { attendance-id: attendance-id }) err-not-found))
      (job-id (get job-id record))
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
      (payment-amount (calculate-payment (get hours-worked record) (get pay-rate job)))
    )
    (asserts! (is-eq (get staff-member record) tx-sender) err-unauthorized)
    (asserts! (get is-verified record) err-not-verified)
    (asserts! (>= (get total-escrow job) payment-amount) err-insufficient-funds)
    
    (map-set payment-milestones
      { payment-id: payment-id }
      {
        job-id: job-id,
        staff-member: tx-sender,
        attendance-id: attendance-id,
        amount: payment-amount,
        status: payment-status-pending,
        released-at: none,
        dispute-reason: none
      }
    )
    
    (var-set payment-nonce payment-id)
    (ok payment-id)
  )
)

(define-public (release-payment (payment-id uint))
  (let
    (
      (payment (unwrap! (map-get? payment-milestones { payment-id: payment-id }) err-not-found))
      (job-id (get job-id payment))
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
      (staff-member (get staff-member payment))
      (amount (get amount payment))
    )
    (asserts! (is-job-organizer job-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status payment) payment-status-pending) err-already-processed)
    (asserts! (>= (get total-escrow job) amount) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? amount tx-sender staff-member)))
    
    (map-set payment-milestones
      { payment-id: payment-id }
      (merge payment {
        status: payment-status-released,
        released-at: (some burn-block-height)
      })
    )
    
    (map-set jobs
      { job-id: job-id }
      (merge job {
        total-escrow: (- (get total-escrow job) amount)
      })
    )
    (ok true)
  )
)

(define-public (dispute-payment (payment-id uint) (reason (string-ascii 200)))
  (let
    (
      (payment (unwrap! (map-get? payment-milestones { payment-id: payment-id }) err-not-found))
    )
    (asserts! (is-eq (get staff-member payment) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status payment) payment-status-pending) err-already-processed)
    
    (map-set payment-milestones
      { payment-id: payment-id }
      (merge payment {
        status: payment-status-disputed,
        dispute-reason: (some reason)
      })
    )
    (ok true)
  )
)

(define-public (resolve-dispute (payment-id uint) (approve-payment bool))
  (let
    (
      (payment (unwrap! (map-get? payment-milestones { payment-id: payment-id }) err-not-found))
      (job-id (get job-id payment))
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
      (staff-member (get staff-member payment))
      (amount (get amount payment))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status payment) payment-status-disputed) err-invalid-status)
    
    (if approve-payment
      (begin
        (try! (as-contract (stx-transfer? amount tx-sender staff-member)))
        (map-set payment-milestones
          { payment-id: payment-id }
          (merge payment {
            status: payment-status-released,
            released-at: (some burn-block-height)
          })
        )
        (map-set jobs
          { job-id: job-id }
          (merge job {
            total-escrow: (- (get total-escrow job) amount)
          })
        )
        (ok true)
      )
      (begin
        (map-set payment-milestones
          { payment-id: payment-id }
          (merge payment {
            status: payment-status-pending
          })
        )
        (ok false)
      )
    )
  )
)

(define-public (cancel-job (job-id uint))
  (let
    (
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
      (escrow-amount (get total-escrow job))
    )
    (asserts! (is-job-organizer job-id tx-sender) err-unauthorized)
    (asserts! (not (is-eq (get status job) status-completed)) err-invalid-status)
    
    (if (> escrow-amount u0)
      (try! (as-contract (stx-transfer? escrow-amount tx-sender (get organizer job))))
      true
    )
    
    (map-set jobs
      { job-id: job-id }
      (merge job {
        status: status-cancelled,
        total-escrow: u0
      })
    )
    (ok true)
  )
)

(define-public (complete-job (job-id uint))
  (let
    (
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
    )
    (asserts! (is-job-organizer job-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status job) status-in-progress) err-invalid-status)
    
    (map-set jobs
      { job-id: job-id }
      (merge job {
        status: status-completed
      })
    )
    (ok true)
  )
)

(define-public (withdraw-remaining-escrow (job-id uint))
  (let
    (
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
      (escrow-amount (get total-escrow job))
    )
    (asserts! (is-job-organizer job-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status job) status-completed) err-invalid-status)
    (asserts! (> escrow-amount u0) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? escrow-amount tx-sender tx-sender)))
    
    (map-set jobs
      { job-id: job-id }
      (merge job {
        total-escrow: u0
      })
    )
    (ok escrow-amount)
  )
)

