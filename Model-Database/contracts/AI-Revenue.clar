;; AI Model Licensing Marketplace Smart Contract
;; A decentralized platform enabling AI/ML model creators to monetize their work through
;; time-based licensing. Supports model registration, license purchases, transfers, and
;; comprehensive revenue tracking with automated payment distribution.

;; Error constants for validation and authorization failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-RESOURCE-NOT-FOUND (err u101))
(define-constant ERR-DUPLICATE-ENTRY (err u102))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u103))
(define-constant ERR-LICENSE-EXPIRED (err u104))
(define-constant ERR-ACCESS-DENIED (err u105))
(define-constant ERR-INVALID-PARAMETERS (err u106))
(define-constant ERR-SERVICE-UNAVAILABLE (err u107))
(define-constant ERR-PAYMENT-TRANSFER-FAILED (err u108))

;; Platform administrator principal
(define-constant platform-owner tx-sender)

;; Economic configuration constants
(define-constant default-commission-rate u250)
(define-constant basis-points-denominator u10000)
(define-constant max-commission-rate u1000)

;; Time-based constraints measured in blockchain blocks
(define-constant min-license-duration u144)
(define-constant max-license-duration u52560)

;; Model listing constraints
(define-constant min-listing-price u1000)
(define-constant max-model-size u1000000000)
(define-constant max-accuracy-value u10000)

;; Secondary market configuration
(define-constant license-transfer-fee u50000)

;; Global marketplace state variables
(define-data-var next-model-id uint u1)
(define-data-var platform-commission-rate uint default-commission-rate)
(define-data-var marketplace-active bool true)
(define-data-var total-platform-volume uint u0)
(define-data-var total-models-registered uint u0)

;; Primary model registry storing ownership and listing details
(define-map model-registry
  { model-id: uint }
  {
    creator: principal,
    title: (string-ascii 64),
    description: (string-ascii 256),
    price-per-license: uint,
    duration-in-blocks: uint,
    available-for-purchase: bool,
    created-at-block: uint,
    total-sales-count: uint
  }
)

;; License ownership and expiration tracking
(define-map active-licenses
  { model-id: uint, holder: principal }
  {
    expires-at-block: uint,
    purchased-at-block: uint,
    amount-paid: uint,
    currently-valid: bool
  }
)

;; Technical metadata for AI models
(define-map model-specifications
  { model-id: uint }
  {
    version: (string-ascii 16),
    content-hash: (string-ascii 64),
    size-in-bytes: uint,
    accuracy-metric: uint
  }
)

;; Financial tracking per model
(define-map revenue-analytics
  { model-id: uint }
  {
    total-revenue: uint,
    active-license-count: uint,
    platform-fees-collected: uint
  }
)

;; Read-only function to retrieve model listing information
(define-read-only (get-model-info (model-id uint))
  (map-get? model-registry { model-id: model-id })
)

;; Read-only function to check license ownership details
(define-read-only (get-license-details (model-id uint) (holder principal))
  (map-get? active-licenses { model-id: model-id, holder: holder })
)

;; Read-only function to retrieve technical specifications
(define-read-only (get-technical-specs (model-id uint))
  (map-get? model-specifications { model-id: model-id })
)

;; Read-only function to access revenue data
(define-read-only (get-revenue-data (model-id uint))
  (map-get? revenue-analytics { model-id: model-id })
)

;; Check if a license is currently active and unexpired
(define-read-only (check-license-validity (model-id uint) (holder principal))
  (match (get-license-details model-id holder)
    license-info (and 
      (>= (get expires-at-block license-info) block-height) 
      (get currently-valid license-info))
    false
  )
)

;; Calculate platform commission for a given transaction amount
(define-read-only (compute-commission (transaction-amount uint))
  (/ (* transaction-amount (var-get platform-commission-rate)) basis-points-denominator)
)

;; Retrieve comprehensive marketplace metrics
(define-read-only (get-platform-stats)
  {
    registered-models: (var-get total-models-registered),
    platform-volume: (var-get total-platform-volume),
    current-commission: (var-get platform-commission-rate),
    is-operational: (var-get marketplace-active)
  }
)

;; Verify caller is platform administrator
(define-private (verify-admin)
  (is-eq tx-sender platform-owner)
)

