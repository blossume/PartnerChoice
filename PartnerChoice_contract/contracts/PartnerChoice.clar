;; title: PartnerChoice
;; version: 1.0.0
;; summary: Takeover bid coordination and strategic partnership approvals
;; description: Blockchain platform enabling takeover bid coordination and strategic
;;              partnership approvals through time-locked voting and competing proposal mechanisms.

;; ==================== TRAITS ====================

;; ==================== CONSTANTS ====================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-VOTING-NOT-ENDED (err u105))
(define-constant ERR-VOTING-ENDED (err u106))
(define-constant ERR-INVALID-AMOUNT (err u107))
(define-constant ERR-INSUFFICIENT-STAKE (err u108))
(define-constant ERR-LOCK-NOT-EXPIRED (err u109))
(define-constant ERR-NO-STAKE-FOUND (err u110))
(define-constant ERR-PROPOSAL-ALREADY-FINALIZED (err u111))
(define-constant ERR-COMPETING-PROPOSAL-EXISTS (err u112))
(define-constant ERR-INVALID-TITLE (err u113))
(define-constant ERR-INVALID-DESCRIPTION (err u114))

;; Proposal types
(define-constant PROPOSAL-TYPE-TAKEOVER u1)
(define-constant PROPOSAL-TYPE-PARTNERSHIP u2)

;; Proposal status
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-APPROVED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-CANCELLED u4)
(define-constant STATUS-SUPERSEDED u5)

;; Time constants (in blocks)
(define-constant MIN-VOTING-PERIOD u144)     ;; ~1 day at 10 min blocks
(define-constant MAX-VOTING-PERIOD u4320)    ;; ~30 days
(define-constant MIN-LOCK-PERIOD u72)        ;; ~12 hours
(define-constant COMPETING-PROPOSAL-WINDOW u288) ;; ~2 days window for competing proposals

;; Quorum and threshold constants (in basis points, 10000 = 100%)
(define-constant QUORUM-THRESHOLD u3000)     ;; 30% quorum required
(define-constant APPROVAL-THRESHOLD u5001)   ;; >50% for approval

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; ==================== DATA VARIABLES ====================

;; Proposal counter
(define-data-var proposal-counter uint u0)

;; Total staked amount across all proposals
(define-data-var total-staked uint u0)

;; ==================== DATA MAPS ====================

;; Main proposal storage
(define-map proposals
  { proposal-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposal-type: uint,
    target-entity: (optional principal),
    offer-amount: uint,
    status: uint,
    created-at: uint,
    voting-ends-at: uint,
    lock-until: uint,
    votes-for: uint,
    votes-against: uint,
    total-voters: uint,
    parent-proposal-id: (optional uint),
    is-competing: bool,
    finalized: bool
  }
)

;; Track votes per user per proposal
(define-map voter-records
  { proposal-id: uint, voter: principal }
  {
    vote: bool,
    weight: uint,
    voted-at: uint
  }
)

;; User stakes for voting weight
(define-map user-stakes
  { user: principal }
  {
    amount: uint,
    locked-until: uint
  }
)

;; Track competing proposals
(define-map competing-proposals
  { parent-id: uint, competing-id: uint }
  { exists: bool }
)

;; Count of competing proposals per parent
(define-map competing-count
  { parent-id: uint }
  { count: uint }
)

;; ==================== PRIVATE FUNCTIONS ====================

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

;; Get current block height
(define-private (get-current-block)
  stacks-block-height
)

;; Calculate voting weight based on stake
(define-private (calculate-voting-weight (staker principal))
  (match (map-get? user-stakes { user: staker })
    stake-data (get amount stake-data)
    u0
  )
)

