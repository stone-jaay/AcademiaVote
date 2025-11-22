;; title: AcademiaVote
;; version: 1.0.0
;; summary: DAO-native governance protocol for university governance and student organization decisions
;; description: Features role-based voting and multi-tiered approval workflows for academic institutions

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VOTED (err u102))
(define-constant ERR-PROPOSAL-EXPIRED (err u103))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u104))
(define-constant ERR-INVALID-ROLE (err u105))
(define-constant ERR-ALREADY-HAS-ROLE (err u106))
(define-constant ERR-INSUFFICIENT-APPROVALS (err u107))
(define-constant ERR-TIER-NOT-COMPLETED (err u108))
(define-constant ERR-INVALID-TIER (err u109))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Role definitions
(define-constant ROLE-STUDENT u1)
(define-constant ROLE-FACULTY u2)
(define-constant ROLE-ADMIN u3)
(define-constant ROLE-BOARD u4)

;; Proposal tiers
(define-constant TIER-STUDENT u1)
(define-constant TIER-FACULTY u2)
(define-constant TIER-ADMIN u3)
(define-constant TIER-BOARD u4)

;; Voting parameters
(define-constant PROPOSAL-DURATION u1440) ;; blocks (~10 days)

;; Data variables
(define-data-var proposal-count uint u0)

;; Data maps

;; Member roles - members can have multiple roles
(define-map member-roles
    { member: principal, role: uint }
    { active: bool }
)

;; Proposal structure
(define-map proposals
    { proposal-id: uint }
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        start-block: uint,
        end-block: uint,
        current-tier: uint,
        max-tier: uint,
        executed: bool,
        cancelled: bool
    }
)

;; Votes per tier
(define-map tier-votes
    { proposal-id: uint, tier: uint }
    {
        votes-for: uint,
        votes-against: uint,
        votes-abstain: uint,
        required-approvals: uint,
        tier-completed: bool
    }
)

;; Individual votes
(define-map votes
    { proposal-id: uint, tier: uint, voter: principal }
    { vote: (string-ascii 10) }
)

;; Tier approval thresholds (percentage * 100, e.g., 6000 = 60%)
(define-map tier-thresholds
    { tier: uint }
    { threshold: uint, quorum: uint }
)

;; Read-only functions

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-tier-votes (proposal-id uint) (tier uint))
    (map-get? tier-votes { proposal-id: proposal-id, tier: tier })
)

(define-read-only (get-vote (proposal-id uint) (tier uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, tier: tier, voter: voter })
)

(define-read-only (has-role (member principal) (role uint))
    (default-to false
        (get active (map-get? member-roles { member: member, role: role }))
    )
)

(define-read-only (get-proposal-count)
    (var-get proposal-count)
)

(define-read-only (get-tier-threshold (tier uint))
    (map-get? tier-thresholds { tier: tier })
)

(define-read-only (is-proposal-active-at-height (proposal-id uint) (height uint))
    (match (get-proposal proposal-id)
        proposal
            (and
                (>= height (get start-block proposal))
                (<= height (get end-block proposal))
                (not (get executed proposal))
                (not (get cancelled proposal))
            )
        false
    )
)

(define-read-only (can-advance-tier (proposal-id uint))
    (match (get-proposal proposal-id)
        proposal
            (let
                (
                    (current-tier (get current-tier proposal))
                    (tier-vote-data (unwrap! (get-tier-votes proposal-id current-tier) false))
                )
                (get tier-completed tier-vote-data)
            )
        false
    )
)

;; Private functions

(define-private (calculate-approval-percentage (votes-for uint) (total-votes uint))
    (if (is-eq total-votes u0)
        u0
        (/ (* votes-for u10000) total-votes)
    )
)

(define-private (check-tier-completion (proposal-id uint) (tier uint))
    (let
        (
            (tier-vote-data (unwrap! (get-tier-votes proposal-id tier) false))
            (threshold-data (unwrap! (get-tier-threshold tier) false))
            (total-votes (+ (+ (get votes-for tier-vote-data) (get votes-against tier-vote-data)) (get votes-abstain tier-vote-data)))
            (approval-pct (calculate-approval-percentage (get votes-for tier-vote-data) total-votes))
        )
        (and
            (>= approval-pct (get threshold threshold-data))
            (>= total-votes (get quorum threshold-data))
        )
    )
)

;; Public functions

;; Initialize tier thresholds (only contract owner)
(define-public (initialize-thresholds)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        ;; Student tier: 50% approval, 10 votes quorum
        (map-set tier-thresholds
            { tier: TIER-STUDENT }
            { threshold: u5000, quorum: u10 }
        )

        ;; Faculty tier: 60% approval, 5 votes quorum
        (map-set tier-thresholds
            { tier: TIER-FACULTY }
            { threshold: u6000, quorum: u5 }
        )

        ;; Admin tier: 70% approval, 3 votes quorum
        (map-set tier-thresholds
            { tier: TIER-ADMIN }
            { threshold: u7000, quorum: u3 }
        )

        ;; Board tier: 75% approval, 3 votes quorum
        (map-set tier-thresholds
            { tier: TIER-BOARD }
            { threshold: u7500, quorum: u3 }
        )

        (ok true)
    )
)

