;; Support Programs Contract
;; Manages group therapy sessions, support groups, educational programs, and anonymous support

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-NOT-FOUND (err u201))
(define-constant ERR-INVALID-STATUS (err u202))
(define-constant ERR-ALREADY-EXISTS (err u203))
(define-constant ERR-SESSION-FULL (err u204))
(define-constant ERR-INVALID-PRIVACY-LEVEL (err u205))
(define-constant ERR-RESOURCE-UNAVAILABLE (err u206))

;; Program type constants
(define-constant PROGRAM-GROUP-THERAPY u1)
(define-constant PROGRAM-SUPPORT-GROUP u2)
(define-constant PROGRAM-EDUCATION u3)
(define-constant PROGRAM-WELLNESS u4)

;; Privacy level constants
(define-constant PRIVACY-PUBLIC u1)
(define-constant PRIVACY-PRIVATE u2)
(define-constant PRIVACY-ANONYMOUS u3)

;; Session status constants
(define-constant STATUS-SCHEDULED u1)
(define-constant STATUS-IN-PROGRESS u2)
(define-constant STATUS-COMPLETED u3)
(define-constant STATUS-CANCELLED u4)

;; Data Variables
(define-data-var next-program-id uint u1)
(define-data-var next-session-id uint u1)
(define-data-var next-resource-id uint u1)
(define-data-var anonymous-support-enabled bool true)
(define-data-var max-anonymous-sessions uint u50)

;; Data Maps
(define-map support-programs uint {
    name: (string-ascii 100),
    description: (string-ascii 500),
    program-type: uint,
    facilitator: principal,
    max-participants: uint,
    current-participants: uint,
    privacy-level: uint,
    recurring: bool,
    schedule: (string-ascii 100),
    duration-weeks: uint,
    active: bool,
    created-at: uint,
    tags: (list 5 (string-ascii 30))
})

(define-map group-sessions uint {
    program-id: uint,
    session-number: uint,
    facilitator: principal,
    participants: (list 20 principal),
    anonymous-participants: uint,
    topic: (string-ascii 200),
    scheduled-time: uint,
    duration: uint,
    status: uint,
    session-notes: (string-ascii 1000),
    resources-shared: (list 10 uint),
    attendance-count: uint,
    feedback-score: uint
})

(define-map educational-programs uint {
    title: (string-ascii 100),
    content: (string-ascii 2000),
    instructor: principal,
    category: (string-ascii 50),
    difficulty-level: uint,
    estimated-duration: uint,
    prerequisites: (list 3 (string-ascii 100)),
    learning-outcomes: (list 5 (string-ascii 200)),
    resources: (list 10 uint),
    active: bool,
    enrollment-count: uint,
    completion-rate: uint
})

(define-map wellness-resources uint {
    title: (string-ascii 100),
    description: (string-ascii 500),
    resource-type: (string-ascii 50),
    content-url: (string-ascii 200),
    category: (string-ascii 50),
    privacy-level: uint,
    creator: principal,
    usage-count: uint,
    rating: uint,
    tags: (list 5 (string-ascii 30)),
    created-at: uint,
    last-updated: uint
})

(define-map anonymous-support-sessions uint {
    session-hash: (buff 32),
    participant-count: uint,
    support-type: (string-ascii 50),
    duration: uint,
    crisis-level: uint,
    matched-peers: uint,
    session-rating: uint,
    follow-up-needed: bool,
    created-at: uint,
    completed-at: (optional uint)
})

(define-map program-participants { program-id: uint, participant: principal } {
    joined-at: uint,
    attendance-rate: uint,
    completion-status: uint,
    feedback-provided: bool,
    anonymous: bool
})

(define-map community-events uint {
    name: (string-ascii 100),
    description: (string-ascii 500),
    event-type: (string-ascii 50),
    organizer: principal,
    scheduled-time: uint,
    duration: uint,
    max-attendees: uint,
    current-attendees: uint,
    location: (string-ascii 200),
    virtual: bool,
    registration-required: bool,
    resources-provided: (list 5 uint)
})

;; Public Functions - Program Management
(define-public (create-support-program 
    (name (string-ascii 100))
    (description (string-ascii 500))
    (program-type uint)
    (max-participants uint)
    (privacy-level uint)
    (recurring bool)
    (schedule (string-ascii 100))
    (duration-weeks uint)
    (tags (list 5 (string-ascii 30))))
    (let ((program-id (var-get next-program-id)))
        (asserts! (and (>= program-type PROGRAM-GROUP-THERAPY) (<= program-type PROGRAM-WELLNESS)) ERR-INVALID-STATUS)
        (asserts! (and (>= privacy-level PRIVACY-PUBLIC) (<= privacy-level PRIVACY-ANONYMOUS)) ERR-INVALID-PRIVACY-LEVEL)
        (map-set support-programs program-id {
            name: name,
            description: description,
            program-type: program-type,
            facilitator: tx-sender,
            max-participants: max-participants,
            current-participants: u0,
            privacy-level: privacy-level,
            recurring: recurring,
            schedule: schedule,
            duration-weeks: duration-weeks,
            active: true,
            created-at: stacks-block-height,
            tags: tags
        })
        (var-set next-program-id (+ program-id u1))
        (ok program-id)
    )
)