;; Verify caller owns the specified model
(define-private (verify-ownership (model-id uint))
  (match (get-model-info model-id)
    model-data (is-eq tx-sender (get creator model-data))
    false
  )
)

;; Validate license duration is within acceptable bounds
(define-private (validate-duration (blocks uint))
  (and 
    (>= blocks min-license-duration) 
    (<= blocks max-license-duration))
)

;; Validate description string format and length
(define-private (validate-description (text (string-ascii 256)))
  (and 
    (> (len text) u0) 
    (< (len text) u257)
    (is-eq (len text) (len (unwrap-panic (as-max-len? text u256))))
  )
)

;; Validate title string format and length
(define-private (validate-title (text (string-ascii 64)))
  (and 
    (> (len text) u0) 
    (< (len text) u65)
    (is-eq (len text) (len (unwrap-panic (as-max-len? text u64))))
  )
)

;; Validate cryptographic hash string
(define-private (validate-hash (hash-value (string-ascii 64)))
  (and 
    (is-eq (len hash-value) u64)
    (> (len hash-value) u0)
  )
)

;; Validate version string format
(define-private (validate-version (version-text (string-ascii 16)))
  (and 
    (> (len version-text) u0) 
    (< (len version-text) u17)
    (is-eq (len version-text) (len (unwrap-panic (as-max-len? version-text u16))))
  )
)

;; Validate file size constraints
(define-private (validate-file-size (bytes uint))
  (and (> bytes u0) (<= bytes max-model-size))
)

;; Validate accuracy metric value
(define-private (validate-accuracy (score uint))
  (<= score max-accuracy-value)
)

;; Verify model ID exists in registry
(define-private (validate-model-exists (model-id uint))
  (and 
    (> model-id u0) 
    (< model-id (var-get next-model-id))
  )
)

;; Update financial records after successful transaction
(define-private (update-revenue-tracking (model-id uint) (payment-amount uint))
  (let (
    (current-analytics (default-to 
      { total-revenue: u0, active-license-count: u0, platform-fees-collected: u0 }
      (get-revenue-data model-id)))
    (commission-amount (compute-commission payment-amount))
  )
    (map-set revenue-analytics
      { model-id: model-id }
      {
        total-revenue: (+ (get total-revenue current-analytics) payment-amount),
        active-license-count: (+ (get active-license-count current-analytics) u1),
        platform-fees-collected: (+ (get platform-fees-collected current-analytics) commission-amount)
      }
    )
    (var-set total-platform-volume (+ (var-get total-platform-volume) payment-amount))
  )
)

;; Register a new AI model with complete metadata and specifications
(define-public (register-model
    (model-title (string-ascii 64))
    (model-desc (string-ascii 256))
    (license-cost uint)
    (license-blocks uint)
    (model-version (string-ascii 16))
    (hash-identifier (string-ascii 64))
    (file-bytes uint)
    (accuracy-score uint))
  (let ((new-id (var-get next-model-id)))
    (asserts! (var-get marketplace-active) ERR-SERVICE-UNAVAILABLE)
    (asserts! (>= license-cost min-listing-price) ERR-INVALID-PARAMETERS)
    (asserts! (validate-duration license-blocks) ERR-INVALID-PARAMETERS)
    (asserts! (validate-title model-title) ERR-INVALID-PARAMETERS)
    (asserts! (validate-description model-desc) ERR-INVALID-PARAMETERS)
    (asserts! (validate-version model-version) ERR-INVALID-PARAMETERS)
    (asserts! (validate-hash hash-identifier) ERR-INVALID-PARAMETERS)
    (asserts! (validate-file-size file-bytes) ERR-INVALID-PARAMETERS)
    (asserts! (validate-accuracy accuracy-score) ERR-INVALID-PARAMETERS)
    
    (map-set model-registry
      { model-id: new-id }
      {
        creator: tx-sender,
        title: model-title,
        description: model-desc,
        price-per-license: license-cost,
        duration-in-blocks: license-blocks,
        available-for-purchase: true,
        created-at-block: block-height,
        total-sales-count: u0
      }
    )
    
    (map-set model-specifications
      { model-id: new-id }
      {
        version: model-version,
        content-hash: hash-identifier,
        size-in-bytes: file-bytes,
        accuracy-metric: accuracy-score
      }
    )
    
    (map-set revenue-analytics
      { model-id: new-id }
      { total-revenue: u0, active-license-count: u0, platform-fees-collected: u0 }
    )
    
    (var-set next-model-id (+ new-id u1))
    (var-set total-models-registered (+ (var-get total-models-registered) u1))
    
    (ok new-id)
  )
)

