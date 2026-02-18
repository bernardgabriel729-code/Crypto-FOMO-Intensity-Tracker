;; Bear Market Cope Generator
;; A smart contract for tracking portfolio performance during market downturns
;; Generates rationalization metrics and psychological support data for long-term holders

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-price (err u203))
(define-constant err-invalid-quantity (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-invalid-percentage (err u206))
(define-constant err-position-closed (err u207))
(define-constant err-insufficient-balance (err u208))

;; Data Variables
(define-data-var position-counter uint u0)
(define-data-var total-positions-tracked uint u0)
(define-data-var total-cope-sessions uint u0)
(define-data-var contract-active bool true)

;; Data Maps

;; Stores individual position information
(define-map positions
  { position-id: uint }
  {
    user: principal,
    asset-name: (string-ascii 64),
    entry-price: uint,
    current-price: uint,
    quantity: uint,
    initial-investment: uint,
    current-value: uint,
    unrealized-loss: uint,
    loss-percentage: uint,
    entry-timestamp: uint,
    last-update: uint,
    is-closed: bool,
    dca-count: uint
  }
)

;; Maps user to their position IDs
(define-map user-positions
  { user: principal }
  { position-ids: (list 100 uint), active-count: uint }
)

;; Cope metrics for psychological support
(define-map cope-metrics
  { user: principal }
  {
    total-sessions: uint,
    max-drawdown: uint,
    recovery-count: uint,
    average-hold-time: uint,
    diamond-hands-score: uint,
    hope-index: uint
  }
)

;; DCA tracking for each position
(define-map dca-history
  { position-id: uint, dca-index: uint }
  {
    price: uint,
    quantity: uint,
    timestamp: uint,
    total-cost: uint
  }
)

;; Asset performance tracking
(define-map asset-performance
  { asset-name: (string-ascii 64) }
  {
    total-holders: uint,
    average-loss: uint,
    worst-loss: uint,
    recovery-rate: uint
  }
)

;; Read-only functions

;; Get position details
(define-read-only (get-position (position-id uint))
  (map-get? positions { position-id: position-id })
)

;; Get user's positions
(define-read-only (get-user-positions (user principal))
  (default-to
    { position-ids: (list), active-count: u0 }
    (map-get? user-positions { user: user })
  )
)

;; Get cope metrics for user
(define-read-only (get-cope-metrics (user principal))
  (map-get? cope-metrics { user: user })
)

;; Get DCA history for a position
(define-read-only (get-dca-entry (position-id uint) (dca-index uint))
  (map-get? dca-history { position-id: position-id, dca-index: dca-index })
)

;; Get asset performance metrics
(define-read-only (get-asset-performance (asset-name (string-ascii 64)))
  (map-get? asset-performance { asset-name: asset-name })
)

;; Calculate current loss percentage
(define-read-only (calculate-loss-percentage (entry-price uint) (current-price uint))
  (if (>= current-price entry-price)
    (ok u0)
    (let
      (
        (loss (- entry-price current-price))
      )
      (ok (/ (* loss u10000) entry-price))
    )
  )
)

;; Calculate diamond hands score based on hold time and drawdown
(define-read-only (calculate-diamond-hands-score (hold-time uint) (max-drawdown uint))
  (let
    (
      (time-score (/ hold-time u86400)) ;; Days held
      (drawdown-factor (/ max-drawdown u100))
    )
    (ok (+ time-score (* drawdown-factor u10)))
  )
)

;; Calculate hope index (inverse of loss percentage)
(define-read-only (calculate-hope-index (loss-percentage uint))
  (if (> loss-percentage u10000)
    (ok u0)
    (ok (- u10000 loss-percentage))
  )
)

;; Get total tracked positions
(define-read-only (get-total-positions)
  (ok (var-get total-positions-tracked))
)

;; Get total cope sessions
(define-read-only (get-total-cope-sessions)
  (ok (var-get total-cope-sessions))
)

;; Check if contract is active
(define-read-only (is-contract-active)
  (ok (var-get contract-active))
)

;; Public functions

;; Track a new position
(define-public (track-position
    (asset-name (string-ascii 64))
    (entry-price uint)
    (quantity uint)
    (timestamp uint))
  (let
    (
      (new-id (+ (var-get position-counter) u1))
      (initial-investment (* entry-price quantity))
      (caller tx-sender)
    )
    (asserts! (var-get contract-active) err-owner-only)
    (asserts! (> entry-price u0) err-invalid-price)
    (asserts! (> quantity u0) err-invalid-quantity)
    
    ;; Create position
    (map-set positions
      { position-id: new-id }
      {
        user: caller,
        asset-name: asset-name,
        entry-price: entry-price,
        current-price: entry-price,
        quantity: quantity,
        initial-investment: initial-investment,
        current-value: initial-investment,
        unrealized-loss: u0,
        loss-percentage: u0,
        entry-timestamp: timestamp,
        last-update: timestamp,
        is-closed: false,
        dca-count: u0
      }
    )
    
    ;; Update user positions
    (let
      (
        (current-user-pos (get-user-positions caller))
        (current-list (get position-ids current-user-pos))
        (current-count (get active-count current-user-pos))
      )
      (map-set user-positions
        { user: caller }
        {
          position-ids: (unwrap-panic (as-max-len? (append current-list new-id) u100)),
          active-count: (+ current-count u1)
        }
      )
    )
    
    ;; Initialize cope metrics if first position
    (if (is-none (map-get? cope-metrics { user: caller }))
      (map-set cope-metrics
        { user: caller }
        {
          total-sessions: u1,
          max-drawdown: u0,
          recovery-count: u0,
          average-hold-time: u0,
          diamond-hands-score: u0,
          hope-index: u10000
        }
      )
      true
    )
    
    ;; Update asset performance tracking
    (match (map-get? asset-performance { asset-name: asset-name })
      perf-data
      (map-set asset-performance
        { asset-name: asset-name }
        (merge perf-data { total-holders: (+ (get total-holders perf-data) u1) })
      )
      (map-set asset-performance
        { asset-name: asset-name }
        {
          total-holders: u1,
          average-loss: u0,
          worst-loss: u0,
          recovery-rate: u0
        }
      )
    )
    
    ;; Update counters
    (var-set position-counter new-id)
    (var-set total-positions-tracked (+ (var-get total-positions-tracked) u1))
    
    (ok new-id)
  )
)

;; Update position price (for tracking unrealized losses)
(define-public (update-position-price (position-id uint) (new-price uint) (timestamp uint))
  (let
    (
      (position-data (unwrap! (map-get? positions { position-id: position-id }) err-not-found))
      (caller tx-sender)
      (new-value (* new-price (get quantity position-data)))
      (loss (if (> (get initial-investment position-data) new-value)
               (- (get initial-investment position-data) new-value)
               u0))
      (loss-pct (unwrap-panic (calculate-loss-percentage (get entry-price position-data) new-price)))
    )
    (asserts! (is-eq caller (get user position-data)) err-unauthorized)
    (asserts! (not (get is-closed position-data)) err-position-closed)
    (asserts! (> new-price u0) err-invalid-price)
    
    ;; Update position
    (map-set positions
      { position-id: position-id }
      (merge position-data
        {
          current-price: new-price,
          current-value: new-value,
          unrealized-loss: loss,
          loss-percentage: loss-pct,
          last-update: timestamp
        }
      )
    )
    
    ;; Update cope metrics
    (update-cope-metrics-on-price-change caller loss-pct)
    
    ;; Update asset performance
    (update-asset-loss-metrics (get asset-name position-data) loss-pct)
    
    (ok true)
  )
)

;; Add DCA entry to existing position
(define-public (add-dca-entry (position-id uint) (price uint) (quantity uint) (timestamp uint))
  (let
    (
      (position-data (unwrap! (map-get? positions { position-id: position-id }) err-not-found))
      (caller tx-sender)
      (new-dca-count (+ (get dca-count position-data) u1))
      (additional-cost (* price quantity))
      (new-total-qty (+ (get quantity position-data) quantity))
      (new-total-investment (+ (get initial-investment position-data) additional-cost))
      (new-avg-price (/ new-total-investment new-total-qty))
    )
    (asserts! (is-eq caller (get user position-data)) err-unauthorized)
    (asserts! (not (get is-closed position-data)) err-position-closed)
    (asserts! (> price u0) err-invalid-price)
    (asserts! (> quantity u0) err-invalid-quantity)
    
    ;; Record DCA entry
    (map-set dca-history
      { position-id: position-id, dca-index: new-dca-count }
      {
        price: price,
        quantity: quantity,
        timestamp: timestamp,
        total-cost: additional-cost
      }
    )
    
    ;; Update position with new averages
    (map-set positions
      { position-id: position-id }
      (merge position-data
        {
          entry-price: new-avg-price,
          quantity: new-total-qty,
          initial-investment: new-total-investment,
          dca-count: new-dca-count,
          current-value: (* (get current-price position-data) new-total-qty)
        }
      )
    )
    
    (ok new-dca-count)
  )
)

;; Close position
(define-public (close-position (position-id uint) (exit-price uint) (timestamp uint))
  (let
    (
      (position-data (unwrap! (map-get? positions { position-id: position-id }) err-not-found))
      (caller tx-sender)
      (hold-time (- timestamp (get entry-timestamp position-data)))
    )
    (asserts! (is-eq caller (get user position-data)) err-unauthorized)
    (asserts! (not (get is-closed position-data)) err-position-closed)
    (asserts! (> exit-price u0) err-invalid-price)
    
    ;; Mark position as closed
    (map-set positions
      { position-id: position-id }
      (merge position-data 
        { 
          is-closed: true,
          current-price: exit-price,
          last-update: timestamp
        }
      )
    )
    
    ;; Update user cope metrics with hold time
    (finalize-position-metrics caller hold-time (get loss-percentage position-data))
    
    ;; Decrement active count
    (let
      (
        (user-pos-data (get-user-positions caller))
      )
      (map-set user-positions
        { user: caller }
        (merge user-pos-data
          { active-count: (- (get active-count user-pos-data) u1) }
        )
      )
    )
    
    (ok true)
  )
)

;; Private functions

;; Update cope metrics on price change
(define-private (update-cope-metrics-on-price-change (user principal) (loss-pct uint))
  (let
    (
      (current-metrics (unwrap-panic (map-get? cope-metrics { user: user })))
      (new-max-drawdown (if (> loss-pct (get max-drawdown current-metrics))
                           loss-pct
                           (get max-drawdown current-metrics)))
      (new-hope (unwrap-panic (calculate-hope-index loss-pct)))
    )
    (map-set cope-metrics
      { user: user }
      (merge current-metrics
        {
          max-drawdown: new-max-drawdown,
          hope-index: new-hope,
          total-sessions: (+ (get total-sessions current-metrics) u1)
        }
      )
    )
    (var-set total-cope-sessions (+ (var-get total-cope-sessions) u1))
  )
)

;; Finalize metrics when closing position
(define-private (finalize-position-metrics (user principal) (hold-time uint) (final-loss-pct uint))
  (let
    (
      (current-metrics (unwrap-panic (map-get? cope-metrics { user: user })))
      (new-avg-hold (/ (+ (* (get average-hold-time current-metrics) 
                            (get total-sessions current-metrics))
                         hold-time)
                       (+ (get total-sessions current-metrics) u1)))
      (is-recovery (< final-loss-pct u100))
      (new-diamond-score (unwrap-panic (calculate-diamond-hands-score 
                                        hold-time 
                                        (get max-drawdown current-metrics))))
    )
    (map-set cope-metrics
      { user: user }
      (merge current-metrics
        {
          average-hold-time: new-avg-hold,
          recovery-count: (if is-recovery 
                             (+ (get recovery-count current-metrics) u1)
                             (get recovery-count current-metrics)),
          diamond-hands-score: new-diamond-score
        }
      )
    )
  )
)

;; Update asset loss metrics
(define-private (update-asset-loss-metrics (asset-name (string-ascii 64)) (loss-pct uint))
  (match (map-get? asset-performance { asset-name: asset-name })
    perf-data
    (let
      (
        (new-avg (/ (+ (* (get average-loss perf-data) (get total-holders perf-data))
                      loss-pct)
                   (get total-holders perf-data)))
        (new-worst (if (> loss-pct (get worst-loss perf-data))
                      loss-pct
                      (get worst-loss perf-data)))
      )
      (map-set asset-performance
        { asset-name: asset-name }
        (merge perf-data
          {
            average-loss: new-avg,
            worst-loss: new-worst
          }
        )
      )
    )
    false
  )
)

;; Admin functions

;; Deactivate contract
(define-public (deactivate-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active false)
    (ok true)
  )
)

;; Activate contract
(define-public (activate-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active true)
    (ok true)
  )
)

;; title: bear-market-cope-generator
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

