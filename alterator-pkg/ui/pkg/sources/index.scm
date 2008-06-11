(document:surround "/std/frame")
(document:insert "/std/functions")

(document:envelop with-translation _ "alterator-pkg")

;;; Functions

(define *repositories* (make-cell '()))

(define (make-row x)
  (vector (woo-get-option x 'label)
	  (woo-get-option x 'uri)))

(define (make-name x)
  (woo-get-option x 'name))

(define (current-repository)
   (let ((c (repositories current)))
     (if (>= c 0) (list-ref (cell-ref *repositories*) c) "")))

(define (init-repository)
  (woo-catch/message
    (thunk
      (let ((lst (woo-list "/pkg-sources/avail_repository")))
	(repositories rows (map make-row lst))
	(cell-set! *repositories* (map make-name lst))))))

(define (read-repository)
  (woo-catch/message
    (thunk
      (let* ((name (current-repository))
	     (data (woo-read-first "/pkg-sources" 'name name)))
	(uri enumref (list "/pkg-sources/avail_mirror" 'name name)
	     value (woo-get-option data 'uri))))))

(define (write-repository)
  (woo-catch/message
    (thunk
      (woo-write "/pkg-sources" 'name (current-repository) 'uri (uri value))
      (let ((c (repositories current)))
	(init-repository)
	(repositories current c selected)))))

;;; UI

(gridbox columns "100;0"
	 ;;
	 (document:id repositories
		      (listbox columns 2
			       colspan 2
			       header (vector (_ "Repository") (_ "URI"))
			       (when selected (read-repository))))
	 ;;
	 (hbox
	       (label text (_ "Source URI:") align "right")
	       (document:id uri (combobox rows)))
	 (button text (_ "Change") align "left" (when clicked (write-repository)))
	 (label colspan 2)
	 ;;
	 (spacer)
	 (button text (_ "Anvanced...") align "right"
	         (when clicked (frame:replace "/pkg/sources/mirrors" 'name (current-repository)))))

;;; Logic
(document:root
 (when loaded
    (init-repository)
     (and (positive? (repositories count))
          (repositories current 0 selected))))
