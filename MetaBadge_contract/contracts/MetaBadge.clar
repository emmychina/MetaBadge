;; title: MetaBadge
;; version: 1.0.0
;; summary: Dynamic NFT badges that evolve based on user achievements
;; description: Issue NFT badges that track and display user achievements like staking time, DAO votes, etc.

;; traits
;; Define the NFT trait locally
(define-trait nft-trait
  (
    (get-last-token-id () (response uint uint))
    (get-token-uri (uint) (response (optional (string-ascii 256)) uint))
    (get-owner (uint) (response (optional principal) uint))
    (transfer (uint principal principal) (response bool uint))
  )
)

;; token definitions
(define-non-fungible-token meta-badge uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-token-not-found (err u102))
(define-constant err-already-minted (err u103))
(define-constant err-invalid-achievement (err u104))

;; Badge tier thresholds
(define-constant tier-bronze u100)
(define-constant tier-silver u500)
(define-constant tier-gold u1000)
(define-constant tier-platinum u5000)
(define-constant tier-diamond u10000)

;; data vars
(define-data-var last-token-id uint u0)
(define-data-var base-token-uri (string-ascii 256) "https://api.metabadge.io/metadata/")

;; data maps
(define-map badge-owners principal uint)

(define-map badge-achievements
  uint
  {
    staking-time: uint,
    dao-votes: uint,
    total-score: uint,
    tier: (string-ascii 20),
    minted-at: uint
  }
)

(define-map user-stats
  principal
  {
    total-staking-time: uint,
    total-dao-votes: uint,
    last-update: uint
  }
)

;; Badge tier evolution map
(define-map badge-tier uint (string-ascii 20))

;; private functions

(define-private (get-tier-from-score (score uint))
  (if (>= score tier-diamond)
    "diamond"
    (if (>= score tier-platinum)
      "platinum"
      (if (>= score tier-gold)
        "gold"
        (if (>= score tier-silver)
          "silver"
          "bronze"
        )
      )
    )
  )
)

(define-private (calculate-total-score (staking-time uint) (dao-votes uint))
  (+ staking-time (* dao-votes u10))
)

;; read only functions

(define-read-only (get-last-token-id)
  (ok (var-get last-token-id))
)

(define-read-only (get-token-uri (token-id uint))
  (ok (some (concat (var-get base-token-uri) (unwrap-panic (uint-to-ascii token-id)))))
)

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? meta-badge token-id))
)

(define-read-only (get-badge-achievements (token-id uint))
  (ok (map-get? badge-achievements token-id))
)

(define-read-only (get-user-badge-id (user principal))
  (ok (map-get? badge-owners user))
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats user))
)

(define-read-only (get-badge-tier (token-id uint))
  (match (map-get? badge-achievements token-id)
    achievements (ok (some (get tier achievements)))
    (ok none)
  )
)

;; public functions

;; Mint a new badge for a user
(define-public (mint-badge (recipient principal))
  (let
    (
      (token-id (+ (var-get last-token-id) u1))
      (current-stats (default-to
        { total-staking-time: u0, total-dao-votes: u0, last-update: stacks-block-height }
        (map-get? user-stats recipient)
      ))
    )
    ;; Check if user already has a badge
    (asserts! (is-none (map-get? badge-owners recipient)) err-already-minted)

    ;; Mint the NFT
    (try! (nft-mint? meta-badge token-id recipient))

    ;; Calculate initial score
    (let
      (
        (total-score (calculate-total-score
          (get total-staking-time current-stats)
          (get total-dao-votes current-stats)
        ))
        (tier (get-tier-from-score total-score))
      )

      ;; Store badge achievements
      (map-set badge-achievements token-id {
        staking-time: (get total-staking-time current-stats),
        dao-votes: (get total-dao-votes current-stats),
        total-score: total-score,
        tier: tier,
        minted-at: stacks-block-height
      })

      ;; Map user to badge
      (map-set badge-owners recipient token-id)

      ;; Update last token ID
      (var-set last-token-id token-id)

      (ok token-id)
    )
  )
)

;; Update staking time achievement
(define-public (update-staking-time (additional-time uint))
  (let
    (
      (user tx-sender)
      (current-stats (default-to
        { total-staking-time: u0, total-dao-votes: u0, last-update: stacks-block-height }
        (map-get? user-stats user)
      ))
      (badge-id (unwrap! (map-get? badge-owners user) err-token-not-found))
    )

    ;; Update user stats
    (let
      (
        (new-staking-time (+ (get total-staking-time current-stats) additional-time))
        (dao-votes (get total-dao-votes current-stats))
      )

      (map-set user-stats user {
        total-staking-time: new-staking-time,
        total-dao-votes: dao-votes,
        last-update: stacks-block-height
      })

      ;; Update badge achievements
      (try! (evolve-badge badge-id new-staking-time dao-votes))

      (ok true)
    )
  )
)

;; Update DAO votes achievement
(define-public (update-dao-votes (additional-votes uint))
  (let
    (
      (user tx-sender)
      (current-stats (default-to
        { total-staking-time: u0, total-dao-votes: u0, last-update: stacks-block-height }
        (map-get? user-stats user)
      ))
      (badge-id (unwrap! (map-get? badge-owners user) err-token-not-found))
    )

    ;; Update user stats
    (let
      (
        (staking-time (get total-staking-time current-stats))
        (new-dao-votes (+ (get total-dao-votes current-stats) additional-votes))
      )

      (map-set user-stats user {
        total-staking-time: staking-time,
        total-dao-votes: new-dao-votes,
        last-update: stacks-block-height
      })

      ;; Update badge achievements
      (try! (evolve-badge badge-id staking-time new-dao-votes))

      (ok true)
    )
  )
)

;; Evolve badge based on new achievements
(define-private (evolve-badge (badge-id uint) (staking-time uint) (dao-votes uint))
  (let
    (
      (current-achievements (unwrap! (map-get? badge-achievements badge-id) err-token-not-found))
      (new-total-score (calculate-total-score staking-time dao-votes))
      (new-tier (get-tier-from-score new-total-score))
    )

    ;; Update badge achievements
    (map-set badge-achievements badge-id {
      staking-time: staking-time,
      dao-votes: dao-votes,
      total-score: new-total-score,
      tier: new-tier,
      minted-at: (get minted-at current-achievements)
    })

    (ok true)
  )
)

;; Transfer badge (NFT transfer)
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) err-not-token-owner)

    ;; Transfer the NFT
    (try! (nft-transfer? meta-badge token-id sender recipient))

    ;; Update badge ownership mapping
    (map-delete badge-owners sender)
    (map-set badge-owners recipient token-id)

    (ok true)
  )
)

;; Admin function to update base URI
(define-public (set-base-token-uri (new-uri (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set base-token-uri new-uri)
    (ok true)
  )
)

;; Helper function to convert uint to ascii (simplified version)
(define-private (uint-to-ascii (value uint))
  (if (<= value u9)
    (ok (unwrap-panic (element-at "0123456789" value)))
    (ok "id")
  )
)