;; Grant role to a member
(define-public (grant-role (member principal) (role uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= role ROLE-STUDENT) (<= role ROLE-BOARD)) ERR-INVALID-ROLE)

        (ok (map-set member-roles
            { member: member, role: role }
            { active: true }
        ))
    )
)

;; Revoke role from a member
(define-public (revoke-role (member principal) (role uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        (ok (map-set member-roles
            { member: member, role: role }
            { active: false }
        ))
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-utf8 500))
    (max-tier uint)
)
    (let
        (
            (new-proposal-id (+ (var-get proposal-count) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height PROPOSAL-DURATION))
        )
        ;; Verify proposer has at least student role
        (asserts! (has-role tx-sender ROLE-STUDENT) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= max-tier TIER-STUDENT) (<= max-tier TIER-BOARD)) ERR-INVALID-TIER)

        ;; Create proposal
        (map-set proposals
            { proposal-id: new-proposal-id }
            {
                proposer: tx-sender,
                title: title,
                description: description,
                start-block: start-block,
                end-block: end-block,
                current-tier: TIER-STUDENT,
                max-tier: max-tier,
                executed: false,
                cancelled: false
            }
        )

        ;; Initialize tier 1 voting
        (map-set tier-votes
            { proposal-id: new-proposal-id, tier: TIER-STUDENT }
            {
                votes-for: u0,
                votes-against: u0,
                votes-abstain: u0,
                required-approvals: u10,
                tier-completed: false
            }
        )

        ;; Update proposal count
        (var-set proposal-count new-proposal-id)

        (ok new-proposal-id)
    )
)

;; Cast vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-choice (string-ascii 10)))
    (let
        (
            (proposal (unwrap! (get-proposal proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (current-tier (get current-tier proposal))
            (tier-role current-tier)
        )
        ;; Verify proposal is active
        (asserts! (is-proposal-active-at-height proposal-id stacks-block-height) ERR-PROPOSAL-NOT-ACTIVE)

        ;; Verify voter has role for current tier
        (asserts! (has-role tx-sender tier-role) ERR-NOT-AUTHORIZED)

        ;; Verify hasn't voted in this tier yet
        (asserts! (is-none (get-vote proposal-id current-tier tx-sender)) ERR-ALREADY-VOTED)

        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, tier: current-tier, voter: tx-sender }
            { vote: vote-choice }
        )

        ;; Update tier vote counts
        (let
            (
                (tier-vote-data (unwrap! (get-tier-votes proposal-id current-tier) ERR-PROPOSAL-NOT-FOUND))
                (new-votes-for (if (is-eq vote-choice "for") (+ (get votes-for tier-vote-data) u1) (get votes-for tier-vote-data)))
                (new-votes-against (if (is-eq vote-choice "against") (+ (get votes-against tier-vote-data) u1) (get votes-against tier-vote-data)))
                (new-votes-abstain (if (is-eq vote-choice "abstain") (+ (get votes-abstain tier-vote-data) u1) (get votes-abstain tier-vote-data)))
            )
            (map-set tier-votes
                { proposal-id: proposal-id, tier: current-tier }
                {
                    votes-for: new-votes-for,
                    votes-against: new-votes-against,
                    votes-abstain: new-votes-abstain,
                    required-approvals: (get required-approvals tier-vote-data),
                    tier-completed: (check-tier-completion proposal-id current-tier)
                }
            )

            (ok true)
        )
    )
)

;; Advance proposal to next tier
(define-public (advance-to-next-tier (proposal-id uint))
    (let
        (
            (proposal (unwrap! (get-proposal proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (current-tier (get current-tier proposal))
            (next-tier (+ current-tier u1))
        )
        ;; Verify current tier is completed
        (asserts! (can-advance-tier proposal-id) ERR-TIER-NOT-COMPLETED)

        ;; Verify not at max tier yet
        (asserts! (< current-tier (get max-tier proposal)) ERR-INVALID-TIER)

        ;; Update proposal tier
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { current-tier: next-tier })
        )

        ;; Initialize next tier voting
        (map-set tier-votes
            { proposal-id: proposal-id, tier: next-tier }
            {
                votes-for: u0,
                votes-against: u0,
                votes-abstain: u0,
                required-approvals: u5,
                tier-completed: false
            }
        )

        (ok next-tier)
    )
)

;; Execute proposal (after all tiers completed)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (get-proposal proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (current-tier (get current-tier proposal))
            (max-tier (get max-tier proposal))
        )
        ;; Verify all tiers completed
        (asserts! (is-eq current-tier max-tier) ERR-TIER-NOT-COMPLETED)
        (asserts! (can-advance-tier proposal-id) ERR-TIER-NOT-COMPLETED)

        ;; Verify not already executed
        (asserts! (not (get executed proposal)) ERR-PROPOSAL-NOT-ACTIVE)

        ;; Mark as executed
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { executed: true })
        )

        (ok true)
    )
)

;; Cancel proposal (only proposer or contract owner)
(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (get-proposal proposal-id) ERR-PROPOSAL-NOT-FOUND))
        )
        (asserts!
            (or
                (is-eq tx-sender (get proposer proposal))
                (is-eq tx-sender CONTRACT-OWNER)
            )
            ERR-NOT-AUTHORIZED
        )

        (ok (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { cancelled: true })
        ))
    )
)
