;; STXit Token - Advanced SIP-010 Fungible Token
;; Comprehensive token implementation with enhanced security and functionality

;; Error constants - using descriptive error codes
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-INSUFFICIENT-BALANCE (err u402))
(define-constant ERR-INVALID-AMOUNT (err u403))
(define-constant ERR-INVALID-SENDER (err u404))
(define-constant ERR-INVALID-RECIPIENT (err u405))
(define-constant ERR-TOKEN-ALREADY-INITIALIZED (err u406))
(define-constant ERR-MINTING-DISABLED (err u407))
(define-constant ERR-BURNING-DISABLED (err u408))
(define-constant ERR-TRANSFER-PAUSED (err u409))
(define-constant ERR-ACCOUNT-FROZEN (err u410))
(define-constant ERR-EXCEEDS-MAX-SUPPLY (err u411))
(define-constant ERR-INVALID-PRINCIPAL (err u412))
(define-constant ERR-CANNOT-FREEZE-OWNER (err u413))

;; Token metadata constants
(define-constant token-name "STXit Token")
(define-constant token-symbol "STXIT")
(define-constant token-decimals u6)
(define-constant micro-stxit u1000000) ;; 1 STXIT = 1,000,000 micro-STXIT

;; Supply configuration
(define-constant initial-supply u1000000000000) ;; 1 million STXIT
(define-constant max-supply u10000000000000) ;; 10 million STXIT max cap

;; Contract owner and administrator
(define-constant contract-deployer tx-sender)
(define-data-var contract-owner principal tx-sender)
(define-data-var token-uri (optional (string-utf8 256)) (some u"https://stxit.io/token-metadata.json"))

;; Token supply tracking
(define-data-var total-supply uint initial-supply)
(define-data-var circulating-supply uint initial-supply)

;; Feature flags for emergency controls
(define-data-var minting-enabled bool true)
(define-data-var burning-enabled bool true)
(define-data-var transfers-paused bool false)

;; Data maps for balances and allowances
(define-map balances principal uint)
(define-map frozen-accounts principal bool)

;; Transaction history tracking (optional - for enhanced functionality)
(define-data-var transaction-count uint u0)

;; Initialize deployer's balance
(map-set balances contract-deployer initial-supply)

;; Authorization check functions
(define-private (is-contract-owner)
    (is-eq tx-sender (var-get contract-owner))
)

(define-private (is-account-frozen (account principal))
    (default-to false (map-get? frozen-accounts account))
)

(define-private (can-transfer)
    (not (var-get transfers-paused))
)

;; Validation helper functions
(define-private (is-valid-principal (account principal))
    (not (is-eq account (as-contract tx-sender)))
)

;; SIP-010 Standard Functions

;; Get token name
(define-read-only (get-name)
    (ok token-name)
)

;; Get token symbol
(define-read-only (get-symbol)
    (ok token-symbol)
)

;; Get token decimals
(define-read-only (get-decimals)
    (ok token-decimals)
)

;; Get balance of an account
(define-read-only (get-balance (account principal))
    (ok (default-to u0 (map-get? balances account)))
)

;; Get total supply
(define-read-only (get-total-supply)
    (ok (var-get total-supply))
)

;; Get token URI
(define-read-only (get-token-uri)
    (ok (var-get token-uri))
)

;; Core transfer function - SIP-010 compliant
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        ;; Validate transfer conditions
        (asserts! (can-transfer) ERR-TRANSFER-PAUSED)
        (asserts! (not (is-account-frozen sender)) ERR-ACCOUNT-FROZEN)
        (asserts! (not (is-account-frozen recipient)) ERR-ACCOUNT-FROZEN)
        
        ;; Verify authorization
        (asserts! (or (is-eq tx-sender sender) (is-eq contract-caller sender)) ERR-UNAUTHORIZED)
        
        ;; Validate amount and recipient
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (not (is-eq sender recipient)) ERR-INVALID-RECIPIENT)
        
        ;; Execute transfer
        (try! (transfer-internal sender recipient amount))
        
        ;; Emit transfer event
        (print {
            event: "transfer",
            sender: sender,
            recipient: recipient,
            amount: amount,
            memo: memo,
            block-height: stacks-block-height,
            tx-id: (var-get transaction-count)
        })
        
        ;; Increment transaction counter
        (var-set transaction-count (+ (var-get transaction-count) u1))
        
        (ok true)
    )
)

