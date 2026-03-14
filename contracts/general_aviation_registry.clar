;; title: general_aviation_registry
;; version: 1.0.0
;; summary: Smart contract for General Aviation Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-REGISTERED u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var total-aircraft uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map aircraft
  { tail-number: (string-ascii 10) }
  {
    owner: principal,
    manufacturer: (string-ascii 50),
    model: (string-ascii 50),
    registration-date: uint,
    airworthiness-cert: bool
  }
)

(define-map pilot-licenses
  { pilot-id: principal }
  {
    license-type: (string-ascii 20),
    rating: (string-ascii 30),
    issued-date: uint,
    expiration-date: uint
  }
)

(define-map maintenance-logs
  { tail-number: (string-ascii 10) }
  {
    last-inspection: uint,
    inspection-type: (string-ascii 30),
    inspector: principal,
    hours-logged: uint
  }
)

(define-read-only (get-aircraft (tail-number (string-ascii 10)))
  (map-get? aircraft { tail-number: tail-number })
)

(define-read-only (get-pilot-license (pilot-id principal))
  (map-get? pilot-licenses { pilot-id: pilot-id })
)

(define-read-only (get-total-aircraft)
  (ok (var-get total-aircraft))
)

(define-public (register-aircraft (tail-number (string-ascii 10)) (manufacturer (string-ascii 50)) (model (string-ascii 50)))
  (let ((existing (map-get? aircraft { tail-number: tail-number })))
    (if (is-some existing)
      (err ERR-ALREADY-REGISTERED)
      (begin
        (map-set aircraft
          { tail-number: tail-number }
          {
            owner: tx-sender,
            manufacturer: manufacturer,
            model: model,
            registration-date: burn-block-height,
            airworthiness-cert: false
          }
        )
        (var-set total-aircraft (+ (var-get total-aircraft) u1))
        (ok true)
      )
    )
  )
)

(define-public (issue-pilot-license (pilot-id principal) (license-type (string-ascii 20)) (rating (string-ascii 30)) (validity-days uint))
  (if (not (is-eq tx-sender (var-get contract-owner)))
    (err ERR-UNAUTHORIZED)
    (begin
      (map-set pilot-licenses
        { pilot-id: pilot-id }
        {
          license-type: license-type,
          rating: rating,
          issued-date: burn-block-height,
          expiration-date: (+ burn-block-height (* validity-days u144))
        }
      )
      (ok true)
    )
  )
)

(define-public (update-airworthiness (tail-number (string-ascii 10)) (is-airworthy bool))
  (let ((aircraft-data (map-get? aircraft { tail-number: tail-number })))
    (if (is-none aircraft-data)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (get owner (unwrap! aircraft-data (err ERR-NOT-FOUND)))))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set aircraft
            { tail-number: tail-number }
            (merge (unwrap! aircraft-data (err ERR-NOT-FOUND)) { airworthiness-cert: is-airworthy })
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (log-maintenance (tail-number (string-ascii 10)) (inspection-type (string-ascii 30)) (hours-logged uint))
  (let ((aircraft-data (map-get? aircraft { tail-number: tail-number })))
    (if (is-none aircraft-data)
      (err ERR-NOT-FOUND)
      (begin
        (map-set maintenance-logs
          { tail-number: tail-number }
          {
            last-inspection: burn-block-height,
            inspection-type: inspection-type,
            inspector: tx-sender,
            hours-logged: hours-logged
          }
        )
        (ok true)
      )
    )
  )
)
