;; Landlord Rating System Smart Contract
;; A blockchain-based platform for tracking rental history and landlord reviews

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-rating (err u104))
(define-constant err-invalid-property (err u105))
(define-constant err-already-reviewed (err u106))
(define-constant err-invalid-params (err u107))
(define-constant err-contract-paused (err u108))
(define-constant err-not-landlord (err u109))
(define-constant err-invalid-dates (err u110))

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var verification-fee uint u1000000)
(define-data-var review-counter uint u0)
(define-data-var property-counter uint u0)
(define-data-var rental-history-counter uint u0)

;; Data Maps

;; Landlord profile storage
(define-map landlords
  principal
  {
    registered-at: uint,
    verified: bool,
    total-properties: uint,
    total-reviews: uint,
    total-rating-sum: uint,
    total-responses: uint,
    active: bool,
    name: (string-ascii 100),
    contact-info: (string-ascii 200)
  }
)

;; Property records
(define-map properties
  uint
  {
    landlord: principal,
    property-address: (string-ascii 200),
    city: (string-ascii 50),
    state: (string-ascii 50),
    zip-code: (string-ascii 20),
    property-type: (string-ascii 50),
    registered-at: uint,
    total-reviews: uint,
    total-rating-sum: uint,
    active: bool
  }
)

;; Review records
(define-map reviews
  uint
  {
    landlord: principal,
    property-id: uint,
    reviewer: principal,
    rating: uint,
    review-text: (string-ascii 500),
    submitted-at: uint,
    response: (optional (string-ascii 500)),
    response-at: (optional uint),
    disputed: bool,
    dispute-reason: (optional (string-ascii 300))
  }
)

;; Rental history records
(define-map rental-history
  uint
  {
    tenant: principal,
    landlord: principal,
    property-id: uint,
    start-date: uint,
    end-date: uint,
    lease-duration-months: uint,
    completed: bool,
    monthly-rent: uint,
    deposit-amount: uint,
    on-time-payments: uint,
    total-payments: uint
  }
)

;; Track which tenants have reviewed which properties
(define-map tenant-property-reviews
  { tenant: principal, property-id: uint }
  uint
)

;; Verified tenant status
(define-map verified-tenants
  principal
  {
    verified-at: uint,
    verified-by: principal,
    rental-count: uint
  }
)

;; Property ownership mapping
(define-map landlord-properties
  { landlord: principal, index: uint }
  uint
)

;; Administrative Functions

(define-public (toggle-contract-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set contract-paused (not (var-get contract-paused))))
  )
)

(define-public (update-verification-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-fee u0) err-invalid-params)
    (ok (var-set verification-fee new-fee))
  )
)

;; Landlord Functions

(define-public (register-landlord (name (string-ascii 100)) (contact-info (string-ascii 200)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-none (map-get? landlords caller)) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-params)
    (ok (map-set landlords caller {
      registered-at: burn-block-height,
      verified: false,
      total-properties: u0,
      total-reviews: u0,
      total-rating-sum: u0,
      total-responses: u0,
      active: true,
      name: name,
      contact-info: contact-info
    }))
  )
)

(define-public (register-property 
  (property-address (string-ascii 200))
  (city (string-ascii 50))
  (state (string-ascii 50))
  (zip-code (string-ascii 20))
  (property-type (string-ascii 50))
)
  (let
    (
      (caller tx-sender)
      (landlord-data (unwrap! (map-get? landlords caller) err-not-landlord))
      (property-id (+ (var-get property-counter) u1))
      (current-property-count (get total-properties landlord-data))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> (len property-address) u0) err-invalid-params)
    (asserts! (> (len city) u0) err-invalid-params)
    
    (map-set properties property-id {
      landlord: caller,
      property-address: property-address,
      city: city,
      state: state,
      zip-code: zip-code,
      property-type: property-type,
      registered-at: burn-block-height,
      total-reviews: u0,
      total-rating-sum: u0,
      active: true
    })
    
    (map-set landlord-properties 
      { landlord: caller, index: current-property-count }
      property-id
    )
    
    (map-set landlords caller (merge landlord-data {
      total-properties: (+ current-property-count u1)
    }))
    
    (var-set property-counter property-id)
    (ok property-id)
  )
)

