;; title: VaultGuard
;; version: 1.0.0
;; summary: Decentralized oracle network for scoring digital asset custody providers
;; description: Assigns high-security reputation tokens based on on-chain proofs

;; traits
;;

;; token definitions
(define-fungible-token reputation-token)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-oracle (err u101))
(define-constant err-provider-exists (err u102))
(define-constant err-provider-not-found (err u103))
(define-constant err-invalid-score (err u104))
(define-constant err-proof-already-submitted (err u105))
(define-constant err-insufficient-proofs (err u106))
(define-constant err-oracle-exists (err u107))
(define-constant err-invalid-proof-type (err u108))

;; Minimum number of oracle validations required
(define-constant min-validations u3)
;; Maximum reputation score
(define-constant max-score u100)
;; Reputation tokens awarded per successful validation
(define-constant tokens-per-validation u10)

;; data vars
(define-data-var oracle-count uint u0)
(define-data-var provider-count uint u0)

;; data maps

;; Registered oracles
(define-map oracles
    principal
    {
        active: bool,
        validations-submitted: uint,
        registered-at: uint
    }
)

;; Custody providers
(define-map custody-providers
    principal
    {
        name: (string-ascii 64),
        reputation-score: uint,
        total-validations: uint,
        registered-at: uint,
        last-updated: uint
    }
)

;; Proof submissions by oracle for a specific provider
(define-map proof-submissions
    { provider: principal, oracle: principal }
    {
        score: uint,
        proof-hash: (buff 32),
        proof-type: (string-ascii 32),
        submitted-at: uint
    }
)

;; Track validation count per provider
(define-map provider-validation-count
    principal
    uint
)

;; Proof types registry
(define-map valid-proof-types
    (string-ascii 32)
    bool
)

;; public functions

;; Initialize default proof types (called once by owner)
(define-public (initialize-proof-types)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set valid-proof-types "security-audit" true)
        (map-set valid-proof-types "insurance-proof" true)
        (map-set valid-proof-types "compliance-cert" true)
        (map-set valid-proof-types "cold-storage-proof" true)
        (map-set valid-proof-types "multisig-proof" true)
        (ok true)
    )
)

;; Register a new oracle
(define-public (register-oracle (oracle-address principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? oracles oracle-address)) err-oracle-exists)
        (map-set oracles oracle-address {
            active: true,
            validations-submitted: u0,
            registered-at: stacks-block-height
        })
        (var-set oracle-count (+ (var-get oracle-count) u1))
        (ok true)
    )
)

;; Deactivate an oracle
(define-public (deactivate-oracle (oracle-address principal))
    (let ((oracle-data (unwrap! (map-get? oracles oracle-address) err-not-oracle)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set oracles oracle-address (merge oracle-data { active: false }))
        (ok true)
    )
)

;; Register a new custody provider
(define-public (register-provider (provider-address principal) (name (string-ascii 64)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? custody-providers provider-address)) err-provider-exists)
        (map-set custody-providers provider-address {
            name: name,
            reputation-score: u0,
            total-validations: u0,
            registered-at: stacks-block-height,
            last-updated: stacks-block-height
        })
        (map-set provider-validation-count provider-address u0)
        (var-set provider-count (+ (var-get provider-count) u1))
        (ok true)
    )
)

;; Submit a proof validation for a custody provider
(define-public (submit-proof
    (provider-address principal)
    (score uint)
    (proof-hash (buff 32))
    (proof-type (string-ascii 32)))
    (let (
        (oracle-data (unwrap! (map-get? oracles tx-sender) err-not-oracle))
        (provider-data (unwrap! (map-get? custody-providers provider-address) err-provider-not-found))
        (current-validations (default-to u0 (map-get? provider-validation-count provider-address)))
    )
        ;; Validate oracle is active
        (asserts! (get active oracle-data) err-not-oracle)
        ;; Validate score is within range
        (asserts! (<= score max-score) err-invalid-score)
        ;; Validate proof type
        (asserts! (default-to false (map-get? valid-proof-types proof-type)) err-invalid-proof-type)
        ;; Check if this oracle already submitted for this provider
        (asserts! (is-none (map-get? proof-submissions { provider: provider-address, oracle: tx-sender })) err-proof-already-submitted)

        ;; Record the proof submission
        (map-set proof-submissions
            { provider: provider-address, oracle: tx-sender }
            {
                score: score,
                proof-hash: proof-hash,
                proof-type: proof-type,
                submitted-at: stacks-block-height
            }
        )

        ;; Update oracle stats
        (map-set oracles tx-sender
            (merge oracle-data { validations-submitted: (+ (get validations-submitted oracle-data) u1) })
        )

        ;; Increment validation count for provider
        (map-set provider-validation-count provider-address (+ current-validations u1))

        ;; Mint reputation tokens to oracle as reward
        (try! (ft-mint? reputation-token tokens-per-validation tx-sender))

        (ok true)
    )
)

;; Finalize reputation score for a provider (requires minimum validations)
(define-public (finalize-reputation (provider-address principal) (final-score uint))
    (let (
        (provider-data (unwrap! (map-get? custody-providers provider-address) err-provider-not-found))
        (validation-count (default-to u0 (map-get? provider-validation-count provider-address)))
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (>= validation-count min-validations) err-insufficient-proofs)
        (asserts! (<= final-score max-score) err-invalid-score)

        ;; Update provider reputation
        (map-set custody-providers provider-address
            (merge provider-data {
                reputation-score: final-score,
                total-validations: validation-count,
                last-updated: stacks-block-height
            })
        )

        ;; Mint reputation tokens to provider based on score
        (try! (ft-mint? reputation-token final-score provider-address))

        (ok true)
    )
)

;; Add a new valid proof type
(define-public (add-proof-type (proof-type (string-ascii 32)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set valid-proof-types proof-type true)
        (ok true)
    )
)

;; Remove a proof type
(define-public (remove-proof-type (proof-type (string-ascii 32)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set valid-proof-types proof-type false)
        (ok true)
    )
)

;; read only functions

;; Get oracle information
(define-read-only (get-oracle (oracle-address principal))
    (map-get? oracles oracle-address)
)

;; Check if address is an active oracle
(define-read-only (is-active-oracle (oracle-address principal))
    (match (map-get? oracles oracle-address)
        oracle-data (get active oracle-data)
        false
    )
)

;; Get custody provider information
(define-read-only (get-provider (provider-address principal))
    (map-get? custody-providers provider-address)
)

;; Get provider reputation score
(define-read-only (get-provider-score (provider-address principal))
    (match (map-get? custody-providers provider-address)
        provider-data (some (get reputation-score provider-data))
        none
    )
)

;; Get proof submission details
(define-read-only (get-proof-submission (provider-address principal) (oracle-address principal))
    (map-get? proof-submissions { provider: provider-address, oracle: oracle-address })
)

;; Get validation count for a provider
(define-read-only (get-validation-count (provider-address principal))
    (default-to u0 (map-get? provider-validation-count provider-address))
)

;; Check if proof type is valid
(define-read-only (is-valid-proof-type (proof-type (string-ascii 32)))
    (default-to false (map-get? valid-proof-types proof-type))
)

;; Get total oracle count
(define-read-only (get-oracle-count)
    (var-get oracle-count)
)

;; Get total provider count
(define-read-only (get-provider-count)
    (var-get provider-count)
)

;; Get reputation token balance
(define-read-only (get-reputation-balance (account principal))
    (ft-get-balance reputation-token account)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    contract-owner
)

;; private functions
;;
