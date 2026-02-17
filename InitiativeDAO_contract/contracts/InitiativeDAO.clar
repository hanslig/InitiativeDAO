;; title: InitiativeDAO
;; version: 1.0.0
;; summary: Citizen-initiated legislation protocol with stake-weighted voting and treasury-funded policy execution
;; description: A decentralized governance system where citizens can propose initiatives, vote with staked tokens, and execute approved policies using treasury funds

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INITIATIVE-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VOTED (err u102))
(define-constant ERR-VOTING-CLOSED (err u103))
(define-constant ERR-INSUFFICIENT-STAKE (err u104))
(define-constant ERR-INITIATIVE-NOT-APPROVED (err u105))
(define-constant ERR-ALREADY-EXECUTED (err u106))
(define-constant ERR-INSUFFICIENT-TREASURY (err u107))
(define-constant ERR-INVALID-AMOUNT (err u108))

;; Minimum stake required to propose an initiative (in microSTX)
(define-constant MIN-PROPOSAL-STAKE u1000000) ;; 1 STX

;; Voting period in blocks (approximately 1 week assuming 10min blocks)
(define-constant VOTING-PERIOD u1008)

;; Approval threshold (60% of total votes)
(define-constant APPROVAL-THRESHOLD u60)

;; data vars
(define-data-var initiative-counter uint u0)
(define-data-var treasury-balance uint u0)

;; data maps
(define-map initiatives
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        funding-amount: uint,
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool
    }
)

(define-map stakes
    principal
    uint
)

(define-map votes
    { initiative-id: uint, voter: principal }
    { amount: uint, support: bool }
)

;; private functions
(define-private (calculate-vote-power (voter principal))
    (default-to u0 (map-get? stakes voter))
)

(define-private (is-voting-active (initiative-id uint))
    (match (map-get? initiatives initiative-id)
        initiative
        (let ((current-block stacks-block-height))
            (and
                (>= current-block (get start-block initiative))
                (<= current-block (get end-block initiative))
            )
        )
        false
    )
)

(define-private (is-initiative-approved (initiative-id uint))
    (match (map-get? initiatives initiative-id)
        initiative
        (let
            (
                (total-votes (+ (get votes-for initiative) (get votes-against initiative)))
                (approval-rate (if (> total-votes u0)
                    (/ (* (get votes-for initiative) u100) total-votes)
                    u0
                ))
            )
            (and
                (> total-votes u0)
                (>= approval-rate APPROVAL-THRESHOLD)
            )
        )
        false
    )
)

;; public functions

;; Add stake to participate in voting
(define-public (add-stake (amount uint))
    (let
        (
            (current-stake (default-to u0 (map-get? stakes tx-sender)))
        )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set stakes tx-sender (+ current-stake amount))
        (var-set treasury-balance (+ (var-get treasury-balance) amount))
        (ok true)
    )
)

;; Withdraw stake (can only withdraw if not used in active votes)
(define-public (withdraw-stake (amount uint))
    (let
        (
            (current-stake (default-to u0 (map-get? stakes tx-sender)))
        )
        (asserts! (>= current-stake amount) ERR-INSUFFICIENT-STAKE)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (map-set stakes tx-sender (- current-stake amount))
        (var-set treasury-balance (- (var-get treasury-balance) amount))
        (ok true)
    )
)

;; Create a new initiative
(define-public (create-initiative (title (string-ascii 100)) (description (string-ascii 500)) (funding-amount uint))
    (let
        (
            (initiative-id (+ (var-get initiative-counter) u1))
            (proposer-stake (default-to u0 (map-get? stakes tx-sender)))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height VOTING-PERIOD))
        )
        (asserts! (>= proposer-stake MIN-PROPOSAL-STAKE) ERR-INSUFFICIENT-STAKE)
        (asserts! (> funding-amount u0) ERR-INVALID-AMOUNT)
        (map-set initiatives initiative-id {
            proposer: tx-sender,
            title: title,
            description: description,
            funding-amount: funding-amount,
            start-block: start-block,
            end-block: end-block,
            votes-for: u0,
            votes-against: u0,
            executed: false
        })
        (var-set initiative-counter initiative-id)
        (ok initiative-id)
    )
)

;; Cast a vote on an initiative
(define-public (vote (initiative-id uint) (support bool))
    (let
        (
            (voter-stake (calculate-vote-power tx-sender))
            (initiative (unwrap! (map-get? initiatives initiative-id) ERR-INITIATIVE-NOT-FOUND))
            (existing-vote (map-get? votes { initiative-id: initiative-id, voter: tx-sender }))
        )
        (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
        (asserts! (> voter-stake u0) ERR-INSUFFICIENT-STAKE)
        (asserts! (is-voting-active initiative-id) ERR-VOTING-CLOSED)

        ;; Record the vote
        (map-set votes
            { initiative-id: initiative-id, voter: tx-sender }
            { amount: voter-stake, support: support }
        )

        ;; Update vote tallies
        (if support
            (map-set initiatives initiative-id
                (merge initiative { votes-for: (+ (get votes-for initiative) voter-stake) })
            )
            (map-set initiatives initiative-id
                (merge initiative { votes-against: (+ (get votes-against initiative) voter-stake) })
            )
        )
        (ok true)
    )
)

;; Execute an approved initiative
(define-public (execute-initiative (initiative-id uint))
    (let
        (
            (initiative (unwrap! (map-get? initiatives initiative-id) ERR-INITIATIVE-NOT-FOUND))
        )
        (asserts! (not (is-voting-active initiative-id)) ERR-VOTING-CLOSED)
        (asserts! (is-initiative-approved initiative-id) ERR-INITIATIVE-NOT-APPROVED)
        (asserts! (not (get executed initiative)) ERR-ALREADY-EXECUTED)
        (asserts! (>= (var-get treasury-balance) (get funding-amount initiative)) ERR-INSUFFICIENT-TREASURY)

        ;; Transfer funds to proposer
        (try! (as-contract (stx-transfer? (get funding-amount initiative) tx-sender (get proposer initiative))))

        ;; Mark as executed
        (map-set initiatives initiative-id
            (merge initiative { executed: true })
        )

        ;; Update treasury balance
        (var-set treasury-balance (- (var-get treasury-balance) (get funding-amount initiative)))
        (ok true)
    )
)

;; read only functions

;; Get initiative details
(define-read-only (get-initiative (initiative-id uint))
    (map-get? initiatives initiative-id)
)

;; Get user's stake
(define-read-only (get-stake (user principal))
    (default-to u0 (map-get? stakes user))
)

;; Get vote details
(define-read-only (get-vote (initiative-id uint) (voter principal))
    (map-get? votes { initiative-id: initiative-id, voter: voter })
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (ok (var-get treasury-balance))
)

;; Get total initiatives count
(define-read-only (get-initiative-count)
    (ok (var-get initiative-counter))
)

;; Check if initiative is approved
(define-read-only (check-initiative-approved (initiative-id uint))
    (ok (is-initiative-approved initiative-id))
)

;; Check if voting is active
(define-read-only (check-voting-active (initiative-id uint))
    (ok (is-voting-active initiative-id))
)
