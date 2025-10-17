;; Patent Valuation Engine
;; Values intellectual property assets using market data and comparable transactions,
;; assessing patent strength, calculating licensing potential, tracking market dynamics, and providing valuation reports

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u300))
(define-constant ERR_PATENT_NOT_FOUND (err u301))
(define-constant ERR_INVALID_DATA (err u302))
(define-constant ERR_PATENT_EXISTS (err u303))
(define-constant ERR_INSUFFICIENT_COMPARABLES (err u304))
(define-constant ERR_MARKET_DATA_STALE (err u305))
(define-constant ERR_PATENT_EXPIRED (err u306))
(define-constant ERR_INVALID_METHODOLOGY (err u307))
(define-constant ERR_VALUATION_LOCKED (err u308))
(define-constant ERR_INVALID_TECHNOLOGY (err u309))
(define-constant ERR_COMPARABLE_NOT_FOUND (err u310))

;; Data Variables
(define-data-var valuation-counter uint u0)
(define-data-var total-market-value uint u0)
(define-data-var active-valuations uint u0)
(define-data-var market-data-timestamp uint u0)

;; Data Maps
(define-map patent-registry
    { patent-id: (string-ascii 50) }
    {
        owner: principal,
        title: (string-ascii 200),
        technology-field: (string-ascii 100),
        filing-date: uint,
        grant-date: uint,
        expiry-date: uint,
        jurisdiction: (string-ascii 50),
        claims-count: uint,
        forward-citations: uint,
        backward-citations: uint,
        family-size: uint,
        status: (string-ascii 20),
        registered-at: uint
    }
)

(define-map patent-valuations
    { valuation-id: uint }
    {
        patent-id: (string-ascii 50),
        valuator: principal,
        valuation-date: uint,
        market-value: uint,
        income-value: uint,
        cost-value: uint,
        fair-value: uint,
        confidence-score: uint,
        methodology: (string-ascii 50),
        licensing-potential: uint,
        competitive-strength: uint,
        market-coverage: uint,
        status: (string-ascii 20),
        created-at: uint
    }
)

(define-map comparable-transactions
    { transaction-id: uint }
    {
        patent-id: (string-ascii 50),
        transaction-type: (string-ascii 30),
        technology-field: (string-ascii 100),
        transaction-value: uint,
        transaction-date: uint,
        licensing-terms: uint,
        royalty-rate: uint,
        deal-multiple: uint,
        market-context: (string-ascii 200),
        verified: bool,
        added-by: principal
    }
)

(define-map market-intelligence
    { tech-field: (string-ascii 100), period: uint }
    {
        average-valuation: uint,
        median-valuation: uint,
        transaction-volume: uint,
        average-royalty-rate: uint,
        market-growth-rate: uint,
        competitive-intensity: uint,
        technology-maturity: uint,
        last-updated: uint
    }
)

(define-map patent-strength-metrics
    { patent-id: (string-ascii 50) }
    {
        novelty-score: uint,
        non-obviousness-score: uint,
        utility-score: uint,
        claim-scope: uint,
        citation-impact: uint,
        litigation-risk: uint,
        enforceability-score: uint,
        commercial-relevance: uint
    }
)

(define-map licensing-potential
    { patent-id: (string-ascii 50) }
    {
        market-demand: uint,
        competitive-alternatives: uint,
        implementation-complexity: uint,
        standard-essentiality: uint,
        geographic-coverage: uint,
        remaining-life: uint,
        monetization-readiness: uint,
        estimated-annual-revenue: uint
    }
)

;; Authorization Functions
(define-private (is-authorized (user principal))
    (is-eq user CONTRACT_OWNER)
)

(define-private (is-patent-owner (patent-id (string-ascii 50)) (user principal))
    (match (map-get? patent-registry { patent-id: patent-id })
        patent (is-eq (get owner patent) user)
        false
    )
)

;; Utility Functions
(define-private (calculate-weighted-average (market-val uint) (income-val uint) (cost-val uint))
    (/ (+ (* market-val u40) (* income-val u35) (* cost-val u25)) u100)
)

(define-private (calculate-confidence-score (comparables-count uint) (data-quality uint) (methodology-strength uint))
    (let ((base-confidence (/ (+ (* comparables-count u10) (* data-quality u60) (* methodology-strength u30)) u100)))
        (if (> base-confidence u100) u100 base-confidence)
    )
)

(define-private (is-patent-active (expiry-date uint))
    (> expiry-date block-height)
)

(define-private (calculate-remaining-life (expiry-date uint))
    (if (> expiry-date block-height)
        (- expiry-date block-height)
        u0
    )
)

;; Public Functions

