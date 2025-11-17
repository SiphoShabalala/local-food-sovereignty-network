;; Food Sovereignty Coordinator - Local food system management

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid (err u104))

(define-data-var platform-active bool true)
(define-data-var total-farmers uint u0)
(define-data-var total-seeds uint u0)

(define-map farmers principal { name: (string-ascii 100), farm-type: (string-ascii 50), active: bool, produce-types: (string-ascii 200), joined-at: uint })
(define-map seed-library uint { seed-name: (string-ascii 100), variety: (string-ascii 100), keeper: principal, available-quantity: uint, heritage: bool, saved-at: uint })
(define-map food-markets uint { market-name: (string-ascii 100), location: (string-ascii 100), organizer: principal, vendors: uint, scheduled-date: uint, active: bool })
(define-map consumer-connections uint { farmer: principal, consumer: principal, product-type: (string-ascii 50), established-at: uint, active: bool })
(define-map food-security-metrics uint { metric-name: (string-ascii 100), value: uint, community: (string-ascii 100), recorded-at: uint })

(define-read-only (get-farmer (farmer principal)) (ok (map-get? farmers farmer)))
(define-read-only (get-seed (seed-id uint)) (ok (map-get? seed-library seed-id)))
(define-read-only (get-market (market-id uint)) (ok (map-get? food-markets market-id)))
(define-read-only (get-platform-stats) (ok { active: (var-get platform-active), farmers: (var-get total-farmers), seeds: (var-get total-seeds) }))

(define-public (register-farmer (name (string-ascii 100)) (farm-type (string-ascii 50)) (produce-types (string-ascii 200)))
    (begin
        (asserts! (var-get platform-active) err-invalid)
        (map-set farmers tx-sender { name: name, farm-type: farm-type, active: true, produce-types: produce-types, joined-at: stacks-block-height })
        (var-set total-farmers (+ (var-get total-farmers) u1))
        (ok true)))

(define-public (save-seed (seed-name (string-ascii 100)) (variety (string-ascii 100)) (quantity uint) (heritage bool))
    (let ((seed-id (+ (var-get total-seeds) u1)))
        (asserts! (is-some (map-get? farmers tx-sender)) err-not-found)
        (map-set seed-library seed-id { seed-name: seed-name, variety: variety, keeper: tx-sender, available-quantity: quantity, heritage: heritage, saved-at: stacks-block-height })
        (var-set total-seeds seed-id)
        (ok seed-id)))

(define-public (create-food-market (market-name (string-ascii 100)) (location (string-ascii 100)) (scheduled-date uint))
    (let ((market-id (+ (var-get total-seeds) u1)))
        (asserts! (is-some (map-get? farmers tx-sender)) err-not-found)
        (map-set food-markets market-id { market-name: market-name, location: location, organizer: tx-sender, vendors: u0, scheduled-date: scheduled-date, active: true })
        (ok market-id)))

(define-public (connect-farmer-consumer (farmer principal) (product-type (string-ascii 50)))
    (let ((connection-id (+ (var-get total-seeds) u1)))
        (asserts! (is-some (map-get? farmers farmer)) err-not-found)
        (map-set consumer-connections connection-id { farmer: farmer, consumer: tx-sender, product-type: product-type, established-at: stacks-block-height, active: true })
        (ok connection-id)))

(define-public (record-food-security (metric-name (string-ascii 100)) (value uint) (community (string-ascii 100)))
    (let ((metric-id (+ (var-get total-seeds) u1)))
        (map-set food-security-metrics metric-id { metric-name: metric-name, value: value, community: community, recorded-at: stacks-block-height })
        (ok metric-id)))

(define-public (update-seed-quantity (seed-id uint) (new-quantity uint))
    (let ((seed (unwrap! (map-get? seed-library seed-id) err-not-found)))
        (asserts! (is-eq tx-sender (get keeper seed)) err-unauthorized)
        (map-set seed-library seed-id (merge seed { available-quantity: new-quantity }))
        (ok true)))

(define-public (join-market (market-id uint))
    (let ((market (unwrap! (map-get? food-markets market-id) err-not-found)))
        (asserts! (is-some (map-get? farmers tx-sender)) err-not-found)
        (asserts! (get active market) err-invalid)
        (map-set food-markets market-id (merge market { vendors: (+ (get vendors market) u1) }))
        (ok true)))

(define-public (toggle-platform) (begin (asserts! (is-eq tx-sender contract-owner) err-owner-only) (var-set platform-active (not (var-get platform-active))) (ok true)))
