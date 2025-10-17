;; Licensing Optimization Coordinator
;; Optimizes IP licensing strategies and portfolio management, identifying licensing opportunities,
;; coordinating licensing negotiations, tracking licensing revenue, and maximizing IP monetization

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u400))
(define-constant ERR_LICENSE_NOT_FOUND (err u401))
(define-constant ERR_INVALID_TERMS (err u402))
(define-constant ERR_LICENSE_EXPIRED (err u403))
(define-constant ERR_INSUFFICIENT_RIGHTS (err u404))
(define-constant ERR_INVALID_PORTFOLIO (err u405))
(define-constant ERR_NEGOTIATION_FAILED (err u406))
(define-constant ERR_PAYMENT_FAILED (err u407))
(define-constant ERR_LICENSE_ACTIVE (err u408))
(define-constant ERR_INVALID_ROYALTY (err u409))
(define-constant ERR_PORTFOLIO_LOCKED (err u410))
(define-constant ERR_OPPORTUNITY_NOT_FOUND (err u411))

;; Data Variables
(define-data-var license-counter uint u0)
(define-data-var portfolio-counter uint u0)
(define-data-var total-licensing-revenue uint u0)
(define-data-var active-licenses uint u0)

;; Data Maps
(define-map ip-portfolios
    { portfolio-id: uint }
    {
        owner: principal,
        name: (string-ascii 100),
        description: (string-ascii 300),
        patent-count: uint,
        total-value: uint,
        licensing-strategy: (string-ascii 100),
        target-industries: (string-ascii 200),
        monetization-goals: uint,
        active-licenses: uint,
        annual-revenue: uint,
        created-at: uint,
        status: (string-ascii 20)
    }
)

(define-map licensing-agreements
    { license-id: uint }
    {
        portfolio-id: uint,
        licensor: principal,
        licensee: principal,
        patent-ids: (string-ascii 500),
        license-type: (string-ascii 50),
        exclusive: bool,
        territory: (string-ascii 100),
        field-of-use: (string-ascii 200),
        start-date: uint,
        end-date: uint,
        royalty-rate: uint,
        minimum-royalty: uint,
        upfront-payment: uint,
        milestone-payments: uint,
        total-revenue: uint,
        status: (string-ascii 20),
        signed-at: uint
    }
)

(define-map licensing-opportunities
    { opportunity-id: uint }
    {
        portfolio-id: uint,
        target-company: principal,
        patent-ids: (string-ascii 500),
        opportunity-type: (string-ascii 50),
        estimated-value: uint,
        probability-score: uint,
        negotiation-status: (string-ascii 30),
        proposed-terms: (string-ascii 300),
        target-royalty-rate: uint,
        market-potential: uint,
        competitive-analysis: (string-ascii 200),
        identified-at: uint,
        priority-level: uint
    }
)

(define-map royalty-payments
    { payment-id: uint }
    {
        license-id: uint,
        payer: principal,
        recipient: principal,
        payment-period: uint,
        base-amount: uint,
        royalty-amount: uint,
        total-amount: uint,
        payment-date: uint,
        status: (string-ascii 20),
        transaction-hash: (string-ascii 100)
    }
)

(define-map portfolio-analytics
    { portfolio-id: uint }
    {
        total-patents: uint,
        licensed-patents: uint,
        licensing-rate: uint,
        average-royalty-rate: uint,
        total-licensing-revenue: uint,
        roi-percentage: uint,
        market-coverage: uint,
        competitive-strength: uint,
        monetization-efficiency: uint,
        last-updated: uint
    }
)

(define-map negotiation-history
    { negotiation-id: uint }
    {
        opportunity-id: uint,
        negotiator: principal,
        counterparty: principal,
        negotiation-round: uint,
        proposed-terms: (string-ascii 400),
        response-status: (string-ascii 30),
        negotiation-date: uint,
        outcome: (string-ascii 50)
    }
)

;; Authorization Functions
(define-private (is-authorized (user principal))
    (is-eq user CONTRACT_OWNER)
)