;; Register a new patent
(define-public (register-patent
    (patent-id (string-ascii 50))
    (title (string-ascii 200))
    (technology-field (string-ascii 100))
    (filing-date uint)
    (grant-date uint)
    (expiry-date uint)
    (jurisdiction (string-ascii 50))
    (claims-count uint)
    )
    (begin
        (asserts! (is-none (map-get? patent-registry { patent-id: patent-id })) ERR_PATENT_EXISTS)
        (asserts! (> expiry-date block-height) ERR_PATENT_EXPIRED)
        (asserts! (< filing-date grant-date) ERR_INVALID_DATA)
        
        (map-set patent-registry
            { patent-id: patent-id }
            {
                owner: tx-sender,
                title: title,
                technology-field: technology-field,
                filing-date: filing-date,
                grant-date: grant-date,
                expiry-date: expiry-date,
                jurisdiction: jurisdiction,
                claims-count: claims-count,
                forward-citations: u0,
                backward-citations: u0,
                family-size: u1,
                status: "active",
                registered-at: block-height
            }
        )
        
        (print { event: "patent-registered", patent-id: patent-id, owner: tx-sender })
        (ok true)
    )
)

;; Create patent valuation
(define-public (create-valuation
    (patent-id (string-ascii 50))
    (market-value uint)
    (income-value uint)
    (cost-value uint)
    (methodology (string-ascii 50))
    )
    (let (
        (valuation-id (+ (var-get valuation-counter) u1))
        (patent-info (unwrap! (map-get? patent-registry { patent-id: patent-id }) ERR_PATENT_NOT_FOUND))
        (fair-value (calculate-weighted-average market-value income-value cost-value))
        (confidence (calculate-confidence-score u5 u80 u90))
    )
        (asserts! (is-patent-owner patent-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-patent-active (get expiry-date patent-info)) ERR_PATENT_EXPIRED)
        (asserts! (> market-value u0) ERR_INVALID_DATA)
        
        (var-set valuation-counter valuation-id)
        (var-set total-market-value (+ (var-get total-market-value) fair-value))
        (var-set active-valuations (+ (var-get active-valuations) u1))
        
        (map-set patent-valuations
            { valuation-id: valuation-id }
            {
                patent-id: patent-id,
                valuator: tx-sender,
                valuation-date: block-height,
                market-value: market-value,
                income-value: income-value,
                cost-value: cost-value,
                fair-value: fair-value,
                confidence-score: confidence,
                methodology: methodology,
                licensing-potential: u0,
                competitive-strength: u0,
                market-coverage: u0,
                status: "active",
                created-at: block-height
            }
        )
        
        (print { event: "valuation-created", valuation-id: valuation-id, patent-id: patent-id, fair-value: fair-value })
        (ok valuation-id)
    )
)

;; Add comparable transaction
(define-public (add-comparable-transaction
    (patent-id (string-ascii 50))
    (transaction-type (string-ascii 30))
    (technology-field (string-ascii 100))
    (transaction-value uint)
    (transaction-date uint)
    (royalty-rate uint)
    )
    (let (
        (transaction-id (+ (var-get valuation-counter) u1000))
        (deal-multiple (if (> transaction-value u0) (/ transaction-value u1000) u0))
    )
        (asserts! (> transaction-value u0) ERR_INVALID_DATA)
        (asserts! (<= transaction-date block-height) ERR_INVALID_DATA)
        
        (map-set comparable-transactions
            { transaction-id: transaction-id }
            {
                patent-id: patent-id,
                transaction-type: transaction-type,
                technology-field: technology-field,
                transaction-value: transaction-value,
                transaction-date: transaction-date,
                licensing-terms: u0,
                royalty-rate: royalty-rate,
                deal-multiple: deal-multiple,
                market-context: "Market transaction",
                verified: false,
                added-by: tx-sender
            }
        )
        
        (print { event: "comparable-added", transaction-id: transaction-id, patent-id: patent-id })
        (ok transaction-id)
    )
)