;; Check if voting period has ended
(define-private (is-voting-ended (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (>= (get-current-block) (get voting-ends-at proposal))
    true
  )
)

;; Check if proposal is active
(define-private (is-proposal-active (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (is-eq (get status proposal) STATUS-ACTIVE)
    false
  )
)

;; Calculate if quorum is met
(define-private (is-quorum-met (votes-for uint) (votes-against uint) (total-staked-amount uint))
  (if (is-eq total-staked-amount u0)
    false
    (>= (* (+ votes-for votes-against) u10000) (* total-staked-amount QUORUM-THRESHOLD))
  )
)

;; Calculate if proposal passes
(define-private (is-proposal-approved (votes-for uint) (votes-against uint))
  (let ((total-votes (+ votes-for votes-against)))
    (if (is-eq total-votes u0)
      false
      (>= (* votes-for u10000) (* total-votes APPROVAL-THRESHOLD))
    )
  )
)

;; ==================== PUBLIC FUNCTIONS ====================

;; Stake tokens to gain voting power
(define-public (stake-tokens (amount uint) (lock-blocks uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= lock-blocks MIN-LOCK-PERIOD) ERR-INVALID-AMOUNT)

    (let (
      (current-stake (default-to { amount: u0, locked-until: u0 }
                       (map-get? user-stakes { user: tx-sender })))
      (new-lock-until (+ (get-current-block) lock-blocks))
      (new-amount (+ (get amount current-stake) amount))
    )
      ;; Transfer STX to contract
      (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

      ;; Update user stake
      (map-set user-stakes
        { user: tx-sender }
        {
          amount: new-amount,
          locked-until: (if (> new-lock-until (get locked-until current-stake))
                          new-lock-until
                          (get locked-until current-stake))
        }
      )

      ;; Update total staked
      (var-set total-staked (+ (var-get total-staked) amount))

      (ok { staked: new-amount, locked-until: new-lock-until })
    )
  )
)

;; Unstake tokens after lock period
(define-public (unstake-tokens (amount uint))
  (let (
    (stake-data (unwrap! (map-get? user-stakes { user: tx-sender }) ERR-NO-STAKE-FOUND))
  )
    (asserts! (>= (get-current-block) (get locked-until stake-data)) ERR-LOCK-NOT-EXPIRED)
    (asserts! (<= amount (get amount stake-data)) ERR-INSUFFICIENT-STAKE)

    ;; Transfer STX back to user
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))

    ;; Update stake
    (if (is-eq amount (get amount stake-data))
      (map-delete user-stakes { user: tx-sender })
      (map-set user-stakes
        { user: tx-sender }
        {
          amount: (- (get amount stake-data) amount),
          locked-until: (get locked-until stake-data)
        }
      )
    )

    ;; Update total staked
    (var-set total-staked (- (var-get total-staked) amount))

    (ok amount)
  )
)

;; Create a new proposal (takeover bid or partnership)
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (proposal-type uint)
  (target-entity (optional principal))
  (offer-amount uint)
  (voting-period uint))

  (let (
    (proposal-id (+ (var-get proposal-counter) u1))
    (creator-stake (calculate-voting-weight tx-sender))
  )
    ;; Validations
    (asserts! (> (len title) u0) ERR-INVALID-TITLE)
    (asserts! (> (len description) u0) ERR-INVALID-DESCRIPTION)
    (asserts! (> creator-stake u0) ERR-INSUFFICIENT-STAKE)
    (asserts! (and (>= voting-period MIN-VOTING-PERIOD) (<= voting-period MAX-VOTING-PERIOD)) ERR-INVALID-AMOUNT)
    (asserts! (or (is-eq proposal-type PROPOSAL-TYPE-TAKEOVER)
                  (is-eq proposal-type PROPOSAL-TYPE-PARTNERSHIP)) ERR-INVALID-AMOUNT)

    ;; Create proposal
    (map-set proposals
      { proposal-id: proposal-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        proposal-type: proposal-type,
        target-entity: target-entity,
        offer-amount: offer-amount,
        status: STATUS-ACTIVE,
        created-at: (get-current-block),
        voting-ends-at: (+ (get-current-block) voting-period),
        lock-until: (+ (get-current-block) voting-period MIN-LOCK-PERIOD),
        votes-for: u0,
        votes-against: u0,
        total-voters: u0,
        parent-proposal-id: none,
        is-competing: false,
        finalized: false
      }
    )

    ;; Increment counter
    (var-set proposal-counter proposal-id)

    (ok proposal-id)
  )
)

