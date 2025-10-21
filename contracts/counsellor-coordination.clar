;; Counsellor Coordination Contract
;; Manages peer counsellor training, certification, matching, and crisis intervention

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-INVALID-STATUS (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INSUFFICIENT-TRAINING (err u104))
(define-constant ERR-CRISIS-LEVEL-INVALID (err u105))
(define-constant ERR-SESSION-CONFLICT (err u106))

;; Training status constants
(define-constant TRAINING-PENDING u0)
(define-constant TRAINING-IN-PROGRESS u1)
(define-constant TRAINING-COMPLETED u2)
(define-constant TRAINING-EXPIRED u3)

;; Certification levels
(define-constant CERT-BASIC u1)
(define-constant CERT-INTERMEDIATE u2)
(define-constant CERT-ADVANCED u3)
(define-constant CERT-SUPERVISOR u4)

;; Crisis levels
(define-constant CRISIS-LOW u1)
(define-constant CRISIS-MEDIUM u2)
(define-constant CRISIS-HIGH u3)
(define-constant CRISIS-EMERGENCY u4)

;; Data Variables
(define-data-var next-counsellor-id uint u1)
(define-data-var next-session-id uint u1)
(define-data-var next-training-id uint u1)
(define-data-var crisis-response-enabled bool true)

;; Data Maps
(define-map counsellors principal {
    id: uint,
    name: (string-ascii 100),
    training-status: uint,
    certification-level: uint,
    specializations: (list 5 (string-ascii 50)),
    hours-completed: uint,
    rating: uint,
    available: bool,
    last-active: uint,
    supervisor: (optional principal),
    created-at: uint
})

(define-map training-programs uint {
    name: (string-ascii 100),
    description: (string-ascii 500),
    duration-hours: uint,
    required-cert-level: uint,
    instructor: principal,
    max-participants: uint,
    current-participants: uint,
    start-date: uint,
    end-date: uint,
    active: bool
})

(define-map counselling-sessions uint {
    counsellor: principal,
    participant: principal,
    session-type: (string-ascii 50),
    duration: uint,
    crisis-level: uint,
    notes: (string-ascii 1000),
    status: (string-ascii 20),
    scheduled-time: uint,
    completed-time: (optional uint),
    follow-up-required: bool
})

(define-map crisis-interventions uint {
    participant: principal,
    crisis-level: uint,
    assigned-counsellor: (optional principal),
    emergency-contact: (optional principal),
    intervention-notes: (string-ascii 1000),
    resolved: bool,
    created-at: uint,
    resolved-at: (optional uint)
})

(define-map professional-referrals uint {
    participant: principal,
    referring-counsellor: principal,
    professional-contact: (string-ascii 200),
    referral-reason: (string-ascii 500),
    urgency-level: uint,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: (optional uint)
})

(define-map training-enrollments { counsellor: principal, training-id: uint } {
    enrollment-date: uint,
    completion-date: (optional uint),
    progress: uint,
    passed: bool
})

;; Public Functions - Counsellor Management
(define-public (register-counsellor (name (string-ascii 100)) (specializations (list 5 (string-ascii 50))))
    (let ((counsellor-id (var-get next-counsellor-id)))
        (asserts! (is-none (map-get? counsellors tx-sender)) ERR-ALREADY-EXISTS)
        (map-set counsellors tx-sender {
            id: counsellor-id,
            name: name,
            training-status: TRAINING-PENDING,
            certification-level: u0,
            specializations: specializations,
            hours-completed: u0,
            rating: u0,
            available: false,
            last-active: stacks-block-height,
            supervisor: none,
            created-at: stacks-block-height
        })
        (var-set next-counsellor-id (+ counsellor-id u1))
        (ok counsellor-id)
    )
)

(define-public (update-availability (available bool))
    (match (map-get? counsellors tx-sender)
        counsellor (begin
            (map-set counsellors tx-sender (merge counsellor { available: available, last-active: stacks-block-height }))
            (ok true)
        )
        ERR-NOT-FOUND
    )
)

