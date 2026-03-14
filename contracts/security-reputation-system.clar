;; Event Security Reputation System
;; A peer-to-peer platform for hiring vetted security staff with reputation-based trust

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-reputation (err u105))
(define-constant err-job-not-available (err u106))
(define-constant err-already-assigned (err u107))
(define-constant err-not-assigned (err u108))
(define-constant err-insufficient-funds (err u109))
(define-constant err-invalid-status (err u110))
(define-constant err-already-completed (err u111))
(define-constant err-not-organizer (err u112))
(define-constant err-withdrawal-failed (err u113))
(define-constant err-invalid-rating (err u114))
(define-constant err-past-deadline (err u115))

;; Initial reputation tokens for new security staff
(define-constant initial-reputation u50)

;; Minimum reputation required for job applications
(define-constant minimum-reputation-threshold u20)

;; Maximum reputation cap
(define-constant max-reputation u1000)

;; Data Variables
(define-data-var next-staff-id uint u1)
(define-data-var next-job-id uint u1)
(define-data-var total-reputation-issued uint u0)
(define-data-var platform-fee-percentage uint u2)
(define-data-var total-jobs-completed uint u0)

;; Data Maps

;; Security staff profile with reputation tracking
(define-map security-staff
    principal
    {
        staff-id: uint,
        name: (string-ascii 50),
        experience-years: uint,
        reputation-tokens: uint,
        total-jobs-completed: uint,
        total-earnings: uint,
        is-active: bool,
        is-verified: bool,
        registration-block: uint,
        average-rating: uint
    }
)

;; Job postings by event organizers
(define-map jobs
    uint
    {
        job-id: uint,
        organizer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        payment-amount: uint,
        minimum-reputation-required: uint,
        duration-hours: uint,
        event-date-block: uint,
        assigned-staff: (optional principal),
        status: (string-ascii 20),
        created-block: uint,
        completed-block: (optional uint),
        is-funded: bool
    }
)

;; Job applications from security staff
(define-map job-applications
    { job-id: uint, applicant: principal }
    {
        application-block: uint,
        applicant-reputation: uint,
        application-message: (string-ascii 200),
        status: (string-ascii 20)
    }
)

;; Payment escrow for jobs
(define-map job-escrow
    uint
    {
        total-amount: uint,
        platform-fee: uint,
        staff-payment: uint,
        is-released: bool
    }
)

;; Staff earnings pending withdrawal
(define-map staff-balances
    principal
    uint
)

;; Job completion verifications and ratings
(define-map job-verifications
    uint
    {
        verified-by: principal,
        verification-block: uint,
        rating: uint,
        feedback: (string-ascii 300),
        reputation-awarded: uint
    }
)

;; Staff work history
(define-map staff-job-history
    { staff: principal, job-id: uint }
    {
        payment-received: uint,
        rating-received: uint,
        completion-block: uint
    }
)

;; Read-only functions

(define-read-only (get-staff-profile (staff principal))
    (map-get? security-staff staff)
)

(define-read-only (get-job-details (job-id uint))
    (map-get? jobs job-id)
)

(define-read-only (get-job-escrow (job-id uint))
    (map-get? job-escrow job-id)
)

(define-read-only (get-staff-balance (staff principal))
    (default-to u0 (map-get? staff-balances staff))
)

(define-read-only (get-job-verification (job-id uint))
    (map-get? job-verifications job-id)
)

(define-read-only (get-application-status (job-id uint) (applicant principal))
    (map-get? job-applications { job-id: job-id, applicant: applicant })
)

(define-read-only (get-staff-job-record (staff principal) (job-id uint))
    (map-get? staff-job-history { staff: staff, job-id: job-id })
)

(define-read-only (get-platform-stats)
    {
        total-reputation-issued: (var-get total-reputation-issued),
        total-jobs-completed: (var-get total-jobs-completed),
        platform-fee-percentage: (var-get platform-fee-percentage),
        next-staff-id: (var-get next-staff-id),
        next-job-id: (var-get next-job-id)
    }
)