;; Purchase a time-limited license for an AI model
(define-public (buy-license (model-id uint))
  (let (
    (model-data (unwrap! (get-model-info model-id) ERR-RESOURCE-NOT-FOUND))
    (full-price (get price-per-license model-data))
    (commission (compute-commission full-price))
    (creator-payment (- full-price commission))
    (expiration-block (+ block-height (get duration-in-blocks model-data)))
  )
    (asserts! (var-get marketplace-active) ERR-SERVICE-UNAVAILABLE)
    (asserts! (validate-model-exists model-id) ERR-INVALID-PARAMETERS)
    (asserts! (get available-for-purchase model-data) ERR-SERVICE-UNAVAILABLE)
    (asserts! (not (check-license-validity model-id tx-sender)) ERR-DUPLICATE-ENTRY)
    (asserts! (not (is-eq tx-sender (get creator model-data))) ERR-INVALID-PARAMETERS)
    
    (try! (stx-transfer? creator-payment tx-sender (get creator model-data)))
    (try! (stx-transfer? commission tx-sender platform-owner))
    
    (map-set active-licenses
      { model-id: model-id, holder: tx-sender }
      {
        expires-at-block: expiration-block,
        purchased-at-block: block-height,
        amount-paid: full-price,
        currently-valid: true
      }
    )
    
    (map-set model-registry
      { model-id: model-id }
      (merge model-data { total-sales-count: (+ (get total-sales-count model-data) u1) })
    )
    
    (update-revenue-tracking model-id full-price)
    
    (ok expiration-block)
  )
)

;; Renew an existing license for continued access
(define-public (renew-license (model-id uint))
  (let (
    (model-data (unwrap! (get-model-info model-id) ERR-RESOURCE-NOT-FOUND))
    (current-license (unwrap! (get-license-details model-id tx-sender) ERR-RESOURCE-NOT-FOUND))
    (renewal-price (get price-per-license model-data))
    (commission (compute-commission renewal-price))
    (creator-payment (- renewal-price commission))
    (updated-expiration (+ block-height (get duration-in-blocks model-data)))
  )
    (asserts! (var-get marketplace-active) ERR-SERVICE-UNAVAILABLE)
    (asserts! (validate-model-exists model-id) ERR-INVALID-PARAMETERS)
    (asserts! (get available-for-purchase model-data) ERR-SERVICE-UNAVAILABLE)
    (asserts! (get currently-valid current-license) ERR-LICENSE-EXPIRED)
    
    (try! (stx-transfer? creator-payment tx-sender (get creator model-data)))
    (try! (stx-transfer? commission tx-sender platform-owner))
    
    (map-set active-licenses
      { model-id: model-id, holder: tx-sender }
      (merge current-license { expires-at-block: updated-expiration })
    )
    
    (update-revenue-tracking model-id renewal-price)
    
    (ok updated-expiration)
  )
)

;; Update model listing details and pricing
(define-public (update-listing
    (model-id uint)
    (new-title (string-ascii 64))
    (new-description (string-ascii 256))
    (new-price uint))
  (let ((model-data (unwrap! (get-model-info model-id) ERR-RESOURCE-NOT-FOUND)))
    (asserts! (verify-ownership model-id) ERR-ACCESS-DENIED)
    (asserts! (validate-model-exists model-id) ERR-INVALID-PARAMETERS)
    (asserts! (>= new-price min-listing-price) ERR-INVALID-PARAMETERS)
    (asserts! (validate-title new-title) ERR-INVALID-PARAMETERS)
    (asserts! (validate-description new-description) ERR-INVALID-PARAMETERS)
    
    (map-set model-registry
      { model-id: model-id }
      (merge model-data {
        title: new-title,
        description: new-description,
        price-per-license: new-price
      })
    )
    
    (ok true)
  )
)

