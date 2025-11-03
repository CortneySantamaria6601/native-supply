;; supply-manager
;; Core contract managing supply operations, state, and access control

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-not-found (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-supply (err u104))
(define-constant err-supply-locked (err u105))
(define-constant err-already-exists (err u106))
(define-constant err-invalid-status (err u107))

;; Role constants
(define-constant role-admin u1)
(define-constant role-manager u2)
(define-constant role-operator u3)

;; Data Variables
(define-data-var total-supply uint u0)
(define-data-var supply-counter uint u0)
(define-data-var min-supply-threshold uint u1000)
(define-data-var emergency-shutdown bool false)

;; Data Maps
(define-map supply-items
  uint
  {
    name: (string-ascii 50),
    quantity: uint,
    reserved: uint,
    unit-price: uint,
    supplier: principal,
    status: (string-ascii 20),
    created-at: uint,
    last-updated: uint
  }
)

(define-map user-roles
  principal
  { role: uint, active: bool }
)

(define-map supply-reservations
  { item-id: uint, requester: principal }
  {
    amount: uint,
    reserved-at: uint,
    expires-at: uint,
    fulfilled: bool
  }
)

(define-map supplier-inventory
  principal
  {
    total-items: uint,
    total-quantity: uint,
    reputation-score: uint
  }
)

(define-map supply-operations-log
  uint
  {
    operation-type: (string-ascii 20),
    item-id: uint,
    operator: principal,
    amount: uint,
    timestamp: uint
  }
)

;; Private Functions
(define-private (has-role (user principal) (required-role uint))
  (match (map-get? user-roles user)
    role-data
      (and
        (get active role-data)
        (<= required-role (get role role-data))
      )
    false
  )
)

(define-private (calculate-available-quantity (total uint) (reserved uint))
  (if (>= total reserved)
    (- total reserved)
    u0
  )
)

;; Read Only Functions
(define-read-only (get-supply-item (item-id uint))
  (map-get? supply-items item-id)
)

(define-read-only (get-user-role (user principal))
  (map-get? user-roles user)
)

(define-read-only (get-reservation (item-id uint) (requester principal))
  (map-get? supply-reservations { item-id: item-id, requester: requester })
)

(define-read-only (get-supplier-info (supplier principal))
  (map-get? supplier-inventory supplier)
)

(define-read-only (get-total-supply)
  (var-get total-supply)
)

(define-read-only (get-supply-count)
  (var-get supply-counter)
)

(define-read-only (get-min-threshold)
  (var-get min-supply-threshold)
)

(define-read-only (is-emergency-shutdown)
  (var-get emergency-shutdown)
)

(define-read-only (get-available-quantity (item-id uint))
  (match (get-supply-item item-id)
    item-data
      (ok (calculate-available-quantity 
        (get quantity item-data)
        (get reserved item-data)
      ))
    err-not-found
  )
)

;; Public Functions
(define-public (assign-role (user principal) (role uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= role u1) (<= role u3)) err-invalid-status)
    
    (map-set user-roles user {
      role: role,
      active: true
    })
    
    (ok true)
  )
)

(define-public (revoke-role (user principal))
  (let
    (
      (role-data (unwrap! (get-user-role user) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set user-roles user
      (merge role-data { active: false })
    )
    
    (ok true)
  )
)

(define-public (add-supply-item
  (name (string-ascii 50))
  (quantity uint)
  (unit-price uint)
)
  (let
    (
      (item-id (+ (var-get supply-counter) u1))
      (supplier-info (default-to 
        { total-items: u0, total-quantity: u0, reputation-score: u100 }
        (get-supplier-info tx-sender)
      ))
    )
    (asserts! (not (var-get emergency-shutdown)) err-supply-locked)
    (asserts! (has-role tx-sender role-operator) err-not-authorized)
    (asserts! (> quantity u0) err-invalid-amount)
    
    (map-set supply-items item-id {
      name: name,
      quantity: quantity,
      reserved: u0,
      unit-price: unit-price,
      supplier: tx-sender,
      status: "active",
      created-at: stacks-block-height,
      last-updated: stacks-block-height
    })
    
    (map-set supplier-inventory tx-sender {
      total-items: (+ (get total-items supplier-info) u1),
      total-quantity: (+ (get total-quantity supplier-info) quantity),
      reputation-score: (get reputation-score supplier-info)
    })
    
    (var-set supply-counter item-id)
    (var-set total-supply (+ (var-get total-supply) quantity))
    
    (ok item-id)
  )
)

(define-public (update-quantity (item-id uint) (new-quantity uint))
  (let
    (
      (item-data (unwrap! (get-supply-item item-id) err-not-found))
      (quantity-diff (if (> new-quantity (get quantity item-data))
        (- new-quantity (get quantity item-data))
        u0
      ))
    )
    (asserts! (not (var-get emergency-shutdown)) err-supply-locked)
    (asserts! (has-role tx-sender role-manager) err-not-authorized)
    (asserts! (>= new-quantity (get reserved item-data)) err-insufficient-supply)
    
    (map-set supply-items item-id
      (merge item-data {
        quantity: new-quantity,
        last-updated: stacks-block-height
      })
    )
    
    (var-set total-supply (+ (var-get total-supply) quantity-diff))
    
    (ok true)
  )
)

(define-public (reserve-supply (item-id uint) (amount uint) (duration uint))
  (let
    (
      (item-data (unwrap! (get-supply-item item-id) err-not-found))
      (available (calculate-available-quantity 
        (get quantity item-data)
        (get reserved item-data)
      ))
    )
    (asserts! (not (var-get emergency-shutdown)) err-supply-locked)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= available amount) err-insufficient-supply)
    
    (map-set supply-reservations
      { item-id: item-id, requester: tx-sender }
      {
        amount: amount,
        reserved-at: stacks-block-height,
        expires-at: (+ stacks-block-height duration),
        fulfilled: false
      }
    )
    
    (map-set supply-items item-id
      (merge item-data {
        reserved: (+ (get reserved item-data) amount),
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (fulfill-reservation (item-id uint) (requester principal))
  (let
    (
      (reservation (unwrap! (get-reservation item-id requester) err-not-found))
      (item-data (unwrap! (get-supply-item item-id) err-not-found))
    )
    (asserts! (has-role tx-sender role-manager) err-not-authorized)
    (asserts! (not (get fulfilled reservation)) err-invalid-status)
    
    (map-set supply-reservations
      { item-id: item-id, requester: requester }
      (merge reservation { fulfilled: true })
    )
    
    (map-set supply-items item-id
      (merge item-data {
        quantity: (- (get quantity item-data) (get amount reservation)),
        reserved: (- (get reserved item-data) (get amount reservation)),
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (update-item-status (item-id uint) (new-status (string-ascii 20)))
  (let
    (
      (item-data (unwrap! (get-supply-item item-id) err-not-found))
    )
    (asserts! (has-role tx-sender role-manager) err-not-authorized)
    
    (map-set supply-items item-id
      (merge item-data {
        status: new-status,
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (toggle-emergency-shutdown)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set emergency-shutdown (not (var-get emergency-shutdown)))
    (ok (var-get emergency-shutdown))
  )
)

(define-public (update-min-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set min-supply-threshold new-threshold)
    (ok true)
  )
)

;; title: supply-manager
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

