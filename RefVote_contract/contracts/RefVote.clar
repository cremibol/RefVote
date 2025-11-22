;; title: RefVote
;; version: 1.0.0
;; summary: On-chain referendum contract enabling public ballot measures and constitutional amendment voting
;; description: Implements oracle-verified eligibility and unanimous aggregation logic for public voting

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-REFERENDUM-NOT-FOUND (err u101))
(define-constant ERR-REFERENDUM-CLOSED (err u102))
(define-constant ERR-REFERENDUM-ACTIVE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-NOT-ELIGIBLE (err u105))
(define-constant ERR-INVALID-ORACLE (err u106))
(define-constant ERR-INVALID-PARAMETERS (err u107))
(define-constant ERR-UNANIMOUS-REQUIRED (err u108))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant REFERENDUM-TYPE-BALLOT u1)
(define-constant REFERENDUM-TYPE-CONSTITUTIONAL u2)

;; Data variables
(define-data-var referendum-nonce uint u0)
(define-data-var oracle-address principal CONTRACT-OWNER)

;; Data maps
(define-map referendums
    uint
    {
        title: (string-ascii 256),
        description: (string-ascii 1024),
        referendum-type: uint,
        creator: principal,
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        total-votes: uint,
        is-active: bool,
        requires-unanimous: bool
    }
)

(define-map voter-eligibility
    { referendum-id: uint, voter: principal }
    { is-eligible: bool, verified-by-oracle: bool }
)

(define-map votes
    { referendum-id: uint, voter: principal }
    { vote: bool, block-height: uint }
)

;; Private functions

(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-oracle)
    (is-eq tx-sender (var-get oracle-address))
)

(define-private (is-referendum-active (referendum-id uint))
    (match (map-get? referendums referendum-id)
        referendum (and
            (get is-active referendum)
            (>= stacks-block-height (get start-block referendum))
            (<= stacks-block-height (get end-block referendum))
        )
        false
    )
)

(define-private (has-voted (referendum-id uint) (voter principal))
    (is-some (map-get? votes { referendum-id: referendum-id, voter: voter }))
)

(define-private (check-unanimous-requirement (referendum-id uint))
    (match (map-get? referendums referendum-id)
        referendum
        (if (get requires-unanimous referendum)
            (and
                (> (get total-votes referendum) u0)
                (is-eq (get votes-against referendum) u0)
            )
            (> (get votes-for referendum) (get votes-against referendum))
        )
        false
    )
)

;; Public functions