(define-public (join-support-program (program-id uint) (anonymous bool))
    (match (map-get? support-programs program-id)
        program (begin
            (asserts! (< (get current-participants program) (get max-participants program)) ERR-SESSION-FULL)
            (asserts! (get active program) ERR-INVALID-STATUS)
            (asserts! (is-none (map-get? program-participants { program-id: program-id, participant: tx-sender })) ERR-ALREADY-EXISTS)
            (map-set program-participants { program-id: program-id, participant: tx-sender } {
                joined-at: stacks-block-height,
                attendance-rate: u0,
                completion-status: u0,
                feedback-provided: false,
                anonymous: anonymous
            })
            (map-set support-programs program-id 
                (merge program { current-participants: (+ (get current-participants program) u1) }))
            (ok true)
        )
        ERR-NOT-FOUND
    )
)

;; Public Functions - Session Management
(define-public (schedule-group-session 
    (program-id uint)
    (session-number uint)
    (topic (string-ascii 200))
    (scheduled-time uint)
    (duration uint))
    (let ((session-id (var-get next-session-id)))
        (match (map-get? support-programs program-id)
            program (begin
                (asserts! (is-eq tx-sender (get facilitator program)) ERR-UNAUTHORIZED)
                (asserts! (get active program) ERR-INVALID-STATUS)
                (map-set group-sessions session-id {
                    program-id: program-id,
                    session-number: session-number,
                    facilitator: tx-sender,
                    participants: (list),
                    anonymous-participants: u0,
                    topic: topic,
                    scheduled-time: scheduled-time,
                    duration: duration,
                    status: STATUS-SCHEDULED,
                    session-notes: "",
                    resources-shared: (list),
                    attendance-count: u0,
                    feedback-score: u0
                })
                (var-set next-session-id (+ session-id u1))
                (ok session-id)
            )
            ERR-NOT-FOUND
        )
    )
)

(define-public (join-group-session (session-id uint) (anonymous bool))
    (match (map-get? group-sessions session-id)
        session (begin
            (asserts! (is-eq (get status session) STATUS-SCHEDULED) ERR-INVALID-STATUS)
            (asserts! (< (len (get participants session)) u20) ERR-SESSION-FULL)
            (if anonymous
                (begin
                    (map-set group-sessions session-id 
                        (merge session { anonymous-participants: (+ (get anonymous-participants session) u1) }))
                    (ok true)
                )
                (begin
                    (map-set group-sessions session-id 
                        (merge session { 
                            participants: (unwrap! (as-max-len? 
                                (append (get participants session) tx-sender) u20) ERR-SESSION-FULL)
                        }))
                    (ok true)
                )
            )
        )
        ERR-NOT-FOUND
    )
)

(define-public (complete-group-session 
    (session-id uint)
    (session-notes (string-ascii 1000))
    (resources-shared (list 10 uint)))
    (match (map-get? group-sessions session-id)
        session (begin
            (asserts! (is-eq tx-sender (get facilitator session)) ERR-UNAUTHORIZED)
            (asserts! (is-eq (get status session) STATUS-IN-PROGRESS) ERR-INVALID-STATUS)
            (map-set group-sessions session-id 
                (merge session { 
                    status: STATUS-COMPLETED,
                    session-notes: session-notes,
                    resources-shared: resources-shared,
                    attendance-count: (+ (len (get participants session)) (get anonymous-participants session))
                }))
            (ok true)
        )
        ERR-NOT-FOUND
    )
)

;; Public Functions - Educational Programs
(define-public (create-educational-program 
    (title (string-ascii 100))
    (content (string-ascii 2000))
    (category (string-ascii 50))
    (difficulty-level uint)
    (estimated-duration uint)
    (prerequisites (list 3 (string-ascii 100)))
    (learning-outcomes (list 5 (string-ascii 200))))
    (let ((program-id (var-get next-program-id)))
        (asserts! (and (>= difficulty-level u1) (<= difficulty-level u5)) ERR-INVALID-STATUS)
        (map-set educational-programs program-id {
            title: title,
            content: content,
            instructor: tx-sender,
            category: category,
            difficulty-level: difficulty-level,
            estimated-duration: estimated-duration,
            prerequisites: prerequisites,
            learning-outcomes: learning-outcomes,
            resources: (list),
            active: true,
            enrollment-count: u0,
            completion-rate: u0
        })
        (var-set next-program-id (+ program-id u1))
        (ok program-id)
    )
)

