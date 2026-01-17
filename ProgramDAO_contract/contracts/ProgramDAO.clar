;; title: ProgramDAO
;; version: 1.0.0
;; summary: Decentralized voting contract for academic program approval
;; description: Multi-stakeholder participation and transparent accreditation decision recording

;; =====================
;; Constants
;; =====================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROGRAM-NOT-FOUND (err u101))
(define-constant ERR-PROGRAM-ALREADY-EXISTS (err u102))
(define-constant ERR-ALREADY-VOTED (err u103))
(define-constant ERR-VOTING-CLOSED (err u104))
(define-constant ERR-VOTING-STILL-OPEN (err u105))
(define-constant ERR-NOT-STAKEHOLDER (err u106))
(define-constant ERR-INVALID-ROLE (err u107))
(define-constant ERR-ALREADY-STAKEHOLDER (err u108))
(define-constant ERR-INVALID-INPUT (err u109))

;; Stakeholder roles
(define-constant ROLE-FACULTY u1)
(define-constant ROLE-STUDENT u2)
(define-constant ROLE-ADMINISTRATOR u3)
(define-constant ROLE-ACCREDITOR u4)
(define-constant ROLE-INDUSTRY u5)

;; Vote weights by role
(define-constant WEIGHT-FACULTY u3)
(define-constant WEIGHT-STUDENT u2)
(define-constant WEIGHT-ADMINISTRATOR u3)
(define-constant WEIGHT-ACCREDITOR u5)
(define-constant WEIGHT-INDUSTRY u2)

;; Program statuses
(define-constant STATUS-PENDING u0)
(define-constant STATUS-APPROVED u1)
(define-constant STATUS-REJECTED u2)

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; =====================
;; Data Variables
;; =====================

;; Program ID counter
(define-data-var program-id-counter uint u0)

;; Minimum quorum percentage (out of 100)
(define-data-var min-quorum uint u50)

;; Default voting duration in blocks (approximately 7 days at 10 min/block)
(define-data-var default-voting-duration uint u1008)

;; =====================
;; Data Maps
;; =====================

;; Stakeholder registry - maps address to their role
(define-map stakeholders
    principal
    {
        role: uint,
        registered-at: uint,
        is-active: bool
    }
)

;; Academic programs proposed for approval
(define-map programs
    uint
    {
        name: (string-ascii 100),
        description: (string-ascii 500),
        proposer: principal,
        created-at: uint,
        voting-ends-at: uint,
        status: uint,
        votes-for: uint,
        votes-against: uint,
        total-weight-voted: uint,
        finalized: bool
    }
)

;; Track individual votes
(define-map votes
    { program-id: uint, voter: principal }
    {
        vote: bool,
        weight: uint,
        voted-at: uint
    }
)

;; Accreditation decisions record
(define-map accreditation-records
    uint
    {
        program-id: uint,
        decision: uint,
        decided-at: uint,
        total-votes-for: uint,
        total-votes-against: uint,
        quorum-met: bool
    }
)

;; =====================
;; Private Functions
;; =====================

;; Get vote weight based on role
(define-private (get-vote-weight (role uint))
    (if (is-eq role ROLE-FACULTY)
        WEIGHT-FACULTY
        (if (is-eq role ROLE-STUDENT)
            WEIGHT-STUDENT
            (if (is-eq role ROLE-ADMINISTRATOR)
                WEIGHT-ADMINISTRATOR
                (if (is-eq role ROLE-ACCREDITOR)
                    WEIGHT-ACCREDITOR
                    (if (is-eq role ROLE-INDUSTRY)
                        WEIGHT-INDUSTRY
                        u0
                    )
                )
            )
        )
    )
)

;; Check if role is valid
(define-private (is-valid-role (role uint))
    (or
        (is-eq role ROLE-FACULTY)
        (or
            (is-eq role ROLE-STUDENT)
            (or
                (is-eq role ROLE-ADMINISTRATOR)
                (or
                    (is-eq role ROLE-ACCREDITOR)
                    (is-eq role ROLE-INDUSTRY)
                )
            )
        )
    )
)