;; Update patent strength metrics
(define-public (update-strength-metrics
    (patent-id (string-ascii 50))
    (novelty-score uint)
    (non-obviousness-score uint)
    (utility-score uint)
    (claim-scope uint)
    )
    (let (
        (patent-info (unwrap! (map-get? patent-registry { patent-id: patent-id }) ERR_PATENT_NOT_FOUND))
        (citation-impact (+ (get forward-citations patent-info) (get backward-citations patent-info)))
    )
        (asserts! (is-patent-owner patent-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (and (<= novelty-score u100) (<= non-obviousness-score u100)) ERR_INVALID_DATA)
        
        (map-set patent-strength-metrics
            { patent-id: patent-id }
            {
                novelty-score: novelty-score,
                non-obviousness-score: non-obviousness-score,
                utility-score: utility-score,
                claim-scope: claim-scope,
                citation-impact: citation-impact,
                litigation-risk: u20,
                enforceability-score: (/ (+ novelty-score non-obviousness-score) u2),
                commercial-relevance: utility-score
            }
        )
        
        (print { event: "strength-metrics-updated", patent-id: patent-id })
        (ok true)
    )
)

;; Calculate licensing potential
(define-public (calculate-licensing-potential
    (patent-id (string-ascii 50))
    (market-demand uint)
    (competitive-alternatives uint)
    (standard-essentiality uint)
    )
    (let (
        (patent-info (unwrap! (map-get? patent-registry { patent-id: patent-id }) ERR_PATENT_NOT_FOUND))
        (remaining-life (calculate-remaining-life (get expiry-date patent-info)))
        (annual-revenue (/ (* market-demand u1000) (+ competitive-alternatives u1)))
    )
        (asserts! (is-patent-owner patent-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (<= market-demand u100) ERR_INVALID_DATA)
        
        (map-set licensing-potential
            { patent-id: patent-id }
            {
                market-demand: market-demand,
                competitive-alternatives: competitive-alternatives,
                implementation-complexity: u50,
                standard-essentiality: standard-essentiality,
                geographic-coverage: u70,
                remaining-life: remaining-life,
                monetization-readiness: (/ (+ market-demand standard-essentiality) u2),
                estimated-annual-revenue: annual-revenue
            }
        )
        
        (print { event: "licensing-potential-calculated", patent-id: patent-id, annual-revenue: annual-revenue })
        (ok annual-revenue)
    )
)

;; Update market intelligence
(define-public (update-market-intelligence (tech-field (string-ascii 100)) (period uint) (average-valuation uint) (median-valuation uint) (transaction-volume uint) (average-royalty-rate uint))
    (begin
        (asserts! (is-authorized tx-sender) ERR_UNAUTHORIZED)
        (asserts! (> average-valuation u0) ERR_INVALID_DATA)
        
        (map-set market-intelligence
            { tech-field: tech-field, period: period }
            {
                average-valuation: average-valuation,
                median-valuation: median-valuation,
                transaction-volume: transaction-volume,
                average-royalty-rate: average-royalty-rate,
                market-growth-rate: u5,
                competitive-intensity: u60,
                technology-maturity: u70,
                last-updated: block-height
            }
        )
        
        (var-set market-data-timestamp block-height)
        
        (print { event: "market-intelligence-updated", tech-field: tech-field, period: period })
        (ok true)
    )
)

;; Update patent citations
(define-public (update-patent-citations (patent-id (string-ascii 50)) (forward-citations uint) (backward-citations uint))
    (let (
        (patent-info (unwrap! (map-get? patent-registry { patent-id: patent-id }) ERR_PATENT_NOT_FOUND))
    )
        (asserts! (is-patent-owner patent-id tx-sender) ERR_UNAUTHORIZED)
        
        (map-set patent-registry
            { patent-id: patent-id }
            (merge patent-info {
                forward-citations: forward-citations,
                backward-citations: backward-citations
            })
        )
        
        (print { event: "citations-updated", patent-id: patent-id, forward: forward-citations, backward: backward-citations })
        (ok true)
    )
)

;; Read-only functions

(define-read-only (get-patent (patent-id (string-ascii 50)))
    (map-get? patent-registry { patent-id: patent-id })
)

(define-read-only (get-valuation (valuation-id uint))
    (map-get? patent-valuations { valuation-id: valuation-id })
)

(define-read-only (get-comparable-transaction (transaction-id uint))
    (map-get? comparable-transactions { transaction-id: transaction-id })
)

(define-read-only (get-strength-metrics (patent-id (string-ascii 50)))
    (map-get? patent-strength-metrics { patent-id: patent-id })
)

(define-read-only (get-licensing-potential (patent-id (string-ascii 50)))
    (map-get? licensing-potential { patent-id: patent-id })
)

(define-read-only (get-market-intelligence (tech-field (string-ascii 100)) (period uint))
    (map-get? market-intelligence { tech-field: tech-field, period: period })
)

(define-read-only (get-total-valuations)
    (var-get valuation-counter)
)

(define-read-only (get-total-market-value)
    (var-get total-market-value)
)

(define-read-only (get-active-valuations)
    (var-get active-valuations)
)

(define-read-only (get-average-market-value)
    (if (> (var-get active-valuations) u0)
        (/ (var-get total-market-value) (var-get active-valuations))
        u0
    )
)
