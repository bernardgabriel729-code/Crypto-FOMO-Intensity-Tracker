;; Retrospective Genius Simulator
;; A smart contract for tracking hypothetical investment opportunities with perfect hindsight
;; Allows users to record investment scenarios and analyze what returns they "could have" achieved

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-price (err u103))
(define-constant err-invalid-quantity (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-timestamp (err u106))
(define-constant err-calculation-overflow (err u107))

;; Data Variables
(define-data-var opportunity-counter uint u0)
(define-data-var total-opportunities-tracked uint u0)
(define-data-var contract-paused bool false)

;; Data Maps

;; Stores investment opportunity details
(define-map opportunities
  { opportunity-id: uint }
  {
    user: principal,
    asset-name: (string-ascii 64),
    entry-price: uint,
    exit-price: uint,
    quantity: uint,
    timestamp-entry: uint,
    timestamp-exit: uint,
    actual-profit: uint,
    is-realized: bool
  }
)

;; Maps user to their opportunity IDs
(define-map user-opportunities
  { user: principal }
  { opportunity-ids: (list 100 uint), count: uint }
)

;; User performance statistics
(define-map user-stats
  { user: principal }
  {
    total-opportunities: uint,
    total-profit: uint,
    total-loss: uint,
    success-rate: uint,
    average-return: uint
  }
)

;; Asset tracking for popularity metrics
(define-map asset-tracking
  { asset-name: (string-ascii 64) }
  { 
    total-tracked: uint,
    total-volume: uint,
    average-entry: uint
  }
)

;; Read-only functions

;; Get opportunity details by ID
(define-read-only (get-opportunity (opportunity-id uint))
  (map-get? opportunities { opportunity-id: opportunity-id })
)

;; Get user's opportunities
(define-read-only (get-user-opportunities (user principal))
  (default-to 
    { opportunity-ids: (list), count: u0 }
    (map-get? user-opportunities { user: user })
  )
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Get asset tracking data
(define-read-only (get-asset-data (asset-name (string-ascii 64)))
  (map-get? asset-tracking { asset-name: asset-name })
)

;; Calculate potential profit percentage
(define-read-only (calculate-profit-percentage (entry-price uint) (exit-price uint))
  (let
    (
      (price-diff (if (> exit-price entry-price)
                     (- exit-price entry-price)
                     u0))
    )
    (if (is-eq entry-price u0)
      (ok u0)
      (ok (/ (* price-diff u10000) entry-price))
    )
  )
)

;; Calculate total profit for an opportunity
(define-read-only (calculate-total-profit (opportunity-id uint))
  (let
    (
      (opportunity-data (map-get? opportunities { opportunity-id: opportunity-id }))
    )
    (match opportunity-data
      opp-data
      (let
        (
          (entry (get entry-price opp-data))
          (exit (get exit-price opp-data))
          (qty (get quantity opp-data))
          (price-diff (if (> exit entry) (- exit entry) u0))
        )
        (ok (* price-diff qty))
      )
      err-not-found
    )
  )
)

;; Get total opportunities count
(define-read-only (get-total-opportunities)
  (ok (var-get total-opportunities-tracked))
)

;; Get contract status
(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

;; Public functions

;; Record a new investment opportunity
(define-public (record-opportunity 
    (asset-name (string-ascii 64))
    (entry-price uint)
    (exit-price uint)
    (quantity uint)
    (timestamp-entry uint)
    (timestamp-exit uint))
  (let
    (
      (new-id (+ (var-get opportunity-counter) u1))
      (profit (if (> exit-price entry-price)
                 (* (- exit-price entry-price) quantity)
                 u0))
      (caller tx-sender)
    )
    (asserts! (not (var-get contract-paused)) err-owner-only)
    (asserts! (> entry-price u0) err-invalid-price)
    (asserts! (> exit-price u0) err-invalid-price)
    (asserts! (> quantity u0) err-invalid-quantity)
    (asserts! (< timestamp-entry timestamp-exit) err-invalid-timestamp)
    
    ;; Store opportunity
    (map-set opportunities
      { opportunity-id: new-id }
      {
        user: caller,
        asset-name: asset-name,
        entry-price: entry-price,
        exit-price: exit-price,
        quantity: quantity,
        timestamp-entry: timestamp-entry,
        timestamp-exit: timestamp-exit,
        actual-profit: profit,
        is-realized: false
      }
    )
    
    ;; Update user opportunities list
    (let
      (
        (current-user-opps (get-user-opportunities caller))
        (current-list (get opportunity-ids current-user-opps))
        (current-count (get count current-user-opps))
      )
      (map-set user-opportunities
        { user: caller }
        {
          opportunity-ids: (unwrap-panic (as-max-len? (append current-list new-id) u100)),
          count: (+ current-count u1)
        }
      )
    )
    
    ;; Update asset tracking
    (match (map-get? asset-tracking { asset-name: asset-name })
      asset-data
      (map-set asset-tracking
        { asset-name: asset-name }
        {
          total-tracked: (+ (get total-tracked asset-data) u1),
          total-volume: (+ (get total-volume asset-data) (* entry-price quantity)),
          average-entry: (/ (+ (get total-volume asset-data) (* entry-price quantity)) 
                           (+ (get total-tracked asset-data) u1))
        }
      )
      (map-set asset-tracking
        { asset-name: asset-name }
        {
          total-tracked: u1,
          total-volume: (* entry-price quantity),
          average-entry: entry-price
        }
      )
    )
    
    ;; Update counters
    (var-set opportunity-counter new-id)
    (var-set total-opportunities-tracked (+ (var-get total-opportunities-tracked) u1))
    
    ;; Update user statistics
    (update-user-statistics caller profit (> exit-price entry-price))
    
    (ok new-id)
  )
)

;; Mark opportunity as realized
(define-public (mark-as-realized (opportunity-id uint))
  (let
    (
      (opportunity-data (unwrap! (map-get? opportunities { opportunity-id: opportunity-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get user opportunity-data)) err-unauthorized)
    (asserts! (not (get is-realized opportunity-data)) err-already-exists)
    
    (map-set opportunities
      { opportunity-id: opportunity-id }
      (merge opportunity-data { is-realized: true })
    )
    (ok true)
  )
)

;; Update opportunity exit price (for ongoing tracking)
(define-public (update-exit-price (opportunity-id uint) (new-exit-price uint) (new-timestamp uint))
  (let
    (
      (opportunity-data (unwrap! (map-get? opportunities { opportunity-id: opportunity-id }) err-not-found))
      (caller tx-sender)
      (new-profit (* (if (> new-exit-price (get entry-price opportunity-data))
                        (- new-exit-price (get entry-price opportunity-data))
                        u0)
                    (get quantity opportunity-data)))
    )
    (asserts! (is-eq caller (get user opportunity-data)) err-unauthorized)
    (asserts! (not (get is-realized opportunity-data)) err-already-exists)
    (asserts! (> new-exit-price u0) err-invalid-price)
    
    (map-set opportunities
      { opportunity-id: opportunity-id }
      (merge opportunity-data 
        { 
          exit-price: new-exit-price,
          timestamp-exit: new-timestamp,
          actual-profit: new-profit
        }
      )
    )
    (ok true)
  )
)

;; Private functions

;; Update user statistics helper
(define-private (update-user-statistics (user principal) (profit uint) (is-profit bool))
  (let
    (
      (current-stats (default-to
        { total-opportunities: u0, total-profit: u0, total-loss: u0, success-rate: u0, average-return: u0 }
        (map-get? user-stats { user: user })
      ))
      (new-total-opps (+ (get total-opportunities current-stats) u1))
      (new-total-profit (if is-profit (+ (get total-profit current-stats) profit) (get total-profit current-stats)))
      (new-total-loss (if (not is-profit) (+ (get total-loss current-stats) profit) (get total-loss current-stats)))
    )
    (map-set user-stats
      { user: user }
      {
        total-opportunities: new-total-opps,
        total-profit: new-total-profit,
        total-loss: new-total-loss,
        success-rate: (if is-profit 
                         (/ (* (+ u1 (get total-opportunities current-stats)) u100) new-total-opps)
                         (/ (* (get total-opportunities current-stats) u100) new-total-opps)),
        average-return: (/ new-total-profit new-total-opps)
      }
    )
  )
)

;; Admin functions

;; Pause contract
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Unpause contract
(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; title: retrospective-genius-simulator
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