(define-public (assign-supervisor (counsellor principal) (supervisor principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (match (map-get? counsellors counsellor)
            counsellor-data (begin
                (map-set counsellors counsellor (merge counsellor-data { supervisor: (some supervisor) }))
                (ok true)
            )
            ERR-NOT-FOUND
        )
    )
)

;; Public Functions - Training Management
(define-public (create-training-program 
    (name (string-ascii 100)) 
    (description (string-ascii 500))
    (duration-hours uint)
    (required-cert-level uint)
    (max-participants uint)
    (start-date uint)
    (end-date uint))
    (let ((training-id (var-get next-training-id)))
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (map-set training-programs training-id {
            name: name,
            description: description,
            duration-hours: duration-hours,
            required-cert-level: required-cert-level,
            instructor: tx-sender,
            max-participants: max-participants,
            current-participants: u0,
            start-date: start-date,
            end-date: end-date,
            active: true
        })
        (var-set next-training-id (+ training-id u1))
        (ok training-id)
    )
)

(define-public (enroll-in-training (training-id uint))
    (match (map-get? counsellors tx-sender)
        counsellor (match (map-get? training-programs training-id)
            training (begin
                (asserts! (>= (get certification-level counsellor) (get required-cert-level training)) ERR-INSUFFICIENT-TRAINING)
                (asserts! (< (get current-participants training) (get max-participants training)) ERR-SESSION-CONFLICT)
                (asserts! (get active training) ERR-INVALID-STATUS)
                (map-set training-enrollments { counsellor: tx-sender, training-id: training-id } {
                    enrollment-date: stacks-block-height,
                    completion-date: none,
                    progress: u0,
                    passed: false
                })
                (map-set training-programs training-id (merge training { current-participants: (+ (get current-participants training) u1) }))
                (ok true)
            )
            ERR-NOT-FOUND
        )
        ERR-NOT-FOUND
    )
)

(define-public (complete-training (counsellor principal) (training-id uint) (passed bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (match (map-get? training-enrollments { counsellor: counsellor, training-id: training-id })
            enrollment (begin
                (map-set training-enrollments { counsellor: counsellor, training-id: training-id } 
                    (merge enrollment { completion-date: (some stacks-block-height), passed: passed }))
                (if passed
                    (match (map-get? counsellors counsellor)
                        counsellor-data (begin
                            (map-set counsellors counsellor 
                                (merge counsellor-data { 
                                    training-status: TRAINING-COMPLETED,
                                    certification-level: (+ (get certification-level counsellor-data) u1),
                                    hours-completed: (+ (get hours-completed counsellor-data) 
                                        (default-to u0 (get duration-hours (map-get? training-programs training-id))))
                                }))
                            (ok true)
                        )
                        ERR-NOT-FOUND
                    )
                    (ok true)
                )
            )
            ERR-NOT-FOUND
        )
    )
)

;; Public Functions - Session Management
(define-public (schedule-session 
    (participant principal)
    (session-type (string-ascii 50))
    (duration uint)
    (scheduled-time uint))
    (let ((session-id (var-get next-session-id)))
        (match (map-get? counsellors tx-sender)
            counsellor (begin
                (asserts! (get available counsellor) ERR-INVALID-STATUS)
                (asserts! (>= (get certification-level counsellor) CERT-BASIC) ERR-INSUFFICIENT-TRAINING)
                (map-set counselling-sessions session-id {
                    counsellor: tx-sender,
                    participant: participant,
                    session-type: session-type,
                    duration: duration,
                    crisis-level: CRISIS-LOW,
                    notes: "",
                    status: "scheduled",
                    scheduled-time: scheduled-time,
                    completed-time: none,
                    follow-up-required: false
                })
                (var-set next-session-id (+ session-id u1))
                (ok session-id)
            )
            ERR-NOT-FOUND
        )
    )
)

(define-public (complete-session 
    (session-id uint)
    (notes (string-ascii 1000))
    (follow-up-required bool))
    (match (map-get? counselling-sessions session-id)
        session (begin
            (asserts! (is-eq tx-sender (get counsellor session)) ERR-UNAUTHORIZED)
            (map-set counselling-sessions session-id 
                (merge session { 
                    notes: notes,
                    status: "completed",
                    completed-time: (some stacks-block-height),
                    follow-up-required: follow-up-required
                }))
            (ok true)
        )
        ERR-NOT-FOUND
    )
)

;; Public Functions - Crisis Management
(define-public (trigger-crisis-intervention 
    (participant principal)
    (crisis-level uint)
    (initial-notes (string-ascii 1000)))
    (let ((intervention-id (var-get next-session-id)))
        (asserts! (and (>= crisis-level CRISIS-LOW) (<= crisis-level CRISIS-EMERGENCY)) ERR-CRISIS-LEVEL-INVALID)
        (asserts! (var-get crisis-response-enabled) ERR-INVALID-STATUS)
        (map-set crisis-interventions intervention-id {
            participant: participant,
            crisis-level: crisis-level,
            assigned-counsellor: none,
            emergency-contact: none,
            intervention-notes: initial-notes,
            resolved: false,
            created-at: stacks-block-height,
            resolved-at: none
        })
        (var-set next-session-id (+ intervention-id u1))
        (ok intervention-id)
    )
)

(define-public (assign-crisis-counsellor (intervention-id uint) (counsellor principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (match (map-get? crisis-interventions intervention-id)
            intervention (match (map-get? counsellors counsellor)
                counsellor-data (begin
                    (asserts! (>= (get certification-level counsellor-data) CERT-INTERMEDIATE) ERR-INSUFFICIENT-TRAINING)
                    (asserts! (get available counsellor-data) ERR-INVALID-STATUS)
                    (map-set crisis-interventions intervention-id 
                        (merge intervention { assigned-counsellor: (some counsellor) }))
                    (ok true)
                )
                ERR-NOT-FOUND
            )
            ERR-NOT-FOUND
        )
    )
)

(define-public (resolve-crisis (intervention-id uint) (resolution-notes (string-ascii 1000)))
    (match (map-get? crisis-interventions intervention-id)
        intervention (begin
            (asserts! (or (is-eq tx-sender CONTRACT-OWNER) 
                         (is-eq (some tx-sender) (get assigned-counsellor intervention))) ERR-UNAUTHORIZED)
            (map-set crisis-interventions intervention-id 
                (merge intervention { 
                    resolved: true,
                    resolved-at: (some stacks-block-height),
                    intervention-notes: resolution-notes
                }))
            (ok true)
        )
        ERR-NOT-FOUND
    )
)

;; Read-only Functions
(define-read-only (get-counsellor (counsellor principal))
    (map-get? counsellors counsellor)
)

(define-read-only (get-training-program (training-id uint))
    (map-get? training-programs training-id)
)

(define-read-only (get-session (session-id uint))
    (map-get? counselling-sessions session-id)
)

(define-read-only (get-crisis-intervention (intervention-id uint))
    (map-get? crisis-interventions intervention-id)
)

(define-read-only (get-training-enrollment (counsellor principal) (training-id uint))
    (map-get? training-enrollments { counsellor: counsellor, training-id: training-id })
)

(define-read-only (get-contract-info)
    {
        total-counsellors: (- (var-get next-counsellor-id) u1),
        total-sessions: (- (var-get next-session-id) u1),
        total-trainings: (- (var-get next-training-id) u1),
        crisis-response-enabled: (var-get crisis-response-enabled)
    }
)

;; title: counsellor-coordination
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