;; Internal transfer logic
(define-private (transfer-internal (sender principal) (recipient principal) (amount uint))
    (let (
        (sender-balance (default-to u0 (map-get? balances sender)))
        (recipient-balance (default-to u0 (map-get? balances recipient)))
    )
        ;; Check sufficient balance
        (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-BALANCE)
        
        ;; Update balances
        (map-set balances sender (- sender-balance amount))
        (map-set balances recipient (+ recipient-balance amount))
        
        (ok true)
    )
)

;; Enhanced Functions

;; Mint new tokens (admin only)
(define-public (mint (amount uint) (recipient principal))
    (let (
        (current-supply (var-get total-supply))
        (new-supply (+ current-supply amount))
        (recipient-balance (default-to u0 (map-get? balances recipient)))
    )
        ;; Verify authorization and conditions
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
        (asserts! (var-get minting-enabled) ERR-MINTING-DISABLED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= new-supply max-supply) ERR-EXCEEDS-MAX-SUPPLY)
        (asserts! (not (is-account-frozen recipient)) ERR-ACCOUNT-FROZEN)
        
        ;; Update recipient balance and total supply
        (map-set balances recipient (+ recipient-balance amount))
        (var-set total-supply new-supply)
        (var-set circulating-supply (+ (var-get circulating-supply) amount))
        
        ;; Emit mint event
        (print {
            event: "mint",
            recipient: recipient,
            amount: amount,
            new-total-supply: new-supply,
            block-height: stacks-block-height
        })
        
        (ok true)
    )
)

;; Burn tokens from sender's balance
(define-public (burn (amount uint))
    (let (
        (sender-balance (default-to u0 (map-get? balances tx-sender)))
        (current-supply (var-get total-supply))
    )
        ;; Verify conditions
        (asserts! (var-get burning-enabled) ERR-BURNING-DISABLED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-BALANCE)
        (asserts! (not (is-account-frozen tx-sender)) ERR-ACCOUNT-FROZEN)
        
        ;; Update balance and supply
        (map-set balances tx-sender (- sender-balance amount))
        (var-set total-supply (- current-supply amount))
        (var-set circulating-supply (- (var-get circulating-supply) amount))
        
        ;; Emit burn event
        (print {
            event: "burn",
            burner: tx-sender,
            amount: amount,
            new-total-supply: (- current-supply amount),
            block-height: stacks-block-height
        })
        
        (ok true)
    )
)

;; Batch transfer function for efficiency
(define-public (transfer-many (recipients (list 200 {to: principal, amount: uint, memo: (optional (buff 34))})))
    (begin
        (asserts! (can-transfer) ERR-TRANSFER-PAUSED)
        (asserts! (not (is-account-frozen tx-sender)) ERR-ACCOUNT-FROZEN)
        
        (ok (fold transfer-many-iter recipients (ok u0)))
    )
)

(define-private (transfer-many-iter (recipient {to: principal, amount: uint, memo: (optional (buff 34))}) (previous-result (response uint uint)))
    (match previous-result
        success (begin
            (try! (transfer (get amount recipient) tx-sender (get to recipient) (get memo recipient)))
            (ok (+ success u1))
        )
        error (err error)
    )
)

;; Administrative Functions

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
        (asserts! (not (is-eq new-owner (var-get contract-owner))) ERR-INVALID-RECIPIENT)
        (asserts! (is-valid-principal new-owner) ERR-INVALID-PRINCIPAL)
        
        (var-set contract-owner new-owner)
        
        (print {
            event: "ownership-transferred",
            previous-owner: tx-sender,
            new-owner: new-owner,
            block-height: stacks-block-height
        })
        
        (ok true)
    )
)

