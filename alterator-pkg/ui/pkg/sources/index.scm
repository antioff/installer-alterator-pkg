(document:surround "/std/frame")
(document:envelop with-translation _ "alterator-pkg")

;;; Helpers

(define *avail-sources* (make-cell '()))
(define *avail-sign* (make-cell '()))
(define *avail-type* (make-cell '()))
(define *avail-arch* (make-cell '()))
(define *new-mode* (make-cell #f))

;; sources

(define (make-source x)
  (vector (woo-get-option x 'name)
	  (woo-get-option x 'bstate)
	  (woo-get-option x 'uri)
	  (woo-get-option x 'arch)
	  (woo-get-option x 'sign)
	  (woo-get-option x 'components)))

(define (make-sources num)
  (let ((avail-sources (map make-source (woo-list "/pkg-sources"))))
    (cell-set! *avail-sources* avail-sources)

    (sources rows (cons (vector (_ "<New source>") "" "")
    		        (map make-row avail-sources))
	     current num)))

(define (sources-remove num)
  (cell-set! *avail-sources* (list-remove (cell-ref *avail-sources*) num)))

(define (sources-update num state uri arch sign comp)
  (let ((item (list-ref (cell-ref *avail-sources*) num)))
    (vector-set! item 1 state)
    (vector-set! item 2 uri)
    (vector-set! item 3 arch)
    (vector-set! item 4 sign)
    (vector-set! item 5 comp)))

(define (sources-name num)
  (vector-ref (list-ref (cell-ref *avail-sources*)
                        num)
	      0))

;; items

(define (item-num x lst)
  (list-index (lambda(y) (string=? (car y) x)) (cell-ref lst)))

(define (item-code num lst)
  (car (list-ref (cell-ref lst) num)))


;; rows
(define (make-pixmap bstate)
  (if bstate "on" "off"))

(define (make-row x)
  (let ((s-bstate (vector-ref x 1))
	(s-uri (vector-ref x 2))
	(s-arch (vector-ref x 3)))
    (vector (cons s-uri (make-pixmap s-bstate))
	    s-arch)))

(define (update-row/new)

  (source-active state #t)
  (source-arch current 0)
  (source-sign current 0)

  (source-uri text "")
  (source-components text "")
  (apply-button text (_ "Create")))

(define (update-row/write num)
  (let* ((data (list-ref (cell-ref *avail-sources*) (- num 1)))
	 (s-state (vector-ref data 1))
	 (s-uri (vector-ref data 2))
	 (s-arch (vector-ref data 3))
	 (s-sign (vector-ref data 4))
	 (s-comp (vector-ref data 5)))

    (source-arch current (item-num s-arch *avail-arch*))
    (source-sign current (or (item-num s-sign *avail-sign*) 0))
    (source-active state s-state)

    (source-uri text s-uri)
    (source-components text s-comp)
    (apply-button text (_ "Change"))))

(define (update-row)
  (let ((num (sources current)))
    (cond
      ((< num 0) 'ignore)
      ((= num 0) (update-row/new))
      (else (update-row/write num)))))

(define (change-row/write num)
  (let ((path (string-append "/pkg-sources/" (sources-name (- num 1))))
        (key (sources-name (- num 1)))
	(s-state (source-active state))
	(s-uri (source-uri text))
	(s-comp (source-components text))
	(s-sign (item-code (source-sign current) *avail-sign*))
	(s-arch (item-code (source-arch current) *avail-arch*)))

    (woo-try (if s-state "enable" "disable")
             "/pkg-sources"
             'key key)
    (woo-write "/pkg-sources"
	       'key key
	       'uri s-uri
	       'arch s-arch
	       'sign s-sign
	       'components s-comp)
    (sources-update (- num 1) s-state s-uri s-arch s-sign s-comp)
    ;; update row
    (sources row-item (list num 0)
	     (cons s-uri (make-pixmap s-state)))
    (sources row-item (list num 1)
	     s-arch)))

(define (change-row/new)
  (let ((s-state (source-active state))
	(s-uri (source-uri text))
	(s-comp (source-components text))
	(s-sign (item-code (source-sign current) *avail-sign*))
	(s-arch (item-code (source-arch current) *avail-arch*)))

    (woo-new "/pkg-sources"
	     'bstate s-state
	     'uri s-uri
	     'arch s-arch
	     'sign s-sign
	     'components s-comp)
    (make-sources 0)))

(define (change-row)
  (woo-catch/message
    (thunk
      (let ((num (sources current)))
	(cond
	  ((< num 0) 'ignore)
	  ((= num 0) (change-row/new))
	  (else (change-row/write num)))))))

(define (delete-row)
  (woo-catch/message
    (thunk
      (let ((num (sources current)))
	(if (and (> num 0) 
	         (eq? 'ok (document:popup-question (_ "Are you sure to remove this source?") 'cancel 'ok)))
	  (begin (woo-delete "/pkg-sources"
	                     'key (sources-name (- num 1)))
		 (sources-remove num)
		 (sources remove num
		          current 0)))))))

;;; UI



(gridbox
	columns "10;40;60;10"

	;;
	(spacer)
	(document:id sources
	     (listbox
	       colspan 2
	       columns 2
	       header (vector (_ "URI")
			      (_ "Architecture"))))
	(spacer)

	;;
	(spacer)
	(document:id delete-button
	   (button text (_ "Delete") colspan 2 align "left"))
	(spacer)

	;;
	(spacer)
	(separator colspan 2)
	(spacer)
	
	;;
	(spacer)
	(spacer)
	(document:id source-active (checkbox text (_ "Active source")))
	(spacer)

	;;
	(label colspan 4)
	
	;;
	(spacer)
	(label text (_ "Architecture:") align "right")
	(document:id source-arch (combobox))
	(spacer)

	;;
	(spacer)
	(label text (_ "Signature:") align "right")
	(document:id source-sign (combobox))
	(spacer)

	;;
	(spacer)
	(label text (_ "URI:") align "right")
	(document:id source-uri (edit))
	(spacer)

	;;
	(spacer)	
	(label text (_ "Components:") align "right")
	(document:id source-components (edit))
	(spacer)

	;;
	(label colspan 4)

	;;
	(spacer)
	(spacer)
	(hbox
	   align "left"
	   (document:id apply-button (button text (_ "Change")))
	   (document:id reset-button (button text (_ "Reset"))))
	(spacer))

;;; Logic

(document:root
  (when loaded
	(woo-catch/message
	  (thunk
	    (let ((avail-sign (woo-list/name+label "/pkg-sources/avail_sign"))
		  (avail-arch (woo-list/name+label "/pkg-sources/avail_arch")))

	      (cell-set! *avail-sign* avail-sign)
	      (cell-set! *avail-arch* avail-arch)
	      
	      (make-sources 0)

              (sources (when selected (update-row)))
	      (sources selected)

	      (source-sign rows (map cdr avail-sign))
	      (source-arch rows (map cdr avail-arch))

              (delete-button (when clicked (delete-row)))
	      (apply-button (when clicked (change-row)))
	      (reset-button (when clicked (update-row))))))))
