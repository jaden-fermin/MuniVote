;; title: MuniVote
;; version: 1.0.0
;; summary: On-chain municipal governance protocol for local electoral processes
;; description: A decentralized voting system for municipal elections that ensures
;; transparency, immutability, and security for local governance decisions.

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ELECTION-NOT-FOUND (err u101))
(define-constant ERR-ELECTION-NOT-ACTIVE (err u102))
(define-constant ERR-ALREADY-VOTED (err u103))
(define-constant ERR-NOT-REGISTERED (err u104))
(define-constant ERR-INVALID-CANDIDATE (err u105))
(define-constant ERR-ELECTION-ENDED (err u106))
(define-constant ERR-ELECTION-NOT-ENDED (err u107))
(define-constant ERR-ALREADY-REGISTERED (err u108))
(define-constant ERR-REGISTRATION-CLOSED (err u109))

;; Election status constants
(define-constant STATUS-PENDING u0)
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-ENDED u2)

;; data vars
;;

;; Counter for election IDs
(define-data-var election-counter uint u0)

;; Contract owner/administrator
(define-data-var contract-owner principal tx-sender)

;; data maps
;;

;; Election data structure
(define-map elections
    uint  ;; election-id
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        creator: principal,
        start-block: uint,
        end-block: uint,
        status: uint,
        total-votes: uint,
        candidate-count: uint
    }
)

;; Candidates for each election
(define-map candidates
    { election-id: uint, candidate-id: uint }
    {
        name: (string-ascii 100),
        description: (string-ascii 300),
        vote-count: uint
    }
)

;; Voter registration for elections
(define-map registered-voters
    { election-id: uint, voter: principal }
    {
        registered: bool,
        registration-block: uint
    }
)

;; Track votes to prevent double voting
(define-map votes
    { election-id: uint, voter: principal }
    {
        candidate-id: uint,
        vote-block: uint
    }
)

;; public functions
;;

;; Create a new election
(define-public (create-election
    (title (string-ascii 100))
    (description (string-ascii 500))
    (start-block uint)
    (end-block uint)
    (candidates-list (list 20 (string-ascii 100))))

    (let
        (
            (election-id (+ (var-get election-counter) u1))
            (candidate-count (len candidates-list))
        )

        ;; Only contract owner can create elections
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)

        ;; Create election entry
        (map-set elections election-id {
            title: title,
            description: description,
            creator: tx-sender,
            start-block: start-block,
            end-block: end-block,
            status: STATUS-PENDING,
            total-votes: u0,
            candidate-count: candidate-count
        })

        ;; Add candidates
        (map add-candidate-helper candidates-list)

        ;; Increment counter
        (var-set election-counter election-id)

        (ok election-id)
    )
)

;; Helper function to add candidates
(define-private (add-candidate-helper (candidate-name (string-ascii 100)))
    (let
        (
            (election-id (var-get election-counter))
            (current-count (default-to u0
                (get candidate-count (map-get? elections election-id))))
        )
        (map-set candidates
            { election-id: election-id, candidate-id: current-count }
            {
                name: candidate-name,
                description: "",
                vote-count: u0
            }
        )
    )
)

;; Register to vote in an election
(define-public (register-voter (election-id uint))
    (let
        (
            (election (unwrap! (map-get? elections election-id) ERR-ELECTION-NOT-FOUND))
            (existing-registration (map-get? registered-voters
                { election-id: election-id, voter: tx-sender }))
        )

        ;; Check if already registered
        (asserts! (is-none existing-registration) ERR-ALREADY-REGISTERED)

        ;; Check if registration is still open (before election starts)
        (asserts! (< stacks-block-height (get start-block election)) ERR-REGISTRATION-CLOSED)

        ;; Register voter
        (map-set registered-voters
            { election-id: election-id, voter: tx-sender }
            {
                registered: true,
                registration-block: stacks-block-height
            }
        )

        (ok true)
    )
)