;; Set the oracle address (only contract owner)
(define-public (set-oracle (new-oracle principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (ok (var-set oracle-address new-oracle))
    )
)

;; Create a new referendum
(define-public (create-referendum
    (title (string-ascii 256))
    (description (string-ascii 1024))
    (referendum-type uint)
    (duration-blocks uint)
    (requires-unanimous bool)
)
    (let
        (
            (referendum-id (+ (var-get referendum-nonce) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height duration-blocks))
        )
        (asserts! (> duration-blocks u0) ERR-INVALID-PARAMETERS)
        (asserts! (or (is-eq referendum-type REFERENDUM-TYPE-BALLOT)
                     (is-eq referendum-type REFERENDUM-TYPE-CONSTITUTIONAL))
                 ERR-INVALID-PARAMETERS)

        (map-set referendums referendum-id {
            title: title,
            description: description,
            referendum-type: referendum-type,
            creator: tx-sender,
            start-block: start-block,
            end-block: end-block,
            votes-for: u0,
            votes-against: u0,
            total-votes: u0,
            is-active: true,
            requires-unanimous: requires-unanimous
        })

        (var-set referendum-nonce referendum-id)
        (ok referendum-id)
    )
)

;; Oracle verifies voter eligibility
(define-public (verify-voter-eligibility
    (referendum-id uint)
    (voter principal)
    (is-eligible bool)
)
    (begin
        (asserts! (is-oracle) ERR-INVALID-ORACLE)
        (asserts! (is-some (map-get? referendums referendum-id)) ERR-REFERENDUM-NOT-FOUND)

        (ok (map-set voter-eligibility
            { referendum-id: referendum-id, voter: voter }
            { is-eligible: is-eligible, verified-by-oracle: true }
        ))
    )
)

;; Batch verify voter eligibility (for efficiency)
(define-public (batch-verify-eligibility
    (referendum-id uint)
    (voters (list 100 principal))
)
    (begin
        (asserts! (is-oracle) ERR-INVALID-ORACLE)
        (asserts! (is-some (map-get? referendums referendum-id)) ERR-REFERENDUM-NOT-FOUND)

        (ok (map set-voter-eligible voters))
    )
)

(define-private (set-voter-eligible (voter principal))
    (map-set voter-eligibility
        { referendum-id: (var-get referendum-nonce), voter: voter }
        { is-eligible: true, verified-by-oracle: true }
    )
)

;; Cast a vote
(define-public (cast-vote (referendum-id uint) (vote-for bool))
    (let
        (
            (referendum (unwrap! (map-get? referendums referendum-id) ERR-REFERENDUM-NOT-FOUND))
            (eligibility (map-get? voter-eligibility { referendum-id: referendum-id, voter: tx-sender }))
        )
        (asserts! (is-referendum-active referendum-id) ERR-REFERENDUM-CLOSED)
        (asserts! (not (has-voted referendum-id tx-sender)) ERR-ALREADY-VOTED)

        ;; Check eligibility if oracle verification is required
        (asserts!
            (match eligibility
                elig-data (and (get is-eligible elig-data) (get verified-by-oracle elig-data))
                true ;; If no eligibility record, allow voting (optional: can be changed to require verification)
            )
            ERR-NOT-ELIGIBLE
        )

        ;; Record the vote
        (map-set votes
            { referendum-id: referendum-id, voter: tx-sender }
            { vote: vote-for, block-height: stacks-block-height }
        )

        ;; Update referendum vote counts
        (map-set referendums referendum-id
            (merge referendum {
                votes-for: (if vote-for
                    (+ (get votes-for referendum) u1)
                    (get votes-for referendum)
                ),
                votes-against: (if vote-for
                    (get votes-against referendum)
                    (+ (get votes-against referendum) u1)
                ),
                total-votes: (+ (get total-votes referendum) u1)
            })
        )

        (ok true)
    )
)

;; Close a referendum (only creator or contract owner)
(define-public (close-referendum (referendum-id uint))
    (let
        (
            (referendum (unwrap! (map-get? referendums referendum-id) ERR-REFERENDUM-NOT-FOUND))
        )
        (asserts!
            (or
                (is-eq tx-sender (get creator referendum))
                (is-contract-owner)
            )
            ERR-NOT-AUTHORIZED
        )
        (asserts! (get is-active referendum) ERR-REFERENDUM-CLOSED)

        (ok (map-set referendums referendum-id
            (merge referendum { is-active: false })
        ))
    )
)

;; Read-only functions

;; Get referendum details
(define-read-only (get-referendum (referendum-id uint))
    (ok (map-get? referendums referendum-id))
)

;; Get voter eligibility status
(define-read-only (get-voter-eligibility (referendum-id uint) (voter principal))
    (ok (map-get? voter-eligibility { referendum-id: referendum-id, voter: voter }))
)

;; Get vote record
(define-read-only (get-vote (referendum-id uint) (voter principal))
    (ok (map-get? votes { referendum-id: referendum-id, voter: voter }))
)

;; Get referendum result
(define-read-only (get-referendum-result (referendum-id uint))
    (match (map-get? referendums referendum-id)
        referendum
        (ok {
            passed: (check-unanimous-requirement referendum-id),
            votes-for: (get votes-for referendum),
            votes-against: (get votes-against referendum),
            total-votes: (get total-votes referendum),
            is-active: (get is-active referendum),
            requires-unanimous: (get requires-unanimous referendum)
        })
        ERR-REFERENDUM-NOT-FOUND
    )
)

;; Get current referendum nonce (total referendums created)
(define-read-only (get-referendum-count)
    (ok (var-get referendum-nonce))
)

;; Get oracle address
(define-read-only (get-oracle-address)
    (ok (var-get oracle-address))
)

;; Check if address is eligible to vote
(define-read-only (is-eligible-to-vote (referendum-id uint) (voter principal))
    (ok
        (and
            (is-referendum-active referendum-id)
            (not (has-voted referendum-id voter))
            (match (map-get? voter-eligibility { referendum-id: referendum-id, voter: voter })
                elig-data (and (get is-eligible elig-data) (get verified-by-oracle elig-data))
                true
            )
        )
    )
)

;; Get referendum status summary
(define-read-only (get-referendum-status (referendum-id uint))
    (match (map-get? referendums referendum-id)
        referendum
        (ok {
            is-active: (is-referendum-active referendum-id),
            has-ended: (> stacks-block-height (get end-block referendum)),
            blocks-remaining: (if (<= stacks-block-height (get end-block referendum))
                (- (get end-block referendum) stacks-block-height)
                u0
            ),
            current-result: (check-unanimous-requirement referendum-id)
        })
        ERR-REFERENDUM-NOT-FOUND
    )
)
