(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_DATA (err u103))

(define-data-var next-client-id uint u1)
(define-data-var next-policy-id uint u1)
(define-data-var next-commission-id uint u1)

(define-map clients
    { client-id: uint }
    {
        principal: principal,
        name: (string-ascii 100),
        contact-info: (string-ascii 200),
        risk-profile: (string-ascii 50),
        created-at: uint
    }
)

(define-map policies
    { policy-id: uint }
    {
        client-id: uint,
        carrier: (string-ascii 100),
        policy-type: (string-ascii 50),
        premium-amount: uint,
        coverage-limit: uint,
        start-date: uint,
        end-date: uint,
        status: (string-ascii 20)
    }
)

(define-map commissions
    { commission-id: uint }
    {
        policy-id: uint,
        broker: principal,
        amount: uint,
        percentage: uint,
        payment-status: (string-ascii 20),
        earned-date: uint
    }
)

(define-map client-policies
    { client-id: uint }
    { policy-ids: (list 20 uint) }
)

(define-map broker-clients
    { broker: principal }
    { client-ids: (list 100 uint) }
)

(define-public (register-client (client-principal principal) (name (string-ascii 100)) (contact (string-ascii 200)) (risk-profile (string-ascii 50)))
    (let
        (
            (client-id (var-get next-client-id))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (map-set clients
            { client-id: client-id }
            {
                principal: client-principal,
                name: name,
                contact-info: contact,
                risk-profile: risk-profile,
                created-at: stacks-block-height
            }
        )
        (map-set broker-clients
            { broker: tx-sender }
            {
                client-ids: (unwrap-panic (as-max-len?
                    (append (default-to (list) (get client-ids (map-get? broker-clients { broker: tx-sender }))) client-id)
                    u100))
            }
        )
        (var-set next-client-id (+ client-id u1))
        (ok client-id)
    )
)

(define-public (create-policy (client-id uint) (carrier (string-ascii 100)) (policy-type (string-ascii 50)) (premium uint) (coverage uint) (duration uint))
    (let
        (
            (policy-id (var-get next-policy-id))
            (client (unwrap! (map-get? clients { client-id: client-id }) ERR_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (map-set policies
            { policy-id: policy-id }
            {
                client-id: client-id,
                carrier: carrier,
                policy-type: policy-type,
                premium-amount: premium,
                coverage-limit: coverage,
                start-date: stacks-block-height,
                end-date: (+ stacks-block-height duration),
                status: "active"
            }
        )
        (map-set client-policies
            { client-id: client-id }
            {
                policy-ids: (unwrap-panic (as-max-len?
                    (append (default-to (list) (get policy-ids (map-get? client-policies { client-id: client-id }))) policy-id)
                    u20))
            }
        )
        (var-set next-policy-id (+ policy-id u1))
        (ok policy-id)
    )
)

(define-public (record-commission (policy-id uint) (broker principal) (amount uint) (percentage uint))
    (let
        (
            (commission-id (var-get next-commission-id))
            (policy (unwrap! (map-get? policies { policy-id: policy-id }) ERR_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (map-set commissions
            { commission-id: commission-id }
            {
                policy-id: policy-id,
                broker: broker,
                amount: amount,
                percentage: percentage,
                payment-status: "pending",
                earned-date: stacks-block-height
            }
        )
        (var-set next-commission-id (+ commission-id u1))
        (ok commission-id)
    )
)

(define-public (update-policy-status (policy-id uint) (new-status (string-ascii 20)))
    (let
        (
            (policy (unwrap! (map-get? policies { policy-id: policy-id }) ERR_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (map-set policies
            { policy-id: policy-id }
            (merge policy { status: new-status })
        )
        (ok true)
    )
)

(define-public (update-commission-status (commission-id uint) (new-status (string-ascii 20)))
    (let
        (
            (commission (unwrap! (map-get? commissions { commission-id: commission-id }) ERR_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (map-set commissions
            { commission-id: commission-id }
            (merge commission { payment-status: new-status })
        )
        (ok true)
    )
)

(define-read-only (get-client (client-id uint))
    (map-get? clients { client-id: client-id })
)

(define-read-only (get-policy (policy-id uint))
    (map-get? policies { policy-id: policy-id })
)

(define-read-only (get-commission (commission-id uint))
    (map-get? commissions { commission-id: commission-id })
)

(define-read-only (get-client-policies (client-id uint))
    (default-to (list) (get policy-ids (map-get? client-policies { client-id: client-id })))
)

(define-read-only (get-broker-clients (broker principal))
    (default-to (list) (get client-ids (map-get? broker-clients { broker: broker })))
)