;; Cast a vote
(define-public (cast-vote (election-id uint) (candidate-id uint))
    (let
        (
            (election (unwrap! (map-get? elections election-id) ERR-ELECTION-NOT-FOUND))
            (voter-registration (unwrap!
                (map-get? registered-voters { election-id: election-id, voter: tx-sender })
                ERR-NOT-REGISTERED))
            (existing-vote (map-get? votes { election-id: election-id, voter: tx-sender }))
            (candidate (unwrap!
                (map-get? candidates { election-id: election-id, candidate-id: candidate-id })
                ERR-INVALID-CANDIDATE))
        )

        ;; Verify voter is registered
        (asserts! (get registered voter-registration) ERR-NOT-REGISTERED)

        ;; Check if already voted
        (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)

        ;; Check if election is active
        (asserts! (>= stacks-block-height (get start-block election)) ERR-ELECTION-NOT-ACTIVE)
        (asserts! (< stacks-block-height (get end-block election)) ERR-ELECTION-ENDED)

        ;; Record vote
        (map-set votes
            { election-id: election-id, voter: tx-sender }
            {
                candidate-id: candidate-id,
                vote-block: stacks-block-height
            }
        )

        ;; Update candidate vote count
        (map-set candidates
            { election-id: election-id, candidate-id: candidate-id }
            (merge candidate { vote-count: (+ (get vote-count candidate) u1) })
        )

        ;; Update total votes
        (map-set elections election-id
            (merge election { total-votes: (+ (get total-votes election) u1) })
        )

        (ok true)
    )
)

;; End an election (only contract owner)
(define-public (end-election (election-id uint))
    (let
        (
            (election (unwrap! (map-get? elections election-id) ERR-ELECTION-NOT-FOUND))
        )

        ;; Only contract owner can end elections
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)

        ;; Check if election end block has passed
        (asserts! (>= stacks-block-height (get end-block election)) ERR-ELECTION-NOT-ENDED)

        ;; Update election status
        (map-set elections election-id
            (merge election { status: STATUS-ENDED })
        )

        (ok true)
    )
)

;; read only functions
;;

;; Get election details
(define-read-only (get-election (election-id uint))
    (ok (map-get? elections election-id))
)

;; Get candidate details
(define-read-only (get-candidate (election-id uint) (candidate-id uint))
    (ok (map-get? candidates { election-id: election-id, candidate-id: candidate-id }))
)

;; Check if voter is registered
(define-read-only (is-voter-registered (election-id uint) (voter principal))
    (ok (map-get? registered-voters { election-id: election-id, voter: voter }))
)

;; Check if voter has voted
(define-read-only (has-voted (election-id uint) (voter principal))
    (ok (is-some (map-get? votes { election-id: election-id, voter: voter })))
)

;; Get vote details for a voter
(define-read-only (get-vote (election-id uint) (voter principal))
    (ok (map-get? votes { election-id: election-id, voter: voter }))
)

;; Get current election counter
(define-read-only (get-election-count)
    (ok (var-get election-counter))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok (var-get contract-owner))
)

;; Check if election is active
(define-read-only (is-election-active (election-id uint))
    (match (map-get? elections election-id)
        election (ok (and
            (>= stacks-block-height (get start-block election))
            (< stacks-block-height (get end-block election))
            (is-eq (get status election) STATUS-ACTIVE)))
        (ok false)
    )
)

;; Get election results
(define-read-only (get-election-results (election-id uint))
    (let
        (
            (election (unwrap! (map-get? elections election-id) ERR-ELECTION-NOT-FOUND))
        )

        ;; Return election summary
        (ok {
            election-id: election-id,
            title: (get title election),
            total-votes: (get total-votes election),
            status: (get status election),
            candidate-count: (get candidate-count election)
        })
    )
)

;; private functions
;;

;; Transfer contract ownership (only current owner)
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)
