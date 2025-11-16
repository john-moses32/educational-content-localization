
(define-map original-content
  { content-id: uint }
  { language: (string-ascii 32), format: (string-ascii 32), creator: principal, published: bool }
)

(define-map localized-versions
  { content-id: uint, target-language: (string-ascii 32) }
  { translator: principal, translation-status: (string-ascii 16), quality-score: uint }
)

(define-map translation-tasks
  { task-id: uint }
  { content-id: uint, target-language: (string-ascii 32), assigned-translator: principal, deadline: uint }
)

(define-map cultural-adaptations
  { adaptation-id: uint }
  { content-id: uint, region: (string-ascii 64), adaptation-notes: (string-ascii 256) }
)

(define-data-var next-content-id uint u0)
(define-data-var next-task-id uint u0)
(define-data-var next-adaptation-id uint u0)
(define-data-var platform-admin principal tx-sender)

(define-public (register-content (language (string-ascii 32)) (format (string-ascii 32)))
  (begin
    (asserts! (> (len language) u0) (err u1))
    (asserts! (> (len format) u0) (err u2))
    (let ((content-id (var-get next-content-id)))
      (begin
        (map-set original-content { content-id: content-id }
          { language: language, format: format, creator: tx-sender, published: false }
        )
        (var-set next-content-id (+ content-id u1))
        (ok content-id)
      )
    )
  )
)

(define-public (create-translation-task (content-id uint) (target-language (string-ascii 32)) (translator principal) (deadline uint))
  (begin
    (asserts! (is-some (map-get? original-content { content-id: content-id })) (err u3))
    (asserts! (is-eq tx-sender (var-get platform-admin)) (err u4))
    (let ((task-id (var-get next-task-id)))
      (begin
        (map-set translation-tasks { task-id: task-id }
          { content-id: content-id, target-language: target-language, assigned-translator: translator, deadline: deadline }
        )
        (map-set localized-versions { content-id: content-id, target-language: target-language }
          { translator: translator, translation-status: "pending", quality-score: u0 }
        )
        (var-set next-task-id (+ task-id u1))
        (ok task-id)
      )
    )
  )
)

(define-public (update-translation-status (content-id uint) (target-language (string-ascii 32)) (status (string-ascii 16)) (quality-score uint))
  (begin
    (asserts! (is-some (map-get? localized-versions { content-id: content-id, target-language: target-language })) (err u5))
    (asserts! (<= quality-score u100) (err u6))
    (let ((translation (unwrap! (map-get? localized-versions { content-id: content-id, target-language: target-language }) (err u5))))
      (ok (map-set localized-versions { content-id: content-id, target-language: target-language }
        { translator: (get translator translation), translation-status: status, quality-score: quality-score }
      ))
    )
  )
)

(define-public (add-cultural-adaptation (content-id uint) (region (string-ascii 64)) (notes (string-ascii 256)))
  (begin
    (asserts! (is-some (map-get? original-content { content-id: content-id })) (err u3))
    (asserts! (is-eq tx-sender (var-get platform-admin)) (err u4))
    (let ((adaptation-id (var-get next-adaptation-id)))
      (begin
        (map-set cultural-adaptations { adaptation-id: adaptation-id }
          { content-id: content-id, region: region, adaptation-notes: notes }
        )
        (var-set next-adaptation-id (+ adaptation-id u1))
        (ok adaptation-id)
      )
    )
  )
)

(define-public (publish-content (content-id uint))
  (begin
    (asserts! (is-some (map-get? original-content { content-id: content-id })) (err u3))
    (let ((content (unwrap! (map-get? original-content { content-id: content-id }) (err u3))))
      (ok (map-set original-content { content-id: content-id }
        { language: (get language content), format: (get format content), creator: (get creator content), published: true }
      ))
    )
  )
)

(define-read-only (get-content (content-id uint))
  (map-get? original-content { content-id: content-id })
)

(define-read-only (get-localization (content-id uint) (target-language (string-ascii 32)))
  (map-get? localized-versions { content-id: content-id, target-language: target-language })
)

(define-read-only (get-translation-task (task-id uint))
  (map-get? translation-tasks { task-id: task-id })
)

(define-read-only (get-adaptation (adaptation-id uint))
  (map-get? cultural-adaptations { adaptation-id: adaptation-id })
)

