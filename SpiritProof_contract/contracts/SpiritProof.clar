;; title: SpiritProof
;; version: 1.0.0
;; summary: NFT-based authentication system for alcoholic beverage batches
;; description: Mints NFTs for alcoholic beverage batches, securing on-chain
;;              authentication and providing a derivative for age verification compliance.

;; traits
;; Implements SIP-009 NFT standard interface
;; For mainnet deployment, uncomment: (impl-trait 'SP2PABAF9FTAJYNFZH93XENAJ8FVY99RRM50D2JG9.nft-trait.nft-trait)

;; token definitions
(define-non-fungible-token spirit-batch uint)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-BATCH-NOT-FOUND (err u101))
(define-constant ERR-BATCH-ALREADY-EXISTS (err u102))
(define-constant ERR-AGE-NOT-VERIFIED (err u103))
(define-constant ERR-INVALID-BATCH-DATA (err u104))
(define-constant ERR-TRANSFER-FAILED (err u105))
(define-constant ERR-NOT-BATCH-OWNER (err u106))
(define-constant ERR-VERIFIER-NOT-AUTHORIZED (err u107))

;; Minimum legal drinking age (in years) - configurable per jurisdiction
(define-constant MIN-LEGAL-AGE u21)

;; data vars
(define-data-var last-batch-id uint u0)
(define-data-var contract-paused bool false)

;; data maps

;; Stores batch metadata
(define-map batch-data
    uint
    {
        producer: principal,
        product-name: (string-ascii 64),
        batch-number: (string-ascii 32),
        production-date: uint,
        alcohol-percentage: uint,
        volume-liters: uint,
        is-authenticated: bool,
        created-at: uint
    }
)

;; Tracks authorized producers who can mint batches
(define-map authorized-producers principal bool)

;; Tracks authorized age verifiers (e.g., retailers, distributors)
(define-map authorized-verifiers principal bool)

;; Age verification records - links a principal to their verification status
(define-map age-verifications
    principal
    {
        is-verified: bool,
        verified-by: principal,
        verified-at: uint,
        birth-year: uint
    }
)

;; Tracks batch transfer history for compliance
(define-map batch-custody-chain
    { batch-id: uint, transfer-index: uint }
    {
        from: principal,
        to: principal,
        transferred-at: uint,
        verified-age: bool
    }
)

;; Tracks number of transfers per batch
(define-map batch-transfer-count uint uint)

;; ---------------------------------------------------------
;; SIP-009 NFT Trait Functions
;; ---------------------------------------------------------

;; Get the last minted token ID
(define-read-only (get-last-token-id)
    (ok (var-get last-batch-id))
)

;; Get the token URI (metadata location)
(define-read-only (get-token-uri (batch-id uint))
    (ok (some (concat "https://spiritproof.io/api/batch/" (int-to-ascii batch-id))))
)

;; Get the owner of a specific batch NFT
(define-read-only (get-owner (batch-id uint))
    (ok (nft-get-owner? spirit-batch batch-id))
)

;; Transfer a batch NFT - requires age verification for recipient
(define-public (transfer (batch-id uint) (sender principal) (recipient principal))
    (begin
        ;; Verify sender is the actual caller
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        ;; Verify recipient has age verification
        (asserts! (is-age-verified recipient) ERR-AGE-NOT-VERIFIED)
        ;; Perform the transfer
        (try! (nft-transfer? spirit-batch batch-id sender recipient))
        ;; Record the transfer in custody chain
        (record-transfer batch-id sender recipient)
    )
)

;; ---------------------------------------------------------
;; Admin Functions
;; ---------------------------------------------------------

;; Add an authorized producer
(define-public (add-producer (producer principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-producers producer true))
    )
)

;; Remove an authorized producer
(define-public (remove-producer (producer principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-producers producer false))
    )
)

;; Add an authorized age verifier
(define-public (add-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-verifiers verifier true))
    )
)

;; Remove an authorized age verifier
(define-public (remove-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-verifiers verifier false))
    )
)

;; Pause/unpause contract
(define-public (set-contract-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (var-set contract-paused paused))
    )
)

;; ---------------------------------------------------------
;; Producer Functions
;; ---------------------------------------------------------