;; Check if sender is contract owner
(define-private (is-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; =====================
;; Public Functions
;; =====================

;; Register a new stakeholder (only owner can register)
(define-public (register-stakeholder (stakeholder principal) (role uint))
    (begin
        ;; Only owner can register stakeholders
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        ;; Validate role
        (asserts! (is-valid-role role) ERR-INVALID-ROLE)
        ;; Check if already registered
        (asserts! (is-none (map-get? stakeholders stakeholder)) ERR-ALREADY-STAKEHOLDER)
        ;; Register the stakeholder
        (ok (map-set stakeholders stakeholder {
            role: role,
            registered-at: stacks-block-height,
            is-active: true
        }))
    )
)

;; Deactivate a stakeholder (only owner)
(define-public (deactivate-stakeholder (stakeholder principal))
    (let ((stakeholder-data (unwrap! (map-get? stakeholders stakeholder) ERR-NOT-STAKEHOLDER)))
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (ok (map-set stakeholders stakeholder (merge stakeholder-data { is-active: false })))
    )
)

;; Reactivate a stakeholder (only owner)
(define-public (reactivate-stakeholder (stakeholder principal))
    (let ((stakeholder-data (unwrap! (map-get? stakeholders stakeholder) ERR-NOT-STAKEHOLDER)))
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (ok (map-set stakeholders stakeholder (merge stakeholder-data { is-active: true })))
    )
)

;; Submit a new academic program for approval
(define-public (submit-program (name (string-ascii 100)) (description (string-ascii 500)))
    (let (
        (stakeholder-data (unwrap! (map-get? stakeholders tx-sender) ERR-NOT-STAKEHOLDER))
        (new-id (+ (var-get program-id-counter) u1))
        (voting-end (+ stacks-block-height (var-get default-voting-duration)))
    )
        ;; Only active stakeholders can submit
        (asserts! (get is-active stakeholder-data) ERR-NOT-AUTHORIZED)
        ;; Validate input
        (asserts! (> (len name) u0) ERR-INVALID-INPUT)
        ;; Create the program
        (map-set programs new-id {
            name: name,
            description: description,
            proposer: tx-sender,
            created-at: stacks-block-height,
            voting-ends-at: voting-end,
            status: STATUS-PENDING,
            votes-for: u0,
            votes-against: u0,
            total-weight-voted: u0,
            finalized: false
        })
        ;; Increment counter
        (var-set program-id-counter new-id)
        (ok new-id)
    )
)

;; Cast a vote on a program
(define-public (cast-vote (program-id uint) (vote-for bool))
    (let (
        (stakeholder-data (unwrap! (map-get? stakeholders tx-sender) ERR-NOT-STAKEHOLDER))
        (program-data (unwrap! (map-get? programs program-id) ERR-PROGRAM-NOT-FOUND))
        (vote-weight (get-vote-weight (get role stakeholder-data)))
    )
        ;; Check stakeholder is active
        (asserts! (get is-active stakeholder-data) ERR-NOT-AUTHORIZED)
        ;; Check voting is still open
        (asserts! (<= stacks-block-height (get voting-ends-at program-data)) ERR-VOTING-CLOSED)
        ;; Check not finalized
        (asserts! (not (get finalized program-data)) ERR-VOTING-CLOSED)
        ;; Check hasn't already voted
        (asserts! (is-none (map-get? votes { program-id: program-id, voter: tx-sender })) ERR-ALREADY-VOTED)
        ;; Record the vote
        (map-set votes { program-id: program-id, voter: tx-sender } {
            vote: vote-for,
            weight: vote-weight,
            voted-at: stacks-block-height
        })
        ;; Update program vote counts
        (if vote-for
            (map-set programs program-id (merge program-data {
                votes-for: (+ (get votes-for program-data) vote-weight),
                total-weight-voted: (+ (get total-weight-voted program-data) vote-weight)
            }))
            (map-set programs program-id (merge program-data {
                votes-against: (+ (get votes-against program-data) vote-weight),
                total-weight-voted: (+ (get total-weight-voted program-data) vote-weight)
            }))
        )
        (ok true)
    )
)

;; Finalize voting and record accreditation decision
(define-public (finalize-program (program-id uint))
    (let (
        (program-data (unwrap! (map-get? programs program-id) ERR-PROGRAM-NOT-FOUND))
        (votes-for-count (get votes-for program-data))
        (votes-against-count (get votes-against program-data))
        (total-votes (+ votes-for-count votes-against-count))
        (is-approved (> votes-for-count votes-against-count))
        (final-status (if is-approved STATUS-APPROVED STATUS-REJECTED))
    )
        ;; Check voting period has ended
        (asserts! (> stacks-block-height (get voting-ends-at program-data)) ERR-VOTING-STILL-OPEN)
        ;; Check not already finalized
        (asserts! (not (get finalized program-data)) ERR-VOTING-CLOSED)
        ;; Update program status
        (map-set programs program-id (merge program-data {
            status: final-status,
            finalized: true
        }))
        ;; Record accreditation decision
        (map-set accreditation-records program-id {
            program-id: program-id,
            decision: final-status,
            decided-at: stacks-block-height,
            total-votes-for: votes-for-count,
            total-votes-against: votes-against-count,
            quorum-met: (>= total-votes (var-get min-quorum))
        })
        (ok final-status)
    )
)

;; Update voting parameters (only owner)
(define-public (set-voting-duration (new-duration uint))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> new-duration u0) ERR-INVALID-INPUT)
        (var-set default-voting-duration new-duration)
        (ok true)
    )
)

