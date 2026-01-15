;; scholarship-distribution.clar - Educational grants management system
;; Multi-stage review workflow for scholarship allocation

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_STATE (err u102))
(define-constant ERR_INSUFFICIENT_FUNDS (err u103))
(define-constant ERR_INVALID_INPUT (err u104))
(define-constant ERR_DUPLICATE_ENTRY (err u105))
(define-constant ERR_AMOUNT_EXCEEDS_LIMIT (err u106))
(define-constant ERR_NOT_ELIGIBLE (err u107))

;; Constants
(define-constant FUND_STATUS {active: u1, paused: u2, closed: u3})
(define-constant APPLICATION_STATUS {submitted: u1, under-review: u2, approved: u3, rejected: u4, funded: u5})
(define-constant EDUCATION_LEVEL {secondary: u1, bachelor: u2, master: u3, phd: u4})
(define-constant MAX_SCHOLARSHIP_AMOUNT u2000000000) ;; 2 billion STX max per student
(define-constant ZERO_ADDRESS 'SP000000000000000000002Q6VF78)

;; Data variables
(define-data-var fund-administrator principal tx-sender)
(define-data-var application-counter uint u0)
(define-data-var total-funded uint u0)
(define-data-var total-students-funded uint u0)
(define-data-var available-budget uint u0)

;; Data maps
(define-map fund-reviewers principal {
  name: (string-utf8 50),
  verified: bool,
  review-count: uint,
  created-at: uint,
  active: bool
})

(define-map scholarship-funds uint {
  name: (string-utf8 100),
  focus: (string-utf8 100),
  total-allocation: uint,
  distributed-amount: uint,
  max-per-student: uint,
  status: uint,
  created-at: uint
})

(define-map student-applications uint {
  student-name: (string-utf8 50),
  education-level: uint,
  gpa-equivalent: uint,
  requested-amount: uint,
  status: uint,
  approved-amount: uint,
  review-count: uint,
  created-at: uint,
  updated-at: uint
})

(define-map application-reviews {application-id: uint, reviewer-id: uint} {
  reviewer: principal,
  approved: bool,
  review-notes: (string-utf8 100),
  timestamp: uint
})

(define-data-var review-counter uint u0)

;; Read-only functions
(define-read-only (get-reviewer (reviewer principal))
  (map-get? fund-reviewers reviewer))

(define-read-only (get-scholarship-fund (fund-id uint))
  (map-get? scholarship-funds fund-id))

(define-read-only (get-application (app-id uint))
  (map-get? student-applications app-id))

(define-read-only (get-available-budget)
  (var-get available-budget))

(define-read-only (get-total-students-funded)
  (var-get total-students-funded))

;; Helper functions
(define-private (is-administrator)
  (is-eq tx-sender (var-get fund-administrator)))

(define-private (is-verified-reviewer)
  (match (get-reviewer tx-sender)
    reviewer (and (get verified reviewer) (get active reviewer))
    false))

;; Added principal validation helper to prevent unchecked data warnings
(define-private (is-valid-principal (principal-addr principal))
  (not (is-eq principal-addr ZERO_ADDRESS)))

(define-private (validate-string-100 (input (string-utf8 100)))
  (and (> (len input) u0) (<= (len input) u100)))

(define-private (validate-string-50 (input (string-utf8 50)))
  (and (> (len input) u0) (<= (len input) u50)))

(define-private (validate-scholarship-amount (amount uint))
  (and (> amount u0) (<= amount MAX_SCHOLARSHIP_AMOUNT)))

;; Public functions
(define-public (register-reviewer (name (string-utf8 50)))
  (begin
    (asserts! (validate-string-50 name) ERR_INVALID_INPUT)
    (asserts! (is-none (get-reviewer tx-sender)) ERR_DUPLICATE_ENTRY)
    (map-set fund-reviewers tx-sender {
      name: name,
      verified: false,
      review-count: u0,
      created-at: stacks-block-height,
      active: false
    })
    (ok true)))

(define-public (create-scholarship-fund (name (string-utf8 100)) (focus (string-utf8 100)) (allocation uint) (max-per-student uint))
  (begin
    (asserts! (is-administrator) ERR_UNAUTHORIZED)
    (asserts! (validate-string-100 name) ERR_INVALID_INPUT)
    (asserts! (validate-string-100 focus) ERR_INVALID_INPUT)
    (asserts! (validate-scholarship-amount allocation) ERR_INVALID_INPUT)
    (asserts! (validate-scholarship-amount max-per-student) ERR_INVALID_INPUT)
    (asserts! (>= allocation max-per-student) ERR_INVALID_INPUT)
    
    (let ((fund-id (+ (var-get application-counter) u1)))
      (map-set scholarship-funds fund-id {
        name: name,
        focus: focus,
        total-allocation: allocation,
        distributed-amount: u0,
        max-per-student: max-per-student,
        status: (get active FUND_STATUS),
        created-at: stacks-block-height
      })
      (var-set available-budget (+ (var-get available-budget) allocation))
      (ok fund-id))))

(define-public (submit-application (student-name (string-utf8 50)) (education-level uint) (gpa-equivalent uint) (requested-amount uint))
  (begin
    (asserts! (validate-string-50 student-name) ERR_INVALID_INPUT)
    (asserts! (and (>= education-level (get secondary EDUCATION_LEVEL)) (<= education-level (get phd EDUCATION_LEVEL))) ERR_INVALID_INPUT)
    (asserts! (and (>= gpa-equivalent u0) (<= gpa-equivalent u100)) ERR_INVALID_INPUT)
    (asserts! (validate-scholarship-amount requested-amount) ERR_INVALID_INPUT)
    (asserts! (>= gpa-equivalent u70) ERR_NOT_ELIGIBLE) ;; Minimum 70% equivalent GPA
    
    (let ((app-id (+ (var-get application-counter) u1)))
      (var-set application-counter app-id)
      (map-set student-applications app-id {
        student-name: student-name,
        education-level: education-level,
        gpa-equivalent: gpa-equivalent,
        requested-amount: requested-amount,
        status: (get submitted APPLICATION_STATUS),
        approved-amount: u0,
        review-count: u0,
        created-at: stacks-block-height,
        updated-at: stacks-block-height
      })
      (ok app-id))))

(define-public (submit-review (app-id uint) (approved bool) (notes (string-utf8 100)))
  (let ((application (unwrap! (get-application app-id) ERR_NOT_FOUND)))
    (asserts! (is-verified-reviewer) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status application) (get submitted APPLICATION_STATUS)) ERR_INVALID_STATE)
    (asserts! (<= (len notes) u100) ERR_INVALID_INPUT)
    
    (let ((review-id (+ (var-get review-counter) u1)))
      (var-set review-counter review-id)
      (map-set application-reviews {application-id: app-id, reviewer-id: review-id} {
        reviewer: tx-sender,
        approved: approved,
        review-notes: notes,
        timestamp: stacks-block-height
      })
      
      ;; Update application
      (map-set student-applications app-id (merge application {
        review-count: (+ (get review-count application) u1),
        status: (if approved (get approved APPLICATION_STATUS) (get rejected APPLICATION_STATUS)),
        updated-at: stacks-block-height
      }))
      
      ;; Increment reviewer count
      (match (get-reviewer tx-sender)
        reviewer (map-set fund-reviewers tx-sender (merge reviewer {
          review-count: (+ (get review-count reviewer) u1)
        }))
        false)
      
      (ok true))))