;; Mint a new batch NFT
(define-public (mint-batch
    (product-name (string-ascii 64))
    (batch-number (string-ascii 32))
    (production-date uint)
    (alcohol-percentage uint)
    (volume-liters uint))
    (let
        (
            (new-batch-id (+ (var-get last-batch-id) u1))
        )
        ;; Verify caller is an authorized producer
        (asserts! (is-authorized-producer tx-sender) ERR-NOT-AUTHORIZED)
        ;; Verify contract is not paused
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
        ;; Validate input data
        (asserts! (> (len product-name) u0) ERR-INVALID-BATCH-DATA)
        (asserts! (> (len batch-number) u0) ERR-INVALID-BATCH-DATA)
        (asserts! (<= alcohol-percentage u100) ERR-INVALID-BATCH-DATA)

        ;; Mint the NFT
        (try! (nft-mint? spirit-batch new-batch-id tx-sender))

        ;; Store batch metadata
        (map-set batch-data new-batch-id {
            producer: tx-sender,
            product-name: product-name,
            batch-number: batch-number,
            production-date: production-date,
            alcohol-percentage: alcohol-percentage,
            volume-liters: volume-liters,
            is-authenticated: true,
            created-at: stacks-block-height
        })

        ;; Initialize transfer count
        (map-set batch-transfer-count new-batch-id u0)

        ;; Update last batch ID
        (var-set last-batch-id new-batch-id)

        (ok new-batch-id)
    )
)

;; ---------------------------------------------------------
;; Age Verification Functions
;; ---------------------------------------------------------

;; Verify a user's age (called by authorized verifiers)
(define-public (verify-age (user principal) (birth-year uint))
    (let
        (
            (current-year (get-current-year))
            (age (- current-year birth-year))
        )
        ;; Verify caller is an authorized verifier
        (asserts! (is-authorized-verifier tx-sender) ERR-VERIFIER-NOT-AUTHORIZED)
        ;; Verify the user meets minimum age requirement
        (asserts! (>= age MIN-LEGAL-AGE) ERR-AGE-NOT-VERIFIED)

        ;; Record the verification
        (ok (map-set age-verifications user {
            is-verified: true,
            verified-by: tx-sender,
            verified-at: stacks-block-height,
            birth-year: birth-year
        }))
    )
)

;; Revoke age verification (called by authorized verifiers or admin)
(define-public (revoke-age-verification (user principal))
    (begin
        (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized-verifier tx-sender)) ERR-NOT-AUTHORIZED)
        (ok (map-delete age-verifications user))
    )
)

;; ---------------------------------------------------------
;; Read-Only Functions
;; ---------------------------------------------------------

;; Check if a principal is an authorized producer
(define-read-only (is-authorized-producer (producer principal))
    (default-to false (map-get? authorized-producers producer))
)

;; Check if a principal is an authorized verifier
(define-read-only (is-authorized-verifier (verifier principal))
    (default-to false (map-get? authorized-verifiers verifier))
)

;; Check if a user has verified age
(define-read-only (is-age-verified (user principal))
    (match (map-get? age-verifications user)
        verification (get is-verified verification)
        false
    )
)

;; Get age verification details for a user
(define-read-only (get-age-verification (user principal))
    (map-get? age-verifications user)
)

;; Get batch data
(define-read-only (get-batch-data (batch-id uint))
    (map-get? batch-data batch-id)
)

;; Verify batch authenticity
(define-read-only (verify-batch-authenticity (batch-id uint))
    (match (map-get? batch-data batch-id)
        batch-info (ok {
            is-authentic: (get is-authenticated batch-info),
            producer: (get producer batch-info),
            product-name: (get product-name batch-info),
            batch-number: (get batch-number batch-info)
        })
        ERR-BATCH-NOT-FOUND
    )
)

;; Get batch transfer count
(define-read-only (get-batch-transfer-count (batch-id uint))
    (default-to u0 (map-get? batch-transfer-count batch-id))
)

;; Get specific transfer record from custody chain
(define-read-only (get-transfer-record (batch-id uint) (transfer-index uint))
    (map-get? batch-custody-chain { batch-id: batch-id, transfer-index: transfer-index })
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
    (var-get contract-paused)
)

;; Get the contract owner
(define-read-only (get-contract-owner)
    CONTRACT-OWNER
)

;; ---------------------------------------------------------
;; Private Functions
;; ---------------------------------------------------------

;; Record a transfer in the custody chain
(define-private (record-transfer (batch-id uint) (from principal) (to principal))
    (let
        (
            (current-count (get-batch-transfer-count batch-id))
        )
        ;; Record the transfer
        (map-set batch-custody-chain
            { batch-id: batch-id, transfer-index: current-count }
            {
                from: from,
                to: to,
                transferred-at: stacks-block-height,
                verified-age: (is-age-verified to)
            }
        )
        ;; Increment transfer count
        (ok (map-set batch-transfer-count batch-id (+ current-count u1)))
    )
)

;; Helper to estimate current year from block height
;; Note: This is an approximation. In production, use an oracle for accurate dates.
;; Assumes ~144 blocks per day on Stacks, started around 2021
(define-private (get-current-year)
    (+ u2021 (/ (/ stacks-block-height u144) u365))
)
