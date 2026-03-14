;; title: fire_truck_maintenance_registry
;; version: 1.0.0
;; summary: Smart contract for Fire Truck Maintenance Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-TRUCK-EXISTS u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-map fire-trucks
  { truck-id: uint }
  {
    name: (string-ascii 100),
    station: (string-ascii 100),
    license-plate: (string-ascii 20),
    registered-at: uint,
    owner: principal
  }
)

(define-map maintenance-records
  { record-id: uint }
  {
    truck-id: uint,
    service-type: (string-ascii 50),
    cost: uint,
    performed-at: uint,
    technician: (string-ascii 100),
    next-service-due: uint
  }
)

(define-data-var next-truck-id uint u1)
(define-data-var next-record-id uint u1)
(define-data-var total-trucks uint u0)

(define-public (register-truck (name (string-ascii 100)) (station (string-ascii 100)) (license-plate (string-ascii 20)))
  (let ((truck-id (var-get next-truck-id)))
    (if (is-none (map-get? fire-trucks { truck-id: truck-id }))
      (begin
        (map-set fire-trucks
          { truck-id: truck-id }
          {
            name: name,
            station: station,
            license-plate: license-plate,
            registered-at: burn-block-height,
            owner: tx-sender
          }
        )
        (var-set next-truck-id (+ truck-id u1))
        (var-set total-trucks (+ (var-get total-trucks) u1))
        (ok truck-id)
      )
      (err ERR-TRUCK-EXISTS)
    )
  )
)

(define-public (add-maintenance-record (truck-id uint) (service-type (string-ascii 50)) (cost uint) (technician (string-ascii 100)) (days-until-next uint))
  (let ((record-id (var-get next-record-id)))
    (match (map-get? fire-trucks { truck-id: truck-id })
      truck-data
      (begin
        (map-set maintenance-records
          { record-id: record-id }
          {
            truck-id: truck-id,
            service-type: service-type,
            cost: cost,
            performed-at: burn-block-height,
            technician: technician,
            next-service-due: (+ burn-block-height days-until-next)
          }
        )
        (var-set next-record-id (+ record-id u1))
        (ok record-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-truck-station (truck-id uint) (new-station (string-ascii 100)))
  (match (map-get? fire-trucks { truck-id: truck-id })
    truck-data
    (if (is-eq (get owner truck-data) tx-sender)
      (begin
        (map-set fire-trucks
          { truck-id: truck-id }
          (merge truck-data { station: new-station })
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-truck-info (truck-id uint))
  (map-get? fire-trucks { truck-id: truck-id })
)

(define-read-only (get-maintenance-record (record-id uint))
  (map-get? maintenance-records { record-id: record-id })
)

(define-read-only (get-total-trucks)
  (ok (var-get total-trucks))
)
