(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-CLAIM (err u101))
(define-constant ERR-INVALID-STATUS (err u102))
(define-constant ERR-INTEGRATION-FAILED (err u103))

(define-map claims
  { claim-id: uint }
  { claim-type: uint, amount: uint, status: uint, created-date: uint }
)

(define-map workflow-steps
  { claim-id: uint, step-id: uint }
  { step-type: uint, completed: bool, timestamp: uint }
)

(define-map automation-rules
  { rule-id: uint }
  { trigger-type: uint, action-type: uint, priority: uint }
)

(define-map integration-status
  { claim-id: uint }
  { system-integrated: bool, sync-status: uint, last-update: uint }
)

(define-map performance-metrics
  { metric-id: uint }
  { claims-processed: uint, avg-processing-time: uint, automation-rate: uint }
)

(define-data-var claim-counter uint u0)
(define-data-var total-claims-processed uint u0)
(define-data-var total-claims-amount uint u0)

(define-public (submit-claim (claim-type uint) (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (> claim-type u0) (< claim-type u20)) ERR-INVALID-CLAIM)
    (asserts! (> amount u0) ERR-INVALID-CLAIM)
    (let ((claim-id (var-get claim-counter)))
      (map-set claims
        { claim-id: claim-id }
        { claim-type: claim-type, amount: amount, status: u1, created-date: u1 }
      )
      (var-set claim-counter (+ claim-id u1))
      (var-set total-claims-amount (+ (var-get total-claims-amount) amount))
      (ok claim-id)
    )
  )
)

(define-public (add-workflow-step (claim-id uint) (step-id uint) (step-type uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? claims { claim-id: claim-id })) ERR-INVALID-CLAIM)
    (ok (map-set workflow-steps
      { claim-id: claim-id, step-id: step-id }
      { step-type: step-type, completed: false, timestamp: u1 }
    ))
  )
)

(define-public (complete-workflow-step (claim-id uint) (step-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (if (is-some (map-get? workflow-steps { claim-id: claim-id, step-id: step-id }))
      (begin
        (let ((step (unwrap! (map-get? workflow-steps { claim-id: claim-id, step-id: step-id }) ERR-INVALID-STATUS)))
          (map-set workflow-steps
            { claim-id: claim-id, step-id: step-id }
            { step-type: (get step-type step), completed: true, timestamp: u1 }
          )
        )
        (ok u1)
      )
      ERR-INVALID-STATUS
    )
  )
)

(define-public (register-automation-rule (rule-id uint) (trigger-type uint) (action-type uint) (priority uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (< priority u10) ERR-INVALID-STATUS)
    (ok (map-set automation-rules
      { rule-id: rule-id }
      { trigger-type: trigger-type, action-type: action-type, priority: priority }
    ))
  )
)

(define-public (update-integration-status (claim-id uint) (integrated bool) (sync-status uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (< sync-status u5) ERR-INTEGRATION-FAILED)
    (ok (map-set integration-status
      { claim-id: claim-id }
      { system-integrated: integrated, sync-status: sync-status, last-update: u1 }
    ))
  )
)

(define-public (record-performance-metrics (metric-id uint) (claims-proc uint) (avg-time uint) (auto-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (<= auto-rate u100) ERR-INVALID-STATUS)
    (ok (map-set performance-metrics
      { metric-id: metric-id }
      { claims-processed: claims-proc, avg-processing-time: avg-time, automation-rate: auto-rate }
    ))
  )
)

(define-read-only (get-claim (claim-id uint))
  (map-get? claims { claim-id: claim-id })
)

(define-read-only (get-workflow-step (claim-id uint) (step-id uint))
  (map-get? workflow-steps { claim-id: claim-id, step-id: step-id })
)

(define-read-only (get-automation-rule (rule-id uint))
  (map-get? automation-rules { rule-id: rule-id })
)

(define-read-only (get-integration-data (claim-id uint))
  (map-get? integration-status { claim-id: claim-id })
)

(define-read-only (get-performance-data (metric-id uint))
  (map-get? performance-metrics { metric-id: metric-id })
)

(define-read-only (get-total-processed)
  (var-get total-claims-processed)
)

(define-read-only (get-total-amount)
  (var-get total-claims-amount)
)