(define-private (is-portfolio-owner (portfolio-id uint) (user principal))
    (match (map-get? ip-portfolios { portfolio-id: portfolio-id })
        portfolio (is-eq (get owner portfolio) user)
        false
    )
)

(define-private (is-license-party (license-id uint) (user principal))
    (match (map-get? licensing-agreements { license-id: license-id })
        license (or (is-eq (get licensor license) user) (is-eq (get licensee license) user))
        false
    )
)

;; Utility Functions
(define-private (calculate-licensing-rate (licensed-patents uint) (total-patents uint))
    (if (> total-patents u0)
        (/ (* licensed-patents u100) total-patents)
        u0
    )
)

(define-private (calculate-roi (revenue uint) (investment uint))
    (if (> investment u0)
        (/ (* (- revenue investment) u100) investment)
        u0
    )
)

(define-private (is-license-active (start-date uint) (end-date uint))
    (and (>= block-height start-date) (< block-height end-date))
)

(define-private (calculate-annual-revenue (total-revenue uint) (license-duration uint))
    (if (> license-duration u0)
        (/ (* total-revenue u365) license-duration)
        u0
    )
)

;; Public Functions

;; Create IP portfolio
(define-public (create-portfolio
    (name (string-ascii 100))
    (description (string-ascii 300))
    (patent-count uint)
    (licensing-strategy (string-ascii 100))
    (target-industries (string-ascii 200))
    (monetization-goals uint)
    )
    (let (
        (portfolio-id (+ (var-get portfolio-counter) u1))
    )
        (asserts! (> patent-count u0) ERR_INVALID_PORTFOLIO)
        (asserts! (> monetization-goals u0) ERR_INVALID_TERMS)
        
        (var-set portfolio-counter portfolio-id)
        
        (map-set ip-portfolios
            { portfolio-id: portfolio-id }
            {
                owner: tx-sender,
                name: name,
                description: description,
                patent-count: patent-count,
                total-value: u0,
                licensing-strategy: licensing-strategy,
                target-industries: target-industries,
                monetization-goals: monetization-goals,
                active-licenses: u0,
                annual-revenue: u0,
                created-at: block-height,
                status: "active"
            }
        )
        
        (map-set portfolio-analytics
            { portfolio-id: portfolio-id }
            {
                total-patents: patent-count,
                licensed-patents: u0,
                licensing-rate: u0,
                average-royalty-rate: u0,
                total-licensing-revenue: u0,
                roi-percentage: u0,
                market-coverage: u0,
                competitive-strength: u0,
                monetization-efficiency: u0,
                last-updated: block-height
            }
        )
        
        (print { event: "portfolio-created", portfolio-id: portfolio-id, owner: tx-sender })
        (ok portfolio-id)
    )
)