(define-public (respond-to-review (review-id uint) (response-text (string-ascii 500)))
  (let
    (
      (caller tx-sender)
      (review-data (unwrap! (map-get? reviews review-id) err-not-found))
      (landlord-data (unwrap! (map-get? landlords caller) err-not-landlord))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq (get landlord review-data) caller) err-unauthorized)
    (asserts! (is-none (get response review-data)) err-already-exists)
    (asserts! (> (len response-text) u0) err-invalid-params)
    
    (map-set reviews review-id (merge review-data {
      response: (some response-text),
      response-at: (some burn-block-height)
    }))
    
    (map-set landlords caller (merge landlord-data {
      total-responses: (+ (get total-responses landlord-data) u1)
    }))
    
    (ok true)
  )
)

(define-public (update-landlord-info 
  (name (string-ascii 100))
  (contact-info (string-ascii 200))
)
  (let
    (
      (caller tx-sender)
      (landlord-data (unwrap! (map-get? landlords caller) err-not-landlord))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> (len name) u0) err-invalid-params)
    
    (ok (map-set landlords caller (merge landlord-data {
      name: name,
      contact-info: contact-info
    })))
  )
)

;; Tenant Functions

(define-public (submit-review
  (landlord principal)
  (property-id uint)
  (rating uint)
  (review-text (string-ascii 500))
)
  (let
    (
      (caller tx-sender)
      (review-id (+ (var-get review-counter) u1))
      (property-data (unwrap! (map-get? properties property-id) err-invalid-property))
      (landlord-data (unwrap! (map-get? landlords landlord) err-not-found))
      (existing-review (map-get? tenant-property-reviews { tenant: caller, property-id: property-id }))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq (get landlord property-data) landlord) err-invalid-property)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    (asserts! (is-none existing-review) err-already-reviewed)
    (asserts! (> (len review-text) u0) err-invalid-params)
    
    (map-set reviews review-id {
      landlord: landlord,
      property-id: property-id,
      reviewer: caller,
      rating: rating,
      review-text: review-text,
      submitted-at: burn-block-height,
      response: none,
      response-at: none,
      disputed: false,
      dispute-reason: none
    })
    
    (map-set tenant-property-reviews 
      { tenant: caller, property-id: property-id }
      review-id
    )
    
    (map-set properties property-id (merge property-data {
      total-reviews: (+ (get total-reviews property-data) u1),
      total-rating-sum: (+ (get total-rating-sum property-data) rating)
    }))
    
    (map-set landlords landlord (merge landlord-data {
      total-reviews: (+ (get total-reviews landlord-data) u1),
      total-rating-sum: (+ (get total-rating-sum landlord-data) rating)
    }))
    
    (var-set review-counter review-id)
    (ok review-id)
  )
)

(define-public (record-rental-history
  (landlord principal)
  (property-id uint)
  (start-date uint)
  (end-date uint)
  (lease-duration-months uint)
  (monthly-rent uint)
  (deposit-amount uint)
  (on-time-payments uint)
  (total-payments uint)
)
  (let
    (
      (caller tx-sender)
      (history-id (+ (var-get rental-history-counter) u1))
      (property-data (unwrap! (map-get? properties property-id) err-invalid-property))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq (get landlord property-data) landlord) err-invalid-property)
    (asserts! (< start-date end-date) err-invalid-dates)
    (asserts! (> lease-duration-months u0) err-invalid-params)
    (asserts! (<= on-time-payments total-payments) err-invalid-params)
    
    (map-set rental-history history-id {
      tenant: caller,
      landlord: landlord,
      property-id: property-id,
      start-date: start-date,
      end-date: end-date,
      lease-duration-months: lease-duration-months,
      completed: true,
      monthly-rent: monthly-rent,
      deposit-amount: deposit-amount,
      on-time-payments: on-time-payments,
      total-payments: total-payments
    })
    
    (var-set rental-history-counter history-id)
    (ok history-id)
  )
)

