;; title: StandardsProtocol
;; version: 1.0.0
;; summary: Learning regulation voting contract for institutional standards
;; description: Enables transparent decision-making on institutional standards through
;;              faculty-administration participation and oracle integration

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-proposal-closed (err u104))
(define-constant err-invalid-role (err u105))
(define-constant err-not-oracle (err u106))
(define-constant err-proposal-active (err u107))

;; data vars
;;
(define-data-var proposal-nonce uint u0)
(define-data-var voting-period uint u1440) ;; ~10 days in blocks (assuming 10 min blocks)

;; data maps
;;
;; Participants registry with roles
(define-map participants
    principal
    {
        role: (string-ascii 20),
        active: bool,
        registered-at: uint
    }
)

;; Proposals for standards/regulations
(define-map proposals
    uint
    {
        title: (string-utf8 100),
        description: (string-utf8 500),
        proposer: principal,
        created-at: uint,
        voting-ends-at: uint,
        status: (string-ascii 20),
        votes-for: uint,
        votes-against: uint,
        oracle-verified: bool,
        oracle-data: (optional (string-utf8 200))
    }
)

;; Vote tracking
(define-map votes
    {proposal-id: uint, voter: principal}
    {
        vote: bool,
        voted-at: uint,
        weight: uint
    }
)

;; Oracle registry
(define-map oracles
    principal
    {
        active: bool,
        reputation: uint
    }
)

;; public functions
;;

;; Register a participant with a specific role
(define-public (register-participant (participant principal) (role (string-ascii 20)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (or (is-eq role "faculty")
                      (is-eq role "admin")
                      (is-eq role "student")) err-invalid-role)
        (ok (map-set participants
            participant
            {
                role: role,
                active: true,
                registered-at: stacks-block-height
            }
        ))
    )
)

;; Deactivate a participant
(define-public (deactivate-participant (participant principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (match (map-get? participants participant)
            participant-data
                (ok (map-set participants
                    participant
                    (merge participant-data {active: false})
                ))
            err-not-authorized
        )
    )
)

;; Register an oracle
(define-public (register-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set oracles
            oracle
            {
                active: true,
                reputation: u100
            }
        ))
    )
)

;; Create a new proposal
(define-public (create-proposal (title (string-utf8 100)) (description (string-utf8 500)))
    (let
        (
            (participant-data (unwrap! (map-get? participants tx-sender) err-not-authorized))
            (proposal-id (var-get proposal-nonce))
        )
        (asserts! (get active participant-data) err-not-authorized)
        (map-set proposals
            proposal-id
            {
                title: title,
                description: description,
                proposer: tx-sender,
                created-at: stacks-block-height,
                voting-ends-at: (+ stacks-block-height (var-get voting-period)),
                status: "active",
                votes-for: u0,
                votes-against: u0,
                oracle-verified: false,
                oracle-data: none
            }
        )
        (var-set proposal-nonce (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (participant-data (unwrap! (map-get? participants tx-sender) err-not-authorized))
            (vote-weight (get-vote-weight (get role participant-data)))
        )
        (asserts! (get active participant-data) err-not-authorized)
        (asserts! (is-eq (get status proposal) "active") err-proposal-closed)
        (asserts! (<= stacks-block-height (get voting-ends-at proposal)) err-proposal-closed)
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender})) err-already-voted)

        ;; Record vote
        (map-set votes
            {proposal-id: proposal-id, voter: tx-sender}
            {
                vote: vote-for,
                voted-at: stacks-block-height,
                weight: vote-weight
            }
        )

        ;; Update proposal vote counts
        (if vote-for
            (map-set proposals
                proposal-id
                (merge proposal {votes-for: (+ (get votes-for proposal) vote-weight)})
            )
            (map-set proposals
                proposal-id
                (merge proposal {votes-against: (+ (get votes-against proposal) vote-weight)})
            )
        )
        (ok true)
    )
)

;; Oracle submits verification data
(define-public (oracle-verify (proposal-id uint) (verification-data (string-utf8 200)))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (oracle-data (unwrap! (map-get? oracles tx-sender) err-not-oracle))
        )
        (asserts! (get active oracle-data) err-not-oracle)
        (map-set proposals
            proposal-id
            (merge proposal {
                oracle-verified: true,
                oracle-data: (some verification-data)
            })
        )
        (ok true)
    )
)

;; Finalize a proposal (close voting)
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        )
        (asserts! (is-eq (get status proposal) "active") err-proposal-closed)
        (asserts! (> stacks-block-height (get voting-ends-at proposal)) err-proposal-active)

        (map-set proposals
            proposal-id
            (merge proposal {
                status: (if (> (get votes-for proposal) (get votes-against proposal))
                    "approved"
                    "rejected"
                )
            })
        )
        (ok true)
    )
)

;; Update voting period (owner only)
(define-public (set-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set voting-period new-period))
    )
)

;; read only functions
;;

;; Get participant details
(define-read-only (get-participant (participant principal))
    (map-get? participants participant)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get oracle details
(define-read-only (get-oracle (oracle principal))
    (map-get? oracles oracle)
)

;; Get current proposal nonce
(define-read-only (get-proposal-count)
    (ok (var-get proposal-nonce))
)

;; Get voting period
(define-read-only (get-voting-period)
    (ok (var-get voting-period))
)

;; Check if proposal is approved
(define-read-only (is-proposal-approved (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok (is-eq (get status proposal) "approved"))
        err-proposal-not-found
    )
)

;; Get proposal results
(define-read-only (get-proposal-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            status: (get status proposal),
            oracle-verified: (get oracle-verified proposal)
        })
        err-proposal-not-found
    )
)

;; private functions
;;

;; Calculate vote weight based on role
(define-private (get-vote-weight (role (string-ascii 20)))
    (if (is-eq role "admin")
        u3
        (if (is-eq role "faculty")
            u2
            u1
        )
    )
)