;; Create licensing agreement
(define-public (create-licensing-agreement
    (portfolio-id uint)
    (licensee principal)
    (patent-ids (string-ascii 500))
    (license-type (string-ascii 50))
    (exclusive bool)
    (territory (string-ascii 100))
    (field-of-use (string-ascii 200))
    (end-date uint)
    (royalty-rate uint)
    (upfront-payment uint)
    )
    (let (
        (license-id (+ (var-get license-counter) u1))
        (portfolio (unwrap! (map-get? ip-portfolios { portfolio-id: portfolio-id }) ERR_INVALID_PORTFOLIO))
    )
        (asserts! (is-portfolio-owner portfolio-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (> end-date block-height) ERR_INVALID_TERMS)
        (asserts! (and (> royalty-rate u0) (<= royalty-rate u50)) ERR_INVALID_ROYALTY)
        
        (var-set license-counter license-id)
        (var-set active-licenses (+ (var-get active-licenses) u1))
        
        (map-set licensing-agreements
            { license-id: license-id }
            {
                portfolio-id: portfolio-id,
                licensor: tx-sender,
                licensee: licensee,
                patent-ids: patent-ids,
                license-type: license-type,
                exclusive: exclusive,
                territory: territory,
                field-of-use: field-of-use,
                start-date: block-height,
                end-date: end-date,
                royalty-rate: royalty-rate,
                minimum-royalty: u0,
                upfront-payment: upfront-payment,
                milestone-payments: u0,
                total-revenue: upfront-payment,
                status: "active",
                signed-at: block-height
            }
        )
        
        (var-set total-licensing-revenue (+ (var-get total-licensing-revenue) upfront-payment))
        
        (print { event: "license-created", license-id: license-id, licensee: licensee, portfolio-id: portfolio-id })
        (ok license-id)
    )
)

;; Identify licensing opportunity
(define-public (identify-opportunity
    (portfolio-id uint)
    (target-company principal)
    (patent-ids (string-ascii 500))
    (opportunity-type (string-ascii 50))
    (estimated-value uint)
    (target-royalty-rate uint)
    )
    (let (
        (opportunity-id (+ (var-get license-counter) u2000))
        (probability-score (if (> estimated-value u50000) u80 u60))
    )
        (asserts! (is-portfolio-owner portfolio-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (> estimated-value u0) ERR_INVALID_TERMS)
        
        (map-set licensing-opportunities
            { opportunity-id: opportunity-id }
            {
                portfolio-id: portfolio-id,
                target-company: target-company,
                patent-ids: patent-ids,
                opportunity-type: opportunity-type,
                estimated-value: estimated-value,
                probability-score: probability-score,
                negotiation-status: "identified",
                proposed-terms: "Initial opportunity assessment",
                target-royalty-rate: target-royalty-rate,
                market-potential: (/ estimated-value u100),
                competitive-analysis: "Market analysis pending",
                identified-at: block-height,
                priority-level: (if (> estimated-value u100000) u1 u2)
            }
        )
        
        (print { event: "opportunity-identified", opportunity-id: opportunity-id, target-company: target-company })
        (ok opportunity-id)
    )
)

;; Process royalty payment
(define-public (process-royalty-payment
    (license-id uint)
    (payment-period uint)
    (base-amount uint)
    (royalty-amount uint)
    )
    (let (
        (payment-id (+ (var-get license-counter) u3000))
        (license (unwrap! (map-get? licensing-agreements { license-id: license-id }) ERR_LICENSE_NOT_FOUND))
        (total-amount (+ base-amount royalty-amount))
    )
        (asserts! (is-license-party license-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status license) "active") ERR_LICENSE_EXPIRED)
        (asserts! (> total-amount u0) ERR_INVALID_TERMS)
        
        (map-set royalty-payments
            { payment-id: payment-id }
            {
                license-id: license-id,
                payer: (get licensee license),
                recipient: (get licensor license),
                payment-period: payment-period,
                base-amount: base-amount,
                royalty-amount: royalty-amount,
                total-amount: total-amount,
                payment-date: block-height,
                status: "completed",
                transaction-hash: "blockchain-tx-hash"
            }
        )
        
        ;; Update license total revenue
        (map-set licensing-agreements
            { license-id: license-id }
            (merge license { total-revenue: (+ (get total-revenue license) total-amount) })
        )
        
        (var-set total-licensing-revenue (+ (var-get total-licensing-revenue) total-amount))
        
        (print { event: "royalty-payment-processed", payment-id: payment-id, license-id: license-id, amount: total-amount })
        (ok payment-id)
    )
)

;; Update portfolio analytics
(define-public (update-portfolio-analytics (portfolio-id uint) (licensed-patents uint) (portfolio-licensing-revenue uint) (market-coverage uint))
    (let (
        (portfolio (unwrap! (map-get? ip-portfolios { portfolio-id: portfolio-id }) ERR_INVALID_PORTFOLIO))
        (current-analytics (unwrap! (map-get? portfolio-analytics { portfolio-id: portfolio-id }) ERR_INVALID_PORTFOLIO))
        (licensing-rate (calculate-licensing-rate licensed-patents (get patent-count portfolio)))
        (roi (calculate-roi portfolio-licensing-revenue (get monetization-goals portfolio)))
    )
        (asserts! (is-portfolio-owner portfolio-id tx-sender) ERR_UNAUTHORIZED)
        
        (map-set portfolio-analytics
            { portfolio-id: portfolio-id }
            (merge current-analytics {
                licensed-patents: licensed-patents,
                licensing-rate: licensing-rate,
                total-licensing-revenue: portfolio-licensing-revenue,
                roi-percentage: roi,
                market-coverage: market-coverage,
                monetization-efficiency: (/ (* licensing-rate market-coverage) u100),
                last-updated: block-height
            })
        )
        
        (print { event: "analytics-updated", portfolio-id: portfolio-id, licensing-rate: licensing-rate })
        (ok true)
    )
)

;; Initiate negotiation
(define-public (initiate-negotiation
    (opportunity-id uint)
    (counterparty principal)
    (proposed-terms (string-ascii 400))
    )
    (let (
        (negotiation-id (+ (var-get license-counter) u4000))
        (opportunity (unwrap! (map-get? licensing-opportunities { opportunity-id: opportunity-id }) ERR_OPPORTUNITY_NOT_FOUND))
    )
        (asserts! (is-portfolio-owner (get portfolio-id opportunity) tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get negotiation-status opportunity) "identified") ERR_NEGOTIATION_FAILED)
        
        (map-set negotiation-history
            { negotiation-id: negotiation-id }
            {
                opportunity-id: opportunity-id,
                negotiator: tx-sender,
                counterparty: counterparty,
                negotiation-round: u1,
                proposed-terms: proposed-terms,
                response-status: "pending",
                negotiation-date: block-height,
                outcome: "in-progress"
            }
        )
        
        ;; Update opportunity status
        (map-set licensing-opportunities
            { opportunity-id: opportunity-id }
            (merge opportunity { negotiation-status: "negotiating" })
        )
        
        (print { event: "negotiation-initiated", negotiation-id: negotiation-id, opportunity-id: opportunity-id })
        (ok negotiation-id)
    )
)

