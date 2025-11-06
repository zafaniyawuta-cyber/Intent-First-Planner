;; intent-guardrails.clar
;; Flag tasks that drift from stated intent to maintain focus on goals

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-priority (err u204))
(define-constant err-invalid-category (err u205))
(define-constant err-empty-string (err u206))

;; Priority levels
(define-constant priority-low u1)
(define-constant priority-medium u2)
(define-constant priority-high u3)
(define-constant priority-critical u4)

;; Alignment status
(define-constant alignment-perfect u100)
(define-constant alignment-good u75)
(define-constant alignment-moderate u50)
(define-constant alignment-poor u25)
(define-constant alignment-drifted u0)

;; Data Variables
(define-data-var intent-id-nonce uint u0)
(define-data-var task-item-id-nonce uint u0)
(define-data-var total-intents uint u0)
(define-data-var total-flagged-tasks uint u0)

;; Data Maps
;; Store user intents
(define-map intents
  { intent-id: uint }
  {
    owner: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    category: (string-ascii 50),
    priority: uint,
    created-at: uint,
    active: bool
  }
)

;; Store task items under intents
(define-map task-items
  { task-id: uint }
  {
    intent-id: uint,
    owner: principal,
    title: (string-ascii 100),
    description: (string-utf8 300),
    is-flagged: bool,
    flag-reason: (optional (string-utf8 200)),
    created-at: uint
  }
)

;; Store intent alignment scores
(define-map intent-alignment
  { intent-id: uint }
  {
    total-tasks: uint,
    flagged-tasks: uint,
    alignment-score: uint
  }
)

;; Store user intent list
(define-map user-intents
  { user: principal, index: uint }
  { intent-id: uint }
)

(define-map user-intent-count
  { user: principal }
  { count: uint }
)

;; Store tasks per intent
(define-map intent-task-list
  { intent-id: uint, index: uint }
  { task-id: uint }
)

(define-map intent-task-count
  { intent-id: uint }
  { count: uint }
)

;; Store user statistics
(define-map user-intent-stats
  { user: principal }
  {
    total-intents: uint,
    active-intents: uint,
    total-tasks: uint,
    flagged-tasks: uint,
    overall-alignment: uint
  }
)

;; Private Functions
(define-private (calculate-alignment-score (total uint) (flagged uint))
  (if (is-eq total u0)
    alignment-perfect
    (let
      (
        (aligned-tasks (- total flagged))
        (alignment-ratio (/ (* aligned-tasks u100) total))
      )
      alignment-ratio
    )
  )
)

(define-private (update-intent-alignment (intent-id uint) (is-flagged bool))
  (let
    (
      (alignment (default-to
        { total-tasks: u0, flagged-tasks: u0, alignment-score: alignment-perfect }
        (map-get? intent-alignment { intent-id: intent-id })))
      (new-total (+ (get total-tasks alignment) u1))
      (new-flagged (if is-flagged
                     (+ (get flagged-tasks alignment) u1)
                     (get flagged-tasks alignment)))
      (new-score (calculate-alignment-score new-total new-flagged))
    )
    (map-set intent-alignment
      { intent-id: intent-id }
      { total-tasks: new-total, flagged-tasks: new-flagged, alignment-score: new-score }
    )
  )
)

(define-private (update-user-stats (user principal) (is-flagged bool))
  (let
    (
      (stats (default-to
        { total-intents: u0, active-intents: u0, total-tasks: u0,
          flagged-tasks: u0, overall-alignment: alignment-perfect }
        (map-get? user-intent-stats { user: user })))
      (new-total-tasks (+ (get total-tasks stats) u1))
      (new-flagged (if is-flagged
                     (+ (get flagged-tasks stats) u1)
                     (get flagged-tasks stats)))
      (new-alignment (calculate-alignment-score new-total-tasks new-flagged))
    )
    (map-set user-intent-stats
      { user: user }
      {
        total-intents: (get total-intents stats),
        active-intents: (get active-intents stats),
        total-tasks: new-total-tasks,
        flagged-tasks: new-flagged,
        overall-alignment: new-alignment
      }
    )
  )
)

;; Public Functions

;; Create a new intent
(define-public (create-intent (title (string-ascii 100)) (description (string-utf8 500)) 
                              (category (string-ascii 50)) (priority uint))
  (let
    (
      (new-intent-id (+ (var-get intent-id-nonce) u1))
      (user-count-data (default-to { count: u0 }
        (map-get? user-intent-count { user: tx-sender })))
      (new-user-count (+ (get count user-count-data) u1))
    )
    (asserts! (and (>= priority priority-low) (<= priority priority-critical))
              err-invalid-priority)
    (asserts! (> (len title) u0) err-empty-string)
    
    (map-set intents
      { intent-id: new-intent-id }
      {
        owner: tx-sender,
        title: title,
        description: description,
        category: category,
        priority: priority,
        created-at: stacks-block-height,
        active: true
      }
    )
    
    (map-set user-intents
      { user: tx-sender, index: (get count user-count-data) }
      { intent-id: new-intent-id }
    )
    
    (map-set user-intent-count
      { user: tx-sender }
      { count: new-user-count }
    )
    
    (var-set intent-id-nonce new-intent-id)
    (var-set total-intents (+ (var-get total-intents) u1))
    
    (ok new-intent-id)
  )
)

