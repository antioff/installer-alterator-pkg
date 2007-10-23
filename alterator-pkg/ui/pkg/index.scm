(document:surround "/std/frame")
(document:envelop with-translation _ "alterator-apt")

;; (define (install-packages lst)
;;   (and  (eq? 'ok (document:popup '/apt
;;                                  'packages lst
;;                                  'job "install"))
;;         (woo-write "/autoinstall/apt-get"
;;                    'packages (string-join lst " ")
;;                    'job "install")))

;; (frame:on-next (thunk
;; 		 (and (> (length (cell-ref all-packages)) 0) 
;; 		(display 2 )
;; 		 (let ((install-list
;;                        (filter-map name
;;                                    (packages checklist-rows)
;;                                    (cell-ref all-packages))))
;;                   (and (pair? install-list)
;;                        (or (install-packages install-list) 'cancel))))))

;;; Features

(define *pkg-lists* (make-cell '()))
(define *pkg-conflicts* (make-cell '()))

;;; Features: Lists

(define (pkg-install-list)
  (string-join
   (fold (lambda (x1 x2 result)
           (if (cdr x2) (cons x1 result) result))
         '()
         (cell-ref *pkg-lists*)
         (packages checklist-rows))
   " "))

(define (summary+required x)
  (cons (woo-get-option x 'summary) (woo-get-option x 'required)))

(define (make-pkg-lists pkg-groups)
  (cell-set! *pkg-lists* (map (lambda(x) (woo-get-option x 'lists)) pkg-groups)))

;;; Features: Conflicts

(define (name+conflicts x)
  (cons (woo-get-option x 'name)
        (woo-get-option x 'conflicts)))

(define (get-index lst)
  (lambda(x)
    (list-index (lambda (y) (string=? x y)) lst)))

(define (make-pkg-conflicts pkg-groups)
  (let* ((lst (map name+conflicts pkg-groups))
         (names (map car lst))
         (conflicts (map cdr lst)))
    (cell-set! *pkg-conflicts* (map (get-index names) conflicts))))

(define (pkg-conflicts-num num)
  (list-ref (cell-ref *pkg-conflicts*) num))

(define (pkg-conflicts-name num)
  (car (list-ref (packages checklist-rows) num)))

(define (check-pkg-conflicts)
  (let* ((num (packages current))
         (status (packages checklist-row-item num))
         (c-num (pkg-conflicts-num num)))
    (and status
         (number? c-num)
         (packages checklist-row-item c-num)
         (begin (document:popup-critical
                 (format #f (_ "Has conflict with ~S") (pkg-conflicts-name c-num)))
                (packages checklist-row-item num #f)))))

;;; Features: Disk usage

(define (string-prefix-at-pos str prefix pos)
  (and (string-prefix? prefix str)
       (list-ref (string-cut str #\:) pos)))

(define (pkg-size-label msg)
  (size text (format #f "<b>~A</b>:~A" (_ "Required disk space") msg)))

(define (pkg-message-handler msg)
  (and-let* ((msg (cond-plistq 'message msg #f)))
            (cond
             ((string=? msg "apt-get:start")
              (pkg-size-label (_ "calculating...")))
             ((string-prefix-at-pos msg "apt-get:status:disk-size:" 3) =>
              pkg-size-label)
             ((string-prefix-at-pos msg "apt-get:finish" 2) =>
              (lambda(result)
                (and (string=? result "100") (pkg-size-label (_ "unable to calculate"))))))))


(define (pkg-error-handler msg)
  (and-let* ((error-text (cond-plistq 'error msg #f)))
       (format #t "error-text:~S~%" error-text)))

(define (make-pkg-size)
  (add-mailbox pkg-message-handler)
  (add-mailbox pkg-error-handler)
  (pkg-size-label "0Kb"))

(define (remove-pkg-size)
  (remove-mailbox pkg-message-handler)
  (remove-mailbox pkg-error-handler)
  (woo-write "/pkg-size" 'lists ""))

(define (check-pkg-size)
  (woo-write "/pkg-size" 'lists (pkg-install-list)))

;;; UI

(gridbox columns "10;80;10"
         ;;
         (spacer)
         (groupbox (_ "Select packages you want to install")
                   (document:id packages (checklist
                                          (when clicked
                                            (check-pkg-conflicts)
                                            (check-pkg-size)))))
         (spacer)
         ;;
         (spacer)
         (document:id size (label (_ "Preparing...")))
         (spacer))
                   

;;; Logic

(frame:on-next (thunk (remove-pkg-size)
                      (frame:replace "/pkg/install" 'lists (pkg-install-list))
		      'cancel))

(document:root
 (when loaded
   (splash-message (_ "Please wait..."))
   (document:release)
   (woo-catch/message
    (thunk
     ;;update cache
     (woo-write "/pkg-update")
     (woo-write "/autoinstall/pkg-update")

     (let* ((pkg-groups (woo-list "/pkg-groups")))
       (if (null? pkg-groups)
           (frame:skip)
           (begin (make-pkg-lists pkg-groups)
	          (make-pkg-conflicts pkg-groups)
		  (make-pkg-size)
                  (packages checklist-rows (map summary+required pkg-groups))
		  (check-pkg-size))))))
   (splash-message "")))