;; Update minimum quorum (only owner)
(define-public (set-min-quorum (new-quorum uint))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-quorum u100) ERR-INVALID-INPUT)
        (var-set min-quorum new-quorum)
        (ok true)
    )
)

;; =====================
;; Read-Only Functions
;; =====================

;; Get stakeholder information
(define-read-only (get-stakeholder (stakeholder principal))
    (map-get? stakeholders stakeholder)
)

;; Get program details
(define-read-only (get-program (program-id uint))
    (map-get? programs program-id)
)

;; Get vote details for a specific voter on a program
(define-read-only (get-vote (program-id uint) (voter principal))
    (map-get? votes { program-id: program-id, voter: voter })
)

;; Get accreditation record
(define-read-only (get-accreditation-record (program-id uint))
    (map-get? accreditation-records program-id)
)

;; Get current program count
(define-read-only (get-program-count)
    (var-get program-id-counter)
)

;; Check if voting is open for a program
(define-read-only (is-voting-open (program-id uint))
    (match (map-get? programs program-id)
        program-data (and
            (<= stacks-block-height (get voting-ends-at program-data))
            (not (get finalized program-data))
        )
        false
    )
)

;; Get voting parameters
(define-read-only (get-voting-parameters)
    {
        default-duration: (var-get default-voting-duration),
        min-quorum: (var-get min-quorum)
    }
)

;; Check if address is a stakeholder
(define-read-only (is-stakeholder (address principal))
    (match (map-get? stakeholders address)
        stakeholder-data (get is-active stakeholder-data)
        false
    )
)

;; Get contract owner
(define-read-only (get-contract-owner)
    CONTRACT-OWNER
)

;; Get role name as string
(define-read-only (get-role-name (role uint))
    (if (is-eq role ROLE-FACULTY)
        "Faculty"
        (if (is-eq role ROLE-STUDENT)
            "Student"
            (if (is-eq role ROLE-ADMINISTRATOR)
                "Administrator"
                (if (is-eq role ROLE-ACCREDITOR)
                    "Accreditor"
                    (if (is-eq role ROLE-INDUSTRY)
                        "Industry"
                        "Unknown"
                    )
                )
            )
        )
    )
)

;; Get program status as string
(define-read-only (get-status-name (status uint))
    (if (is-eq status STATUS-PENDING)
        "Pending"
        (if (is-eq status STATUS-APPROVED)
            "Approved"
            (if (is-eq status STATUS-REJECTED)
                "Rejected"
                "Unknown"
            )
        )
    )
)