;; Add a task to an intent
(define-public (add-task (intent-id uint) (title (string-ascii 100)) 
                         (description (string-utf8 300)) (flag bool) 
                         (flag-reason (optional (string-utf8 200))))
  (let
    (
      (intent (unwrap! (map-get? intents { intent-id: intent-id }) err-not-found))
      (new-task-id (+ (var-get task-item-id-nonce) u1))
      (task-count-data (default-to { count: u0 }
        (map-get? intent-task-count { intent-id: intent-id })))
      (new-task-count (+ (get count task-count-data) u1))
    )
    (asserts! (is-eq (get owner intent) tx-sender) err-unauthorized)
    (asserts! (get active intent) err-not-found)
    (asserts! (> (len title) u0) err-empty-string)
    
    (map-set task-items
      { task-id: new-task-id }
      {
        intent-id: intent-id,
        owner: tx-sender,
        title: title,
        description: description,
        is-flagged: flag,
        flag-reason: flag-reason,
        created-at: stacks-block-height
      }
    )
    
    (map-set intent-task-list
      { intent-id: intent-id, index: (get count task-count-data) }
      { task-id: new-task-id }
    )
    
    (map-set intent-task-count
      { intent-id: intent-id }
      { count: new-task-count }
    )
    
    (update-intent-alignment intent-id flag)
    (update-user-stats tx-sender flag)
    (var-set task-item-id-nonce new-task-id)
    
    (if flag
      (var-set total-flagged-tasks (+ (var-get total-flagged-tasks) u1))
      true
    )
    
    (ok new-task-id)
  )
)

;; Flag an existing task as drifting
(define-public (flag-task (task-id uint) (reason (string-utf8 200)))
  (let
    (
      (task (unwrap! (map-get? task-items { task-id: task-id }) err-not-found))
    )
    (asserts! (is-eq (get owner task) tx-sender) err-unauthorized)
    (asserts! (not (get is-flagged task)) err-already-exists)
    
    (map-set task-items
      { task-id: task-id }
      (merge task { is-flagged: true, flag-reason: (some reason) })
    )
    
    (var-set total-flagged-tasks (+ (var-get total-flagged-tasks) u1))
    
    (ok true)
  )
)

;; Unflag a task
(define-public (unflag-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? task-items { task-id: task-id }) err-not-found))
    )
    (asserts! (is-eq (get owner task) tx-sender) err-unauthorized)
    (asserts! (get is-flagged task) err-not-found)
    
    (map-set task-items
      { task-id: task-id }
      (merge task { is-flagged: false, flag-reason: none })
    )
    
    (var-set total-flagged-tasks (- (var-get total-flagged-tasks) u1))
    
    (ok true)
  )
)

;; Deactivate an intent
(define-public (deactivate-intent (intent-id uint))
  (let
    (
      (intent (unwrap! (map-get? intents { intent-id: intent-id }) err-not-found))
    )
    (asserts! (is-eq (get owner intent) tx-sender) err-unauthorized)
    (asserts! (get active intent) err-not-found)
    
    (map-set intents
      { intent-id: intent-id }
      (merge intent { active: false })
    )
    
    (ok true)
  )
)

;; Reactivate an intent
(define-public (reactivate-intent (intent-id uint))
  (let
    (
      (intent (unwrap! (map-get? intents { intent-id: intent-id }) err-not-found))
    )
    (asserts! (is-eq (get owner intent) tx-sender) err-unauthorized)
    (asserts! (not (get active intent)) err-already-exists)
    
    (map-set intents
      { intent-id: intent-id }
      (merge intent { active: true })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get intent details
(define-read-only (get-intent (intent-id uint))
  (map-get? intents { intent-id: intent-id })
)

;; Get task details
(define-read-only (get-task (task-id uint))
  (map-get? task-items { task-id: task-id })
)

;; Get intent alignment score
(define-read-only (get-intent-alignment (intent-id uint))
  (map-get? intent-alignment { intent-id: intent-id })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-intent-stats { user: user })
)

;; Get total intents
(define-read-only (get-total-intents)
  (ok (var-get total-intents))
)

;; Get total flagged tasks
(define-read-only (get-total-flagged-tasks)
  (ok (var-get total-flagged-tasks))
)

;; Get user intent count
(define-read-only (get-user-intent-count (user principal))
  (match (map-get? user-intent-count { user: user })
    count-data (ok (get count count-data))
    (ok u0)
  )
)

;; Get user intent by index
(define-read-only (get-user-intent-id (user principal) (index uint))
  (map-get? user-intents { user: user, index: index })
)

;; Get intent task count
(define-read-only (get-intent-task-count (intent-id uint))
  (match (map-get? intent-task-count { intent-id: intent-id })
    count-data (ok (get count count-data))
    (ok u0)
  )
)

;; Get intent task by index
(define-read-only (get-intent-task-id (intent-id uint) (index uint))
  (map-get? intent-task-list { intent-id: intent-id, index: index })
)

;; title: intent-guardrails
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

