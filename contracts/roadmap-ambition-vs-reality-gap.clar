;; title: roadmap-ambition-vs-reality-gap
;; version: 1.0.0
;; summary: Tracks the gap between roadmap ambitions and actual implementation
;; description: This contract compares ambitious multi-phase roadmaps against 
;;              actual implementation progress, quantifying the gap between 
;;              plans and reality in software development projects.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_ROADMAP_NOT_FOUND (err u201))
(define-constant ERR_ROADMAP_ALREADY_EXISTS (err u202))
(define-constant ERR_INVALID_PROJECT_NAME (err u203))
(define-constant ERR_INVALID_PHASE_COUNT (err u204))
(define-constant ERR_PHASE_NOT_FOUND (err u205))
(define-constant ERR_PHASE_ALREADY_COMPLETED (err u206))
(define-constant ERR_INVALID_PHASE_NUMBER (err u207))
(define-constant ERR_PREVIOUS_PHASE_NOT_COMPLETE (err u208))
(define-constant ERR_CONTRACT_PAUSED (err u209))
(define-constant MAX_PHASES u20)
(define-constant MIN_PHASES u1)

;; Data Variables
(define-data-var total-roadmaps-created uint u0)
(define-data-var total-phases-completed uint u0)
(define-data-var contract-paused bool false)

;; Data Maps

;; Main roadmap tracking
(define-map roadmaps
  { project-name: (string-ascii 64) }
  {
    creator: principal,
    total-phases: uint,
    completed-phases: uint,
    created-at: uint,
    last-updated: uint,
    is-active: bool,
    completion-percentage: uint,
    repository-url: (string-ascii 256)
  }
)

;; Individual phase tracking
(define-map phases
  { project-name: (string-ascii 64), phase-number: uint }
  {
    phase-name: (string-ascii 128),
    description: (string-ascii 256),
    is-completed: bool,
    completed-at: (optional uint),
    estimated-duration: uint,
    actual-duration: (optional uint)
  }
)

;; User roadmap tracking
(define-map user-roadmaps
  { user: principal }
  {
    roadmap-count: uint,
    total-phases-planned: uint,
    total-phases-completed: uint
  }
)

;; Roadmap milestones and achievements
(define-map roadmap-milestones
  { project-name: (string-ascii 64), milestone-id: uint }
  {
    phase-number: uint,
    achieved-at: uint,
    achievement-type: (string-ascii 32),
    notes: (string-ascii 256)
  }
)

;; Milestone counter per roadmap
(define-map milestone-counter
  { project-name: (string-ascii 64) }
  { next-milestone-id: uint }
)

;; Reality gap metrics
(define-map reality-metrics
  { project-name: (string-ascii 64) }
  {
    ambition-score: uint,
    reality-score: uint,
    gap-percentage: uint,
    last-calculated: uint
  }
)

;; Public Functions