(define-read-only (calculate-platform-fee (amount uint))
    (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-read-only (is-staff-registered (staff principal))
    (is-some (map-get? security-staff staff))
)

(define-read-only (is-staff-eligible-for-job (staff principal) (job-id uint))
    (let
        (
            (staff-data (unwrap! (map-get? security-staff staff) false))
            (job-data (unwrap! (map-get? jobs job-id) false))
        )
        (and
            (get is-active staff-data)
            (>= (get reputation-tokens staff-data) (get minimum-reputation-required job-data))
            (is-eq (get status job-data) "open")
        )
    )
)

;; Public functions

;; Register as security staff
(define-public (register-security-staff (name (string-ascii 50)) (experience-years uint))
    (let
        (
            (staff-id (var-get next-staff-id))
        )
        (asserts! (is-none (map-get? security-staff tx-sender)) err-already-exists)
        (map-set security-staff
            tx-sender
            {
                staff-id: staff-id,
                name: name,
                experience-years: experience-years,
                reputation-tokens: initial-reputation,
                total-jobs-completed: u0,
                total-earnings: u0,
                is-active: true,
                is-verified: false,
                registration-block: stacks-block-height,
                average-rating: u0
            }
        )
        (var-set next-staff-id (+ staff-id u1))
        (var-set total-reputation-issued (+ (var-get total-reputation-issued) initial-reputation))
        (ok staff-id)
    )
)

;; Post a new security job
(define-public (post-job 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (payment-amount uint)
    (minimum-reputation-required uint)
    (duration-hours uint)
    (event-date-block uint)
)
    (let
        (
            (job-id (var-get next-job-id))
        )
        (asserts! (> payment-amount u0) err-invalid-amount)
        (asserts! (>= minimum-reputation-required minimum-reputation-threshold) err-insufficient-reputation)
        (map-set jobs
            job-id
            {
                job-id: job-id,
                organizer: tx-sender,
                title: title,
                description: description,
                payment-amount: payment-amount,
                minimum-reputation-required: minimum-reputation-required,
                duration-hours: duration-hours,
                event-date-block: event-date-block,
                assigned-staff: none,
                status: "pending",
                created-block: stacks-block-height,
                completed-block: none,
                is-funded: false
            }
        )
        (var-set next-job-id (+ job-id u1))
        (ok job-id)
    )
)

;; Fund job escrow
(define-public (fund-job-escrow (job-id uint))
    (let
        (
            (job-data (unwrap! (map-get? jobs job-id) err-not-found))
            (payment-amount (get payment-amount job-data))
            (platform-fee (calculate-platform-fee payment-amount))
            (staff-payment (- payment-amount platform-fee))
        )
        (asserts! (is-eq tx-sender (get organizer job-data)) err-unauthorized)
        (asserts! (is-eq (get is-funded job-data) false) err-already-exists)
        (asserts! (is-eq (get status job-data) "pending") err-invalid-status)
        
        (try! (stx-transfer? payment-amount tx-sender (as-contract tx-sender)))
        
        (map-set job-escrow
            job-id
            {
                total-amount: payment-amount,
                platform-fee: platform-fee,
                staff-payment: staff-payment,
                is-released: false
            }
        )
        (map-set jobs
            job-id
            (merge job-data { is-funded: true, status: "open" })
        )
        (ok true)
    )
)

;; Apply for a job
(define-public (apply-for-job 
    (job-id uint)
    (application-message (string-ascii 200))
)
    (let
        (
            (staff-data (unwrap! (map-get? security-staff tx-sender) err-not-found))
            (job-data (unwrap! (map-get? jobs job-id) err-not-found))
        )
        (asserts! (get is-active staff-data) err-unauthorized)
        (asserts! (is-eq (get status job-data) "open") err-job-not-available)
        (asserts! (>= (get reputation-tokens staff-data) (get minimum-reputation-required job-data)) err-insufficient-reputation)
        (asserts! (is-none (map-get? job-applications { job-id: job-id, applicant: tx-sender })) err-already-exists)
        
        (map-set job-applications
            { job-id: job-id, applicant: tx-sender }
            {
                application-block: stacks-block-height,
                applicant-reputation: (get reputation-tokens staff-data),
                application-message: application-message,
                status: "pending"
            }
        )
        (ok true)
    )
)

;; Hire security staff for job
(define-public (assign-staff-to-job (job-id uint) (staff principal))
    (let
        (
            (job-data (unwrap! (map-get? jobs job-id) err-not-found))
            (staff-data (unwrap! (map-get? security-staff staff) err-not-found))
            (application (unwrap! (map-get? job-applications { job-id: job-id, applicant: staff }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get organizer job-data)) err-not-organizer)
        (asserts! (is-eq (get status job-data) "open") err-job-not-available)
        (asserts! (get is-funded job-data) err-insufficient-funds)
        (asserts! (is-none (get assigned-staff job-data)) err-already-assigned)
        (asserts! (get is-active staff-data) err-unauthorized)
        
        (map-set jobs
            job-id
            (merge job-data { assigned-staff: (some staff), status: "assigned" })
        )
        (map-set job-applications
            { job-id: job-id, applicant: staff }
            (merge application { status: "accepted" })
        )
        (ok true)
    )
)

;; Complete and verify job with rating
(define-public (verify-job-completion 
    (job-id uint)
    (rating uint)
    (feedback (string-ascii 300))
)
    (let
        (
            (job-data (unwrap! (map-get? jobs job-id) err-not-found))
            (assigned-staff (unwrap! (get assigned-staff job-data) err-not-assigned))
            (staff-data (unwrap! (map-get? security-staff assigned-staff) err-not-found))
            (escrow-data (unwrap! (map-get? job-escrow job-id) err-not-found))
            (reputation-award (calculate-reputation-award rating))
            (new-reputation (min (+ (get reputation-tokens staff-data) reputation-award) max-reputation))
            (current-balance (default-to u0 (map-get? staff-balances assigned-staff)))
            (new-balance (+ current-balance (get staff-payment escrow-data)))
            (total-jobs (+ (get total-jobs-completed staff-data) u1))
            (current-avg-rating (get average-rating staff-data))
            (new-avg-rating (if (is-eq total-jobs u1)
                rating
                (/ (+ (* current-avg-rating (get total-jobs-completed staff-data)) rating) total-jobs)
            ))
        )
        (asserts! (is-eq tx-sender (get organizer job-data)) err-not-organizer)
        (asserts! (is-eq (get status job-data) "assigned") err-invalid-status)
        (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
        (asserts! (is-eq (get is-released escrow-data) false) err-already-completed)
        
        (map-set jobs
            job-id
            (merge job-data { status: "completed", completed-block: (some stacks-block-height) })
        )
        (map-set job-escrow
            job-id
            (merge escrow-data { is-released: true })
        )
        (map-set job-verifications
            job-id
            {
                verified-by: tx-sender,
                verification-block: stacks-block-height,
                rating: rating,
                feedback: feedback,
                reputation-awarded: reputation-award
            }
        )
        (map-set security-staff
            assigned-staff
            (merge staff-data {
                reputation-tokens: new-reputation,
                total-jobs-completed: total-jobs,
                total-earnings: (+ (get total-earnings staff-data) (get staff-payment escrow-data)),
                average-rating: new-avg-rating
            })
        )
        (map-set staff-balances assigned-staff new-balance)
        (map-set staff-job-history
            { staff: assigned-staff, job-id: job-id }
            {
                payment-received: (get staff-payment escrow-data),
                rating-received: rating,
                completion-block: stacks-block-height
            }
        )
        (var-set total-jobs-completed (+ (var-get total-jobs-completed) u1))
        (var-set total-reputation-issued (+ (var-get total-reputation-issued) reputation-award))
        (ok true)
    )
)

;; Helper function to calculate reputation award based on rating
(define-private (calculate-reputation-award (rating uint))
    (if (is-eq rating u5)
        u20
        (if (is-eq rating u4)
            u15
            (if (is-eq rating u3)
                u10
                (if (is-eq rating u2)
                    u5
                    u0
                )
            )
        )
    )
)

;; Helper function for minimum of two uints
(define-private (min (a uint) (b uint))
    (if (<= a b) a b)
)

;; Withdraw earned payments
(define-public (withdraw-earnings)
    (let
        (
            (balance (default-to u0 (map-get? staff-balances tx-sender)))
            (staff-data (unwrap! (map-get? security-staff tx-sender) err-not-found))
        )
        (asserts! (> balance u0) err-invalid-amount)
        (asserts! (get is-active staff-data) err-unauthorized)
        
        (try! (as-contract (stx-transfer? balance tx-sender tx-sender)))
        (map-set staff-balances tx-sender u0)
        (ok balance)
    )
)

;; Cancel job before assignment
(define-public (cancel-job (job-id uint))
    (let
        (
            (job-data (unwrap! (map-get? jobs job-id) err-not-found))
            (escrow-data (map-get? job-escrow job-id))
        )
        (asserts! (is-eq tx-sender (get organizer job-data)) err-not-organizer)
        (asserts! (or (is-eq (get status job-data) "pending") (is-eq (get status job-data) "open")) err-invalid-status)
        (asserts! (is-none (get assigned-staff job-data)) err-already-assigned)
        
        (if (get is-funded job-data)
            (begin
                (let
                    (
                        (escrow (unwrap! escrow-data err-not-found))
                    )
                    (try! (as-contract (stx-transfer? (get total-amount escrow) tx-sender (get organizer job-data))))
                    (map-delete job-escrow job-id)
                )
            )
            true
        )
        (map-set jobs
            job-id
            (merge job-data { status: "cancelled" })
        )
        (ok true)
    )
)

;; Update staff active status
(define-public (toggle-staff-status)
    (let
        (
            (staff-data (unwrap! (map-get? security-staff tx-sender) err-not-found))
        )
        (map-set security-staff
            tx-sender
            (merge staff-data { is-active: (not (get is-active staff-data)) })
        )
        (ok (not (get is-active staff-data)))
    )
)

;; Verify security staff (owner only)
(define-public (verify-staff (staff principal))
    (let
        (
            (staff-data (unwrap! (map-get? security-staff staff) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set security-staff
            staff
            (merge staff-data { is-verified: true })
        )
        (ok true)
    )
)

;; Penalize staff for violations (owner only)
(define-public (penalize-staff (staff principal) (penalty-amount uint))
    (let
        (
            (staff-data (unwrap! (map-get? security-staff staff) err-not-found))
            (current-reputation (get reputation-tokens staff-data))
            (new-reputation (if (>= current-reputation penalty-amount)
                (- current-reputation penalty-amount)
                u0
            ))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set security-staff
            staff
            (merge staff-data { reputation-tokens: new-reputation })
        )
        (ok new-reputation)
    )
)

;; Update platform fee (owner only)
(define-public (update-platform-fee (new-fee-percentage uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee-percentage u10) err-invalid-amount)
        (var-set platform-fee-percentage new-fee-percentage)
        (ok new-fee-percentage)
    )
)

;; title: security-reputation-system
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