(define-public (flag-dispute (review-id uint) (dispute-reason (string-ascii 300)))
  (let
    (
      (caller tx-sender)
      (review-data (unwrap! (map-get? reviews review-id) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (or 
      (is-eq (get reviewer review-data) caller)
      (is-eq (get landlord review-data) caller)
    ) err-unauthorized)
    (asserts! (> (len dispute-reason) u0) err-invalid-params)
    
    (ok (map-set reviews review-id (merge review-data {
      disputed: true,
      dispute-reason: (some dispute-reason)
    })))
  )
)

(define-public (verify-tenant-status (tenant principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    
    (ok (map-set verified-tenants tenant {
      verified-at: burn-block-height,
      verified-by: contract-owner,
      rental-count: u0
    }))
  )
)

;; Read-only Functions

(define-read-only (get-landlord-info (landlord principal))
  (ok (map-get? landlords landlord))
)

(define-read-only (get-property-details (property-id uint))
  (ok (map-get? properties property-id))
)

(define-read-only (get-review (review-id uint))
  (ok (map-get? reviews review-id))
)

(define-read-only (get-rental-history (history-id uint))
  (ok (map-get? rental-history history-id))
)

(define-read-only (get-landlord-average-rating (landlord principal))
  (match (map-get? landlords landlord)
    landlord-data
      (let
        (
          (total-reviews (get total-reviews landlord-data))
          (total-sum (get total-rating-sum landlord-data))
        )
        (if (> total-reviews u0)
          (ok (/ (* total-sum u100) total-reviews))
          (ok u0)
        )
      )
    err-not-found
  )
)

(define-read-only (get-property-average-rating (property-id uint))
  (match (map-get? properties property-id)
    property-data
      (let
        (
          (total-reviews (get total-reviews property-data))
          (total-sum (get total-rating-sum property-data))
        )
        (if (> total-reviews u0)
          (ok (/ (* total-sum u100) total-reviews))
          (ok u0)
        )
      )
    err-invalid-property
  )
)

(define-read-only (get-property-review-count (property-id uint))
  (match (map-get? properties property-id)
    property-data (ok (get total-reviews property-data))
    err-invalid-property
  )
)

(define-read-only (get-landlord-property (landlord principal) (index uint))
  (ok (map-get? landlord-properties { landlord: landlord, index: index }))
)

(define-read-only (check-tenant-eligibility (tenant principal) (property-id uint))
  (ok (is-none (map-get? tenant-property-reviews { tenant: tenant, property-id: property-id })))
)

(define-read-only (get-tenant-review-for-property (tenant principal) (property-id uint))
  (ok (map-get? tenant-property-reviews { tenant: tenant, property-id: property-id }))
)

(define-read-only (is-verified-tenant (tenant principal))
  (ok (is-some (map-get? verified-tenants tenant)))
)

(define-read-only (get-verified-tenant-info (tenant principal))
  (ok (map-get? verified-tenants tenant))
)

(define-read-only (get-contract-status)
  (ok {
    paused: (var-get contract-paused),
    verification-fee: (var-get verification-fee),
    total-reviews: (var-get review-counter),
    total-properties: (var-get property-counter),
    total-rental-records: (var-get rental-history-counter)
  })
)

(define-read-only (get-landlord-response-rate (landlord principal))
  (match (map-get? landlords landlord)
    landlord-data
      (let
        (
          (total-reviews (get total-reviews landlord-data))
          (total-responses (get total-responses landlord-data))
        )
        (if (> total-reviews u0)
          (ok (/ (* total-responses u100) total-reviews))
          (ok u0)
        )
      )
    err-not-found
  )
)

(define-read-only (get-verification-fee)
  (ok (var-get verification-fee))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

