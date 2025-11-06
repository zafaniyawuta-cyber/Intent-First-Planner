;; effort-calibrator.clar
;; Learn perceived effort vs. actual completion time to improve task estimation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-effort (err u103))
(define-constant err-invalid-duration (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-status (err u106))

;; Effort levels: 1 (minimal) to 10 (maximum)
(define-constant min-effort-level u1)
(define-constant max-effort-level u10)

;; Data Variables
(define-data-var task-id-nonce uint u0)
(define-data-var total-tasks uint u0)
(define-data-var total-completed-tasks uint u0)

;; Task status
(define-constant status-pending u1)
(define-constant status-in-progress u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)

;; Data Maps
;; Store task information
(define-map tasks
  { task-id: uint }
  {
    owner: principal,
    title: (string-ascii 100),
    perceived-effort: uint,
    actual-duration: (optional uint),
    status: uint,
    created-at: uint,
    completed-at: (optional uint)
  }
)

;; Store user calibration statistics
(define-map user-stats
  { user: principal }
  {
    total-tasks: uint,
    completed-tasks: uint,
    total-perceived-effort: uint,
    total-actual-duration: uint,
    accuracy-score: uint
  }
)

;; Store effort-to-duration mappings for learning
(define-map effort-history
  { user: principal, effort-level: uint }
  {
    count: uint,
    total-duration: uint,
    avg-duration: uint
  }
)

;; Store user task list
(define-map user-task-ids
  { user: principal, index: uint }
  { task-id: uint }
)

(define-map user-task-count
  { user: principal }
  { count: uint }
)

;; Private Functions
(define-private (calculate-accuracy (perceived uint) (actual uint))
  (let
    (
      (diff (if (>= perceived actual)
              (- perceived actual)
              (- actual perceived)))
      (max-val (if (>= perceived actual) perceived actual))
    )
    (if (is-eq max-val u0)
      u100
      (- u100 (/ (* diff u100) max-val))
    )
  )
)

(define-private (update-effort-history (user principal) (effort uint) (duration uint))
  (let
    (
      (history (default-to
        { count: u0, total-duration: u0, avg-duration: u0 }
        (map-get? effort-history { user: user, effort-level: effort })))
      (new-count (+ (get count history) u1))
      (new-total (+ (get total-duration history) duration))
      (new-avg (/ new-total new-count))
    )
    (map-set effort-history
      { user: user, effort-level: effort }
      { count: new-count, total-duration: new-total, avg-duration: new-avg }
    )
  )
)

(define-private (update-user-stats (user principal) (perceived uint) (actual uint))
  (let
    (
      (stats (default-to
        { total-tasks: u0, completed-tasks: u0, total-perceived-effort: u0,
          total-actual-duration: u0, accuracy-score: u100 }
        (map-get? user-stats { user: user })))
      (new-completed (+ (get completed-tasks stats) u1))
      (new-total-perceived (+ (get total-perceived-effort stats) perceived))
      (new-total-actual (+ (get total-actual-duration stats) actual))
      (new-accuracy (calculate-accuracy new-total-perceived new-total-actual))
    )
    (map-set user-stats
      { user: user }
      {
        total-tasks: (get total-tasks stats),
        completed-tasks: new-completed,
        total-perceived-effort: new-total-perceived,
        total-actual-duration: new-total-actual,
        accuracy-score: new-accuracy
      }
    )
  )
)

;; Public Functions

;; Create a new task with perceived effort level
(define-public (create-task (title (string-ascii 100)) (perceived-effort uint))
  (let
    (
      (new-task-id (+ (var-get task-id-nonce) u1))
      (user-count-data (default-to { count: u0 }
        (map-get? user-task-count { user: tx-sender })))
      (new-user-count (+ (get count user-count-data) u1))
    )
    (asserts! (and (>= perceived-effort min-effort-level)
                   (<= perceived-effort max-effort-level))
              err-invalid-effort)
    
    (map-set tasks
      { task-id: new-task-id }
      {
        owner: tx-sender,
        title: title,
        perceived-effort: perceived-effort,
        actual-duration: none,
        status: status-pending,
        created-at: stacks-block-height,
        completed-at: none
      }
    )
    
    (map-set user-task-ids
      { user: tx-sender, index: (get count user-count-data) }
      { task-id: new-task-id }
    )
    
    (map-set user-task-count
      { user: tx-sender }
      { count: new-user-count }
    )
    
    (var-set task-id-nonce new-task-id)
    (var-set total-tasks (+ (var-get total-tasks) u1))
    
    (ok new-task-id)
  )
)

;; Start working on a task
(define-public (start-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-not-found))
    )
    (asserts! (is-eq (get owner task) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status task) status-pending) err-invalid-status)
    
    (map-set tasks
      { task-id: task-id }
      (merge task { status: status-in-progress })
    )
    
    (ok true)
  )
)

;; Complete a task with actual duration
(define-public (complete-task (task-id uint) (actual-duration uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-not-found))
    )
    (asserts! (is-eq (get owner task) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status task) status-in-progress) err-invalid-status)
    (asserts! (> actual-duration u0) err-invalid-duration)
    
    (map-set tasks
      { task-id: task-id }
      (merge task {
        actual-duration: (some actual-duration),
        status: status-completed,
        completed-at: (some stacks-block-height)
      })
    )
    
    (update-effort-history tx-sender (get perceived-effort task) actual-duration)
    (update-user-stats tx-sender (get perceived-effort task) actual-duration)
    (var-set total-completed-tasks (+ (var-get total-completed-tasks) u1))
    
    (ok true)
  )
)

;; Cancel a task
(define-public (cancel-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks { task-id: task-id }) err-not-found))
    )
    (asserts! (is-eq (get owner task) tx-sender) err-unauthorized)
    (asserts! (not (is-eq (get status task) status-completed)) err-invalid-status)
    
    (map-set tasks
      { task-id: task-id }
      (merge task { status: status-cancelled })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get task details
(define-read-only (get-task (task-id uint))
  (map-get? tasks { task-id: task-id })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Get effort history for a specific effort level
(define-read-only (get-effort-history (user principal) (effort-level uint))
  (map-get? effort-history { user: user, effort-level: effort-level })
)

;; Get predicted duration based on effort level
(define-read-only (get-predicted-duration (user principal) (effort-level uint))
  (match (map-get? effort-history { user: user, effort-level: effort-level })
    history (some (get avg-duration history))
    none
  )
)

;; Get total task count
(define-read-only (get-total-tasks)
  (ok (var-get total-tasks))
)

;; Get total completed tasks
(define-read-only (get-total-completed-tasks)
  (ok (var-get total-completed-tasks))
)

;; Get user task count
(define-read-only (get-user-task-count (user principal))
  (match (map-get? user-task-count { user: user })
    count-data (ok (get count count-data))
    (ok u0)
  )
)

;; Get user task by index
(define-read-only (get-user-task-id (user principal) (index uint))
  (map-get? user-task-ids { user: user, index: index })
)

;; Get accuracy score for user
(define-read-only (get-accuracy-score (user principal))
  (match (map-get? user-stats { user: user })
    stats (ok (get accuracy-score stats))
    (ok u100)
  )
)

;; title: effort-calibrator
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