;; Create a competing proposal (counter-offer)
(define-public (create-competing-proposal
  (parent-proposal-id uint)
  (title (string-ascii 100))
  (description (string-ascii 500))
  (offer-amount uint))

  (let (
    (parent-proposal (unwrap! (map-get? proposals { proposal-id: parent-proposal-id }) ERR-PROPOSAL-NOT-FOUND))
    (proposal-id (+ (var-get proposal-counter) u1))
    (creator-stake (calculate-voting-weight tx-sender))
    (current-count (default-to { count: u0 } (map-get? competing-count { parent-id: parent-proposal-id })))
  )
    ;; Validations
    (asserts! (> (len title) u0) ERR-INVALID-TITLE)
    (asserts! (> (len description) u0) ERR-INVALID-DESCRIPTION)
    (asserts! (> creator-stake u0) ERR-INSUFFICIENT-STAKE)
    (asserts! (is-eq (get status parent-proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (not (get is-competing parent-proposal)) ERR-COMPETING-PROPOSAL-EXISTS)
    (asserts! (<= (get-current-block) (+ (get created-at parent-proposal) COMPETING-PROPOSAL-WINDOW)) ERR-PROPOSAL-EXPIRED)
    (asserts! (> offer-amount (get offer-amount parent-proposal)) ERR-INVALID-AMOUNT)

    ;; Create competing proposal with same end time as parent
    (map-set proposals
      { proposal-id: proposal-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        proposal-type: (get proposal-type parent-proposal),
        target-entity: (get target-entity parent-proposal),
        offer-amount: offer-amount,
        status: STATUS-ACTIVE,
        created-at: (get-current-block),
        voting-ends-at: (get voting-ends-at parent-proposal),
        lock-until: (get lock-until parent-proposal),
        votes-for: u0,
        votes-against: u0,
        total-voters: u0,
        parent-proposal-id: (some parent-proposal-id),
        is-competing: true,
        finalized: false
      }
    )

    ;; Track competing relationship
    (map-set competing-proposals
      { parent-id: parent-proposal-id, competing-id: proposal-id }
      { exists: true }
    )

    ;; Update competing count
    (map-set competing-count
      { parent-id: parent-proposal-id }
      { count: (+ (get count current-count) u1) }
    )

    ;; Increment counter
    (var-set proposal-counter proposal-id)

    (ok proposal-id)
  )
)

;; Cast vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
  (let (
    (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
    (voter-weight (calculate-voting-weight tx-sender))
  )
    ;; Validations
    (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (< (get-current-block) (get voting-ends-at proposal)) ERR-VOTING-ENDED)
    (asserts! (> voter-weight u0) ERR-INSUFFICIENT-STAKE)
    (asserts! (is-none (map-get? voter-records { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)

    ;; Record vote
    (map-set voter-records
      { proposal-id: proposal-id, voter: tx-sender }
      {
        vote: vote-for,
        weight: voter-weight,
        voted-at: (get-current-block)
      }
    )

    ;; Update proposal vote counts
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        votes-for: (if vote-for
                     (+ (get votes-for proposal) voter-weight)
                     (get votes-for proposal)),
        votes-against: (if vote-for
                         (get votes-against proposal)
                         (+ (get votes-against proposal) voter-weight)),
        total-voters: (+ (get total-voters proposal) u1)
      })
    )

    (ok { proposal-id: proposal-id, vote: vote-for, weight: voter-weight })
  )
)

;; Finalize proposal after voting period
(define-public (finalize-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
    (current-total-staked (var-get total-staked))
  )
    ;; Validations
    (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (>= (get-current-block) (get voting-ends-at proposal)) ERR-VOTING-NOT-ENDED)
    (asserts! (not (get finalized proposal)) ERR-PROPOSAL-ALREADY-FINALIZED)

    (let (
      (votes-for (get votes-for proposal))
      (votes-against (get votes-against proposal))
      (quorum-met (is-quorum-met votes-for votes-against current-total-staked))
      (approved (and quorum-met (is-proposal-approved votes-for votes-against)))
      (new-status (if approved STATUS-APPROVED STATUS-REJECTED))
    )
      ;; Update proposal status
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal {
          status: new-status,
          finalized: true
        })
      )

      (ok {
        proposal-id: proposal-id,
        status: new-status,
        quorum-met: quorum-met,
        votes-for: votes-for,
        votes-against: votes-against
      })
    )
  )
)

;; Cancel proposal (only creator or contract owner)
(define-public (cancel-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
  )
    ;; Validations
    (asserts! (or (is-eq tx-sender (get creator proposal)) (is-contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (not (get finalized proposal)) ERR-PROPOSAL-ALREADY-FINALIZED)

    ;; Update status
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        status: STATUS-CANCELLED,
        finalized: true
      })
    )

    (ok proposal-id)
  )
)

;; ==================== READ-ONLY FUNCTIONS ====================

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get user's vote on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? voter-records { proposal-id: proposal-id, voter: voter })
)

;; Get user stake info
(define-read-only (get-user-stake (user principal))
  (map-get? user-stakes { user: user })
)

;; Get voting power for user
(define-read-only (get-voting-power (user principal))
  (calculate-voting-weight user)
)

;; Get total staked amount
(define-read-only (get-total-staked)
  (var-get total-staked)
)

;; Get proposal count
(define-read-only (get-proposal-count)
  (var-get proposal-counter)
)

;; Check if user has voted on proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? voter-records { proposal-id: proposal-id, voter: voter }))
)

;; Get proposal status
(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (some (get status proposal))
    none
  )
)

;; Check if voting is still open
(define-read-only (is-voting-open (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (and (is-eq (get status proposal) STATUS-ACTIVE)
                  (< stacks-block-height (get voting-ends-at proposal)))
    false
  )
)

;; Get time remaining for voting (in blocks)
(define-read-only (get-voting-time-remaining (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (let ((ends-at (get voting-ends-at proposal)))
               (if (> ends-at stacks-block-height)
                 (some (- ends-at stacks-block-height))
                 (some u0)))
    none
  )
)

;; Check if proposal is a competing proposal
(define-read-only (is-competing-proposal (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (get is-competing proposal)
    false
  )
)

;; Get competing proposals count for a parent proposal
(define-read-only (get-competing-count (parent-id uint))
  (default-to { count: u0 } (map-get? competing-count { parent-id: parent-id }))
)

;; Calculate current approval percentage (in basis points)
(define-read-only (get-approval-percentage (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (let ((total-votes (+ (get votes-for proposal) (get votes-against proposal))))
               (if (> total-votes u0)
                 (some (/ (* (get votes-for proposal) u10000) total-votes))
                 (some u0)))
    none
  )
)

;; Check if quorum would be met with current votes
(define-read-only (check-quorum-status (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (is-quorum-met
               (get votes-for proposal)
               (get votes-against proposal)
               (var-get total-staked))
    false
  )
)