;; Toggle model availability on the marketplace
(define-public (toggle-availability (model-id uint))
  (let ((model-data (unwrap! (get-model-info model-id) ERR-RESOURCE-NOT-FOUND)))
    (asserts! (verify-ownership model-id) ERR-ACCESS-DENIED)
    (asserts! (validate-model-exists model-id) ERR-INVALID-PARAMETERS)
    
    (map-set model-registry
      { model-id: model-id }
      (merge model-data { available-for-purchase: (not (get available-for-purchase model-data)) })
    )
    
    (ok (not (get available-for-purchase model-data)))
  )
)

;; Transfer active license to another user
(define-public (transfer-license (model-id uint) (recipient principal))
  (let (
    (license-data (unwrap! (get-license-details model-id tx-sender) ERR-RESOURCE-NOT-FOUND))
  )
    (asserts! (validate-model-exists model-id) ERR-INVALID-PARAMETERS)
    (asserts! (get currently-valid license-data) ERR-LICENSE-EXPIRED)
    (asserts! (>= (get expires-at-block license-data) block-height) ERR-LICENSE-EXPIRED)
    (asserts! (not (is-eq tx-sender recipient)) ERR-INVALID-PARAMETERS)
    (asserts! (is-none (get-license-details model-id recipient)) ERR-DUPLICATE-ENTRY)
    
    (try! (stx-transfer? license-transfer-fee tx-sender platform-owner))
    
    (map-delete active-licenses { model-id: model-id, holder: tx-sender })
    (map-set active-licenses 
      { model-id: model-id, holder: recipient } 
      license-data)
    
    (ok true)
  )
)

;; Batch check license validity across multiple models
(define-public (batch-check-licenses (model-ids (list 5 uint)))
  (ok (map check-single-license model-ids))
)

;; Helper function for batch license verification
(define-private (check-single-license (model-id uint))
  {
    id: model-id,
    valid: (check-license-validity model-id tx-sender)
  }
)

;; Retrieve comprehensive analytics for a model
(define-read-only (get-complete-analytics (model-id uint))
  (let (
    (model-data (get-model-info model-id))
    (finance-data (get-revenue-data model-id))
    (specs (get-technical-specs model-id))
  )
    (if (and (is-some model-data) (is-some finance-data))
      (some {
        listing: (unwrap-panic model-data),
        financials: (unwrap-panic finance-data),
        specifications: specs,
        average-sale-value: (if (> (get total-sales-count (unwrap-panic model-data)) u0)
                                (/ (get total-revenue (unwrap-panic finance-data))
                                   (get total-sales-count (unwrap-panic model-data)))
                                u0)
      })
      none
    )
  )
)

;; Administrative function to modify platform commission rate
(define-public (set-commission-rate (new-rate uint))
  (begin
    (asserts! (verify-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= new-rate max-commission-rate) ERR-INVALID-PARAMETERS)
    (var-set platform-commission-rate new-rate)
    (ok true)
  )
)

;; Administrative function to pause or resume marketplace
(define-public (toggle-marketplace)
  (begin
    (asserts! (verify-admin) ERR-UNAUTHORIZED-ACCESS)
    (var-set marketplace-active (not (var-get marketplace-active)))
    (ok (var-get marketplace-active))
  )
)

;; Administrative function to disable problematic models
(define-public (force-disable-model (model-id uint))
  (let ((model-data (unwrap! (get-model-info model-id) ERR-RESOURCE-NOT-FOUND)))
    (asserts! (verify-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-model-exists model-id) ERR-INVALID-PARAMETERS)
    
    (map-set model-registry
      { model-id: model-id }
      (merge model-data { available-for-purchase: false })
    )
    
    (ok true)
  )
)

;; Emergency function to withdraw contract balance
(define-public (emergency-withdraw (amount uint))
  (begin
    (asserts! (verify-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> amount u0) ERR-INVALID-PARAMETERS)
    (try! (stx-transfer? amount (as-contract tx-sender) platform-owner))
    (ok true)
  )
)

;; Comprehensive access validation for authorization
(define-read-only (verify-access (model-id uint) (user principal))
  (let (
    (model-data (get-model-info model-id))
    (is-owner (if (is-some model-data) 
                   (is-eq user (get creator (unwrap-panic model-data))) 
                   false))
  )
    {
      exists: (is-some model-data),
      available: (if (is-some model-data) (get available-for-purchase (unwrap-panic model-data)) false),
      licensed: (check-license-validity model-id user),
      owner: is-owner,
      authorized: (or is-owner (check-license-validity model-id user))
    }
  )
)