;; Create a new roadmap with specified phases
(define-public (create-roadmap 
  (project-name (string-ascii 64)) 
  (total-phases uint)
  (repository-url (string-ascii 256)))
  (let
    (
      (roadmap-exists (is-some (map-get? roadmaps { project-name: project-name })))
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
    (asserts! (> (len project-name) u0) ERR_INVALID_PROJECT_NAME)
    (asserts! (and (>= total-phases MIN_PHASES) (<= total-phases MAX_PHASES)) ERR_INVALID_PHASE_COUNT)
    (asserts! (not roadmap-exists) ERR_ROADMAP_ALREADY_EXISTS)
    
    ;; Create roadmap
    (map-set roadmaps
      { project-name: project-name }
      {
        creator: tx-sender,
        total-phases: total-phases,
        completed-phases: u0,
        created-at: stacks-block-height,
        last-updated: stacks-block-height,
        is-active: true,
        completion-percentage: u0,
        repository-url: repository-url
      }
    )
    
    ;; Update user roadmap count
    (update-user-roadmap-stats tx-sender total-phases u0)
    
    ;; Initialize reality metrics
    (map-set reality-metrics
      { project-name: project-name }
      {
        ambition-score: (* total-phases u100),
        reality-score: u0,
        gap-percentage: u100,
        last-calculated: stacks-block-height
      }
    )
    
    ;; Increment global counter
    (var-set total-roadmaps-created (+ (var-get total-roadmaps-created) u1))
    
    (ok true)
  )
)

;; Add or update a phase in the roadmap
(define-public (set-phase-details
  (project-name (string-ascii 64))
  (phase-number uint)
  (phase-name (string-ascii 128))
  (description (string-ascii 256))
  (estimated-duration uint))
  (let
    (
      (roadmap-data (unwrap! (map-get? roadmaps { project-name: project-name }) ERR_ROADMAP_NOT_FOUND))
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
    (asserts! (is-eq tx-sender (get creator roadmap-data)) ERR_UNAUTHORIZED)
    (asserts! (and (>= phase-number u1) (<= phase-number (get total-phases roadmap-data))) ERR_INVALID_PHASE_NUMBER)
    
    ;; Set phase details
    (map-set phases
      { project-name: project-name, phase-number: phase-number }
      {
        phase-name: phase-name,
        description: description,
        is-completed: false,
        completed-at: none,
        estimated-duration: estimated-duration,
        actual-duration: none
      }
    )
    
    (ok true)
  )
)

;; Mark a phase as completed
(define-public (complete-phase (project-name (string-ascii 64)) (phase-number uint))
  (let
    (
      (roadmap-data (unwrap! (map-get? roadmaps { project-name: project-name }) ERR_ROADMAP_NOT_FOUND))
      (phase-data (unwrap! (map-get? phases { project-name: project-name, phase-number: phase-number }) ERR_PHASE_NOT_FOUND))
      (current-block stacks-block-height)
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
    (asserts! (is-eq tx-sender (get creator roadmap-data)) ERR_UNAUTHORIZED)
    (asserts! (not (get is-completed phase-data)) ERR_PHASE_ALREADY_COMPLETED)
    (asserts! (or (is-eq phase-number u1) 
                  (is-phase-completed project-name (- phase-number u1))) 
              ERR_PREVIOUS_PHASE_NOT_COMPLETE)
    
    ;; Calculate actual duration
    (let
      (
        (actual-duration (- current-block (get created-at roadmap-data)))
        (new-completed-count (+ (get completed-phases roadmap-data) u1))
        (new-completion-percentage (calculate-completion-percentage 
                                     new-completed-count 
                                     (get total-phases roadmap-data)))
      )
      ;; Update phase
      (map-set phases
        { project-name: project-name, phase-number: phase-number }
        (merge phase-data {
          is-completed: true,
          completed-at: (some current-block),
          actual-duration: (some actual-duration)
        })
      )
      
      ;; Update roadmap
      (map-set roadmaps
        { project-name: project-name }
        (merge roadmap-data {
          completed-phases: new-completed-count,
          last-updated: current-block,
          completion-percentage: new-completion-percentage
        })
      )
      
      ;; Update reality metrics
      (update-reality-metrics project-name new-completed-count (get total-phases roadmap-data))
      
      ;; Log milestone
      (log-milestone project-name phase-number "phase-completed" "Phase completed successfully")
      
      ;; Update global and user stats
      (var-set total-phases-completed (+ (var-get total-phases-completed) u1))
      (update-user-roadmap-stats tx-sender u0 u1)
      
      (ok new-completion-percentage)
    )
  )
)

;; Archive a roadmap (mark as inactive)
(define-public (archive-roadmap (project-name (string-ascii 64)))
  (let
    (
      (roadmap-data (unwrap! (map-get? roadmaps { project-name: project-name }) ERR_ROADMAP_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get creator roadmap-data)) ERR_UNAUTHORIZED)
    
    (map-set roadmaps
      { project-name: project-name }
      (merge roadmap-data {
        is-active: false,
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Admin: Toggle contract pause
(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

;; Read-Only Functions

;; Get roadmap information
(define-read-only (get-roadmap-info (project-name (string-ascii 64)))
  (map-get? roadmaps { project-name: project-name })
)

;; Get specific phase information
(define-read-only (get-phase-info (project-name (string-ascii 64)) (phase-number uint))
  (map-get? phases { project-name: project-name, phase-number: phase-number })
)

;; Calculate reality gap percentage
(define-read-only (get-reality-gap (project-name (string-ascii 64)))
  (match (map-get? reality-metrics { project-name: project-name })
    metrics (ok (get gap-percentage metrics))
    ERR_ROADMAP_NOT_FOUND
  )
)

;; Get reality metrics
(define-read-only (get-reality-metrics (project-name (string-ascii 64)))
  (map-get? reality-metrics { project-name: project-name })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (match (map-get? user-roadmaps { user: user })
    stats (ok stats)
    (ok { roadmap-count: u0, total-phases-planned: u0, total-phases-completed: u0 })
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-roadmaps: (var-get total-roadmaps-created),
    total-phases-completed: (var-get total-phases-completed),
    contract-paused: (var-get contract-paused)
  })
)

;; Check if a phase is completed
(define-read-only (is-phase-completed (project-name (string-ascii 64)) (phase-number uint))
  (match (map-get? phases { project-name: project-name, phase-number: phase-number })
    phase-data (get is-completed phase-data)
    false
  )
)

;; Get milestone information
(define-read-only (get-milestone (project-name (string-ascii 64)) (milestone-id uint))
  (map-get? roadmap-milestones { project-name: project-name, milestone-id: milestone-id })
)

;; Private Functions

;; Calculate completion percentage
(define-private (calculate-completion-percentage (completed uint) (total uint))
  (if (is-eq total u0)
    u0
    (/ (* completed u100) total)
  )
)

;; Update reality metrics based on completion
(define-private (update-reality-metrics (project-name (string-ascii 64)) (completed uint) (total uint))
  (let
    (
      (reality-score (* completed u100))
      (ambition-score (* total u100))
      (gap-percentage (if (is-eq completed total)
                        u0
                        (- u100 (calculate-completion-percentage completed total))))
    )
    (map-set reality-metrics
      { project-name: project-name }
      {
        ambition-score: ambition-score,
        reality-score: reality-score,
        gap-percentage: gap-percentage,
        last-calculated: stacks-block-height
      }
    )
  )
)

;; Update user roadmap statistics
(define-private (update-user-roadmap-stats (user principal) (phases-planned uint) (phases-completed uint))
  (let
    (
      (current-stats (default-to
        { roadmap-count: u0, total-phases-planned: u0, total-phases-completed: u0 }
        (map-get? user-roadmaps { user: user })
      ))
    )
    (map-set user-roadmaps
      { user: user }
      {
        roadmap-count: (if (> phases-planned u0)
                         (+ (get roadmap-count current-stats) u1)
                         (get roadmap-count current-stats)),
        total-phases-planned: (+ (get total-phases-planned current-stats) phases-planned),
        total-phases-completed: (+ (get total-phases-completed current-stats) phases-completed)
      }
    )
  )
)

;; Log milestones for historical tracking
(define-private (log-milestone
  (project-name (string-ascii 64))
  (phase-number uint)
  (achievement-type (string-ascii 32))
  (notes (string-ascii 256)))
  (let
    (
      (current-counter (default-to
        { next-milestone-id: u0 }
        (map-get? milestone-counter { project-name: project-name })
      ))
      (milestone-id (get next-milestone-id current-counter))
    )
    (map-set roadmap-milestones
      { project-name: project-name, milestone-id: milestone-id }
      {
        phase-number: phase-number,
        achieved-at: stacks-block-height,
        achievement-type: achievement-type,
        notes: notes
      }
    )
    (map-set milestone-counter
      { project-name: project-name }
      { next-milestone-id: (+ milestone-id u1) }
    )
  )
)