;; Optimize licensing strategy
(define-public (optimize-licensing-strategy
    (portfolio-id uint)
    (new-strategy (string-ascii 100))
    (target-industries (string-ascii 200))
    (revenue-goals uint)
    )
    (let (
        (portfolio (unwrap! (map-get? ip-portfolios { portfolio-id: portfolio-id }) ERR_INVALID_PORTFOLIO))
    )
        (asserts! (is-portfolio-owner portfolio-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (> revenue-goals u0) ERR_INVALID_TERMS)
        
        (map-set ip-portfolios
            { portfolio-id: portfolio-id }
            (merge portfolio {
                licensing-strategy: new-strategy,
                target-industries: target-industries,
                monetization-goals: revenue-goals
            })
        )
        
        (print { event: "strategy-optimized", portfolio-id: portfolio-id, new-strategy: new-strategy })
        (ok true)
    )
)

;; Read-only functions

(define-read-only (get-portfolio (portfolio-id uint))
    (map-get? ip-portfolios { portfolio-id: portfolio-id })
)

(define-read-only (get-license (license-id uint))
    (map-get? licensing-agreements { license-id: license-id })
)

(define-read-only (get-opportunity (opportunity-id uint))
    (map-get? licensing-opportunities { opportunity-id: opportunity-id })
)

(define-read-only (get-portfolio-analytics (portfolio-id uint))
    (map-get? portfolio-analytics { portfolio-id: portfolio-id })
)

(define-read-only (get-royalty-payment (payment-id uint))
    (map-get? royalty-payments { payment-id: payment-id })
)

(define-read-only (get-negotiation (negotiation-id uint))
    (map-get? negotiation-history { negotiation-id: negotiation-id })
)

(define-read-only (get-total-portfolios)
    (var-get portfolio-counter)
)

(define-read-only (get-total-licenses)
    (var-get license-counter)
)

(define-read-only (get-total-licensing-revenue)
    (var-get total-licensing-revenue)
)

(define-read-only (get-active-licenses)
    (var-get active-licenses)
)

(define-read-only (get-average-license-value)
    (if (> (var-get active-licenses) u0)
        (/ (var-get total-licensing-revenue) (var-get active-licenses))
        u0
    )
)
