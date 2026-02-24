;; title: coming-soon-badge-age-tracker
;; version: 1.0.0
;; summary: Tracks the age of "Coming Soon" badges in GitHub repositories
;; description: This contract measures and records how long "WIP - Coming Soon!" 
;;              badges have been present in GitHub profiles and project READMEs.
;;              It provides transparency into project activity and development progress.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_BADGE_NOT_FOUND (err u101))
(define-constant ERR_BADGE_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_PROJECT_NAME (err u103))
(define-constant ERR_INVALID_URL (err u104))
(define-constant ERR_BADGE_ALREADY_REMOVED (err u105))
(define-constant ERR_INVALID_BLOCK_HEIGHT (err u106))

;; Data Variables
(define-data-var total-badges-tracked uint u0)
(define-data-var total-badges-removed uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
;; Main badge tracking map
(define-map badges
  { project-name: (string-ascii 64) }
  {
    created-at: uint,
    repository-url: (string-ascii 256),
    owner: principal,
    is-active: bool,
    removed-at: (optional uint),
    total-days-active: uint,
    last-updated: uint
  }
)

;; Track multiple badges per user
(define-map user-badges
  { user: principal }
  { badge-count: uint, total-removed: uint }
)

;; Badge activity log for historical tracking
(define-map badge-history
  { project-name: (string-ascii 64), event-id: uint }
  {
    event-type: (string-ascii 20),
    block-height: uint,
    timestamp: uint,
    actor: principal
  }
)

;; Track event IDs per badge
(define-map badge-event-counter
  { project-name: (string-ascii 64) }
  { next-event-id: uint }
)

;; Public Functions

;; Register a new "Coming Soon" badge
(define-public (register-badge (project-name (string-ascii 64)) (repository-url (string-ascii 256)))
  (let
    (
      (current-block stacks-block-height)
      (badge-exists (is-some (map-get? badges { project-name: project-name })))
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (> (len project-name) u0) ERR_INVALID_PROJECT_NAME)
    (asserts! (> (len repository-url) u0) ERR_INVALID_URL)
    (asserts! (not badge-exists) ERR_BADGE_ALREADY_EXISTS)
    
    ;; Store badge information
    (map-set badges
      { project-name: project-name }
      {
        created-at: current-block,
        repository-url: repository-url,
        owner: tx-sender,
        is-active: true,
        removed-at: none,
        total-days-active: u0,
        last-updated: current-block
      }
    )
    
    ;; Update user badge count
    (update-user-badge-count tx-sender true)
    
    ;; Log event
    (log-badge-event project-name "created" current-block tx-sender)
    
    ;; Increment total badges tracked
    (var-set total-badges-tracked (+ (var-get total-badges-tracked) u1))
    
    (ok true)
  )
)

;; Mark a badge as removed (project completed or badge removed)
(define-public (mark-badge-removed (project-name (string-ascii 64)))
  (let
    (
      (badge-data (unwrap! (map-get? badges { project-name: project-name }) ERR_BADGE_NOT_FOUND))
      (current-block stacks-block-height)
      (days-active (calculate-days-active (get created-at badge-data) current-block))
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-eq tx-sender (get owner badge-data)) ERR_UNAUTHORIZED)
    (asserts! (get is-active badge-data) ERR_BADGE_ALREADY_REMOVED)
    
    ;; Update badge status
    (map-set badges
      { project-name: project-name }
      (merge badge-data {
        is-active: false,
        removed-at: (some current-block),
        total-days-active: days-active,
        last-updated: current-block
      })
    )
    
    ;; Update counters
    (update-user-badge-count tx-sender false)
    (var-set total-badges-removed (+ (var-get total-badges-removed) u1))
    
    ;; Log event
    (log-badge-event project-name "removed" current-block tx-sender)
    
    (ok days-active)
  )
)

;; Update repository URL for a badge
(define-public (update-repository-url (project-name (string-ascii 64)) (new-url (string-ascii 256)))
  (let
    (
      (badge-data (unwrap! (map-get? badges { project-name: project-name }) ERR_BADGE_NOT_FOUND))
    )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-eq tx-sender (get owner badge-data)) ERR_UNAUTHORIZED)
    (asserts! (> (len new-url) u0) ERR_INVALID_URL)
    
    (map-set badges
      { project-name: project-name }
      (merge badge-data {
        repository-url: new-url,
        last-updated: stacks-block-height
      })
    )
    
    (log-badge-event project-name "url-updated" stacks-block-height tx-sender)
    (ok true)
  )
)

;; Admin function to pause contract
(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

;; Read-Only Functions

;; Get badge information
(define-read-only (get-badge-info (project-name (string-ascii 64)))
  (map-get? badges { project-name: project-name })
)

;; Calculate current age of an active badge in days
(define-read-only (get-badge-age (project-name (string-ascii 64)))
  (match (map-get? badges { project-name: project-name })
    badge-data
      (if (get is-active badge-data)
        (ok (calculate-days-active (get created-at badge-data) stacks-block-height))
        (ok (get total-days-active badge-data))
      )
    ERR_BADGE_NOT_FOUND
  )
)

;; Get user's badge statistics
(define-read-only (get-user-stats (user principal))
  (match (map-get? user-badges { user: user })
    stats (ok stats)
    (ok { badge-count: u0, total-removed: u0 })
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-tracked: (var-get total-badges-tracked),
    total-removed: (var-get total-badges-removed),
    currently-active: (- (var-get total-badges-tracked) (var-get total-badges-removed)),
    contract-paused: (var-get contract-paused)
  })
)

;; Check if badge exists and is active
(define-read-only (is-badge-active (project-name (string-ascii 64)))
  (match (map-get? badges { project-name: project-name })
    badge-data (ok (get is-active badge-data))
    (ok false)
  )
)

;; Get badge event history
(define-read-only (get-badge-event (project-name (string-ascii 64)) (event-id uint))
  (map-get? badge-history { project-name: project-name, event-id: event-id })
)

;; Private Functions

;; Calculate days active (approximation: 144 blocks per day)
(define-private (calculate-days-active (start-block uint) (end-block uint))
  (let
    (
      (blocks-elapsed (if (>= end-block start-block)
                         (- end-block start-block)
                         u0))
    )
    (/ blocks-elapsed u144)
  )
)

;; Update user badge count
(define-private (update-user-badge-count (user principal) (is-new bool))
  (let
    (
      (current-stats (default-to 
        { badge-count: u0, total-removed: u0 }
        (map-get? user-badges { user: user })
      ))
    )
    (if is-new
      (map-set user-badges
        { user: user }
        {
          badge-count: (+ (get badge-count current-stats) u1),
          total-removed: (get total-removed current-stats)
        }
      )
      (map-set user-badges
        { user: user }
        {
          badge-count: (get badge-count current-stats),
          total-removed: (+ (get total-removed current-stats) u1)
        }
      )
    )
  )
)

;; Log badge events for historical tracking
(define-private (log-badge-event 
  (project-name (string-ascii 64)) 
  (event-type (string-ascii 20))
  (block-height-value uint)
  (actor principal))
  (let
    (
      (current-counter (default-to
        { next-event-id: u0 }
        (map-get? badge-event-counter { project-name: project-name })
      ))
      (event-id (get next-event-id current-counter))
    )
    (map-set badge-history
      { project-name: project-name, event-id: event-id }
      {
        event-type: event-type,
        block-height: block-height-value,
        timestamp: block-height-value,
        actor: actor
      }
    )
    (map-set badge-event-counter
      { project-name: project-name }
      { next-event-id: (+ event-id u1) }
    )
  )
)

