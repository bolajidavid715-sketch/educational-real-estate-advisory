(define-constant err-invalid-amount (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-property-not-found (err u102))
(define-constant err-invalid-status (err u103))

(define-data-var property-counter uint u0)

(define-map facility-properties
  { property-id: uint }
  {
    advisor: principal,
    property-address: (string-ascii 80),
    property-type: (string-ascii 30),
    square-footage: uint,
    acquisition-status: (string-ascii 20),
    valuation: uint
  }
)

(define-map lease-agreements
  { property-id: uint, lease-id: uint }
  {
    tenant-name: (string-ascii 50),
    lease-term-months: uint,
    monthly-rent: uint,
    negotiation-status: (string-ascii 20)
  }
)

(define-map space-allocations
  { property-id: uint, space-id: uint }
  {
    department-name: (string-ascii 40),
    allocated-sqft: uint,
    utilization-rate: uint,
    planning-notes: (string-ascii 80)
  }
)

(define-map portfolio-metrics
  { property-id: uint }
  {
    total-annual-cost: uint,
    occupancy-rate: uint,
    maintenance-reserve: uint,
    last-update: uint
  }
)

(define-public (register-property
  (address (string-ascii 80))
  (prop-type (string-ascii 30))
  (sqft uint)
  (valuation uint))
  (let ((property-id (var-get property-counter)))
    (asserts! (> sqft u0) err-invalid-amount)
    (asserts! (> valuation u0) err-invalid-amount)
    (map-set facility-properties
      { property-id: property-id }
      {
        advisor: tx-sender,
        property-address: address,
        property-type: prop-type,
        square-footage: sqft,
        acquisition-status: "identified",
        valuation: valuation
      }
    )
    (map-set portfolio-metrics
      { property-id: property-id }
      {
        total-annual-cost: u0,
        occupancy-rate: u0,
        maintenance-reserve: u0,
        last-update: burn-block-height
      }
    )
    (var-set property-counter (+ property-id u1))
    (ok property-id)
  )
)

(define-public (log-lease-negotiation
  (property-id uint)
  (lease-id uint)
  (tenant (string-ascii 50))
  (months uint)
  (monthly-cost uint))
  (let ((property (map-get? facility-properties { property-id: property-id })))
    (asserts! (is-some property) err-property-not-found)
    (asserts! (is-eq tx-sender (get advisor (unwrap-panic property))) err-unauthorized)
    (asserts! (> months u0) err-invalid-amount)
    (map-set lease-agreements
      { property-id: property-id, lease-id: lease-id }
      {
        tenant-name: tenant,
        lease-term-months: months,
        monthly-rent: monthly-cost,
        negotiation-status: "negotiating"
      }
    )
    (ok true)
  )
)

(define-public (plan-space-allocation
  (property-id uint)
  (space-id uint)
  (department (string-ascii 40))
  (allocated-sqft uint)
  (utilization uint)
  (notes (string-ascii 80)))
  (let ((property (map-get? facility-properties { property-id: property-id })))
    (asserts! (is-some property) err-property-not-found)
    (asserts! (is-eq tx-sender (get advisor (unwrap-panic property))) err-unauthorized)
    (asserts! (and (>= utilization u0) (<= utilization u100)) err-invalid-amount)
    (map-set space-allocations
      { property-id: property-id, space-id: space-id }
      {
        department-name: department,
        allocated-sqft: allocated-sqft,
        utilization-rate: utilization,
        planning-notes: notes
      }
    )
    (ok true)
  )
)

(define-public (update-portfolio-metrics
  (property-id uint)
  (annual-cost uint)
  (occupancy-rate uint)
  (maintenance-reserve uint))
  (let ((property (map-get? facility-properties { property-id: property-id }))
        (metrics (map-get? portfolio-metrics { property-id: property-id })))
    (asserts! (is-some property) err-property-not-found)
    (asserts! (is-some metrics) err-property-not-found)
    (asserts! (is-eq tx-sender (get advisor (unwrap-panic property))) err-unauthorized)
    (asserts! (and (>= occupancy-rate u0) (<= occupancy-rate u100)) err-invalid-amount)
    (map-set portfolio-metrics
      { property-id: property-id }
      {
        total-annual-cost: annual-cost,
        occupancy-rate: occupancy-rate,
        maintenance-reserve: maintenance-reserve,
        last-update: burn-block-height
      }
    )
    (ok true)
  )
)

(define-public (finalize-lease
  (property-id uint)
  (lease-id uint))
  (let ((lease (map-get? lease-agreements { property-id: property-id, lease-id: lease-id }))
        (property (map-get? facility-properties { property-id: property-id })))
    (asserts! (is-some lease) err-property-not-found)
    (asserts! (is-some property) err-property-not-found)
    (asserts! (is-eq tx-sender (get advisor (unwrap-panic property))) err-unauthorized)
    (map-set lease-agreements
      { property-id: property-id, lease-id: lease-id }
      (merge (unwrap-panic lease) { negotiation-status: "finalized" })
    )
    (ok true)
  )
)

(define-read-only (get-property (property-id uint))
  (map-get? facility-properties { property-id: property-id })
)

(define-read-only (get-lease (property-id uint) (lease-id uint))
  (map-get? lease-agreements { property-id: property-id, lease-id: lease-id })
)

(define-read-only (get-space-allocation (property-id uint) (space-id uint))
  (map-get? space-allocations { property-id: property-id, space-id: space-id })
)

(define-read-only (get-portfolio-metrics (property-id uint))
  (map-get? portfolio-metrics { property-id: property-id })
)