(define-public (disburse-scholarship (app-id uint))
  (let ((application (unwrap! (get-application app-id) ERR_NOT_FOUND)))
    (asserts! (is-eq (get status application) (get approved APPLICATION_STATUS)) ERR_INVALID_STATE)
    (asserts! (>= (var-get available-budget) (get requested-amount application)) ERR_INSUFFICIENT_FUNDS)
    
    ;; Record disbursement
    (let ((disbursement-amount (get requested-amount application)))
      (map-set student-applications app-id (merge application {
        approved-amount: disbursement-amount,
        status: (get funded APPLICATION_STATUS),
        updated-at: stacks-block-height
      }))
      
      ;; Update budget tracking
      (var-set available-budget (- (var-get available-budget) disbursement-amount))
      (var-set total-funded (+ (var-get total-funded) disbursement-amount))
      (var-set total-students-funded (+ (var-get total-students-funded) u1))
      (ok true))))

;; Admin functions
(define-public (activate-reviewer (reviewer principal))
  (begin
    (asserts! (is-administrator) ERR_UNAUTHORIZED)
    ;; Added validation for reviewer principal before use
    (asserts! (is-valid-principal reviewer) ERR_INVALID_INPUT)
    (let ((reviewer-data (unwrap! (get-reviewer reviewer) ERR_NOT_FOUND)))
      (map-set fund-reviewers reviewer (merge reviewer-data {verified: true, active: true}))
      (ok true))))

(define-public (deactivate-reviewer (reviewer principal))
  (begin
    (asserts! (is-administrator) ERR_UNAUTHORIZED)
    ;; Added validation for reviewer principal before use
    (asserts! (is-valid-principal reviewer) ERR_INVALID_INPUT)
    (let ((reviewer-data (unwrap! (get-reviewer reviewer) ERR_NOT_FOUND)))
      (map-set fund-reviewers reviewer (merge reviewer-data {active: false}))
      (ok true))))

(define-public (transfer-administrator (new-admin principal))
  (begin
    (asserts! (is-administrator) ERR_UNAUTHORIZED)
    (asserts! (not (is-eq new-admin ZERO_ADDRESS)) ERR_INVALID_INPUT)
    (var-set fund-administrator new-admin)
    (ok true)))