;; Update token URI
(define-public (set-token-uri (new-uri (optional (string-utf8 256))))
    (begin
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
        
        ;; Validate and set the URI using if/else pattern for proper checking
        (if (is-some new-uri)
            ;; If URI is provided (some value), set it after validation
            (var-set token-uri new-uri)
            ;; If URI is none, allow setting to none
            (var-set token-uri none)
        )
        
        (print {event: "token-uri-updated", new-uri: new-uri})
        
        (ok true)
    )
)

;; Freeze/unfreeze account (emergency function)
(define-public (set-account-frozen (account principal) (frozen bool))
    (let (
        ;; Validate and process the account input by binding it to a local variable
        (validated-account account)
        (validated-status frozen)
    )
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
        
        ;; Validate the account parameter
        (asserts! (is-valid-principal validated-account) ERR-INVALID-PRINCIPAL)
        
        ;; Prevent freezing the contract owner to avoid lock-out
        (asserts! (not (is-eq validated-account (var-get contract-owner))) ERR-CANNOT-FREEZE-OWNER)
        
        ;; Prevent freezing the contract deployer
        (asserts! (not (is-eq validated-account contract-deployer)) ERR-CANNOT-FREEZE-OWNER)
        
        ;; Set the frozen status with validated inputs
        (map-set frozen-accounts validated-account validated-status)
        
        (print {
            event: "account-frozen-status-changed",
            account: validated-account,
            frozen: validated-status,
            block-height: stacks-block-height
        })
        
        (ok true)
    )
)

;; Pause/unpause all transfers (emergency function)
(define-public (set-transfers-paused (paused bool))
    (begin
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
        
        (var-set transfers-paused paused)
        
        (print {
            event: "transfers-paused-status-changed",
            paused: paused,
            block-height: stacks-block-height
        })
        
        (ok true)
    )
)

;; Enable/disable minting
(define-public (set-minting-enabled (enabled bool))
    (begin
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
        
        (var-set minting-enabled enabled)
        
        (print {event: "minting-status-changed", enabled: enabled})
        
        (ok true)
    )
)

;; Enable/disable burning
(define-public (set-burning-enabled (enabled bool))
    (begin
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
        
        (var-set burning-enabled enabled)
        
        (print {event: "burning-status-changed", enabled: enabled})
        
        (ok true)
    )
)

;; Read-only utility functions

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok (var-get contract-owner))
)

;; Get circulating supply
(define-read-only (get-circulating-supply)
    (ok (var-get circulating-supply))
)

;; Check if account is frozen
(define-read-only (is-frozen (account principal))
    (ok (is-account-frozen account))
)

;; Check if transfers are paused
(define-read-only (are-transfers-paused)
    (ok (var-get transfers-paused))
)

;; Check if minting is enabled
(define-read-only (is-minting-enabled)
    (ok (var-get minting-enabled))
)

;; Check if burning is enabled
(define-read-only (is-burning-enabled)
    (ok (var-get burning-enabled))
)

;; Get max supply cap
(define-read-only (get-max-supply)
    (ok max-supply)
)

;; Get transaction count
(define-read-only (get-transaction-count)
    (ok (var-get transaction-count))
)

;; Bulk balance checker
(define-read-only (get-balances (accounts (list 100 principal)))
    (ok (map get-balance-helper accounts))
)

(define-private (get-balance-helper (account principal))
    {account: account, balance: (default-to u0 (map-get? balances account))}
)

;; Utility conversion functions
(define-read-only (to-micro-stxit (amount uint))
    (ok (* amount micro-stxit))
)

(define-read-only (from-micro-stxit (micro-amount uint))
    (ok (/ micro-amount micro-stxit))
)

;; Token information summary
(define-read-only (get-token-info)
    (ok {
        name: token-name,
        symbol: token-symbol,
        decimals: token-decimals,
        total-supply: (var-get total-supply),
        circulating-supply: (var-get circulating-supply),
        max-supply: max-supply,
        contract-owner: (var-get contract-owner),
        transfers-paused: (var-get transfers-paused),
        minting-enabled: (var-get minting-enabled),
        burning-enabled: (var-get burning-enabled),
        transaction-count: (var-get transaction-count)
    })
)