;; Public Functions - Resource Management
(define-public (create-wellness-resource 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (resource-type (string-ascii 50))
    (content-url (string-ascii 200))
    (category (string-ascii 50))
    (privacy-level uint)
    (tags (list 5 (string-ascii 30))))
    (let ((resource-id (var-get next-resource-id)))
        (asserts! (and (>= privacy-level PRIVACY-PUBLIC) (<= privacy-level PRIVACY-ANONYMOUS)) ERR-INVALID-PRIVACY-LEVEL)
        (map-set wellness-resources resource-id {
            title: title,
            description: description,
            resource-type: resource-type,
            content-url: content-url,
            category: category,
            privacy-level: privacy-level,
            creator: tx-sender,
            usage-count: u0,
            rating: u0,
            tags: tags,
            created-at: stacks-block-height,
            last-updated: stacks-block-height
        })
        (var-set next-resource-id (+ resource-id u1))
        (ok resource-id)
    )
)

(define-public (access-wellness-resource (resource-id uint))
    (match (map-get? wellness-resources resource-id)
        resource (begin
            (map-set wellness-resources resource-id 
                (merge resource { 
                    usage-count: (+ (get usage-count resource) u1),
                    last-updated: stacks-block-height
                }))
            (ok resource)
        )
        ERR-NOT-FOUND
    )
)

;; Public Functions - Anonymous Support
(define-public (request-anonymous-support 
    (support-type (string-ascii 50))
    (crisis-level uint))
    (let ((session-id (var-get next-session-id))
          (session-hash (keccak256 (concat (unwrap-panic (to-consensus-buff? tx-sender)) (unwrap-panic (to-consensus-buff? stacks-block-height))))))
        (asserts! (var-get anonymous-support-enabled) ERR-RESOURCE-UNAVAILABLE)
        (asserts! (and (>= crisis-level u1) (<= crisis-level u4)) ERR-INVALID-STATUS)
        (map-set anonymous-support-sessions session-id {
            session-hash: session-hash,
            participant-count: u1,
            support-type: support-type,
            duration: u0,
            crisis-level: crisis-level,
            matched-peers: u0,
            session-rating: u0,
            follow-up-needed: false,
            created-at: stacks-block-height,
            completed-at: none
        })
        (var-set next-session-id (+ session-id u1))
        (ok { session-id: session-id, session-hash: session-hash })
    )
)

;; Public Functions - Community Events
(define-public (organize-community-event 
    (name (string-ascii 100))
    (description (string-ascii 500))
    (event-type (string-ascii 50))
    (scheduled-time uint)
    (duration uint)
    (max-attendees uint)
    (location (string-ascii 200))
    (virtual bool)
    (registration-required bool))
    (let ((event-id (var-get next-session-id)))
        (map-set community-events event-id {
            name: name,
            description: description,
            event-type: event-type,
            organizer: tx-sender,
            scheduled-time: scheduled-time,
            duration: duration,
            max-attendees: max-attendees,
            current-attendees: u0,
            location: location,
            virtual: virtual,
            registration-required: registration-required,
            resources-provided: (list)
        })
        (var-set next-session-id (+ event-id u1))
        (ok event-id)
    )
)

;; Read-only Functions
(define-read-only (get-support-program (program-id uint))
    (map-get? support-programs program-id)
)

(define-read-only (get-group-session (session-id uint))
    (map-get? group-sessions session-id)
)

(define-read-only (get-educational-program (program-id uint))
    (map-get? educational-programs program-id)
)

(define-read-only (get-wellness-resource (resource-id uint))
    (map-get? wellness-resources resource-id)
)

(define-read-only (get-anonymous-session (session-id uint))
    (map-get? anonymous-support-sessions session-id)
)

(define-read-only (get-community-event (event-id uint))
    (map-get? community-events event-id)
)

(define-read-only (get-program-participation (program-id uint) (participant principal))
    (map-get? program-participants { program-id: program-id, participant: participant })
)

(define-read-only (get-contract-stats)
    {
        total-programs: (- (var-get next-program-id) u1),
        total-sessions: (- (var-get next-session-id) u1),
        total-resources: (- (var-get next-resource-id) u1),
        anonymous-support-enabled: (var-get anonymous-support-enabled),
        max-anonymous-sessions: (var-get max-anonymous-sessions)
    }
)

;; title: support-programs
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

