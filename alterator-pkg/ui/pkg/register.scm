(document:surround "/std/frame")
(document:insert "/std/functions")

(document:envelop with-translation _ "alterator-pkg")

;;; Functions

(define (add-disk)
  (woo-catch/message
   (thunk
    (woo-new "/pkg-register")
    (disk-list rows (woo-list-names "/pkg-register")))))

(define (del-disk)
  (woo-catch/message
    (thunk
      (let ((num (disk-list current)))
	(if (>= num 0)
	  (begin (woo-delete (string-append "/pkg-register/" (disk-list text)))
	         (disk-list remove num)
	         (disk-list current 0)))))))

;;; UI
         
(gridbox columns "10;80;10"
         ;;
         (spacer)
         (label (bold (_ "Additional disks")))
	 (spacer)
         ;;
         (spacer)
         (document:id disk-list (listbox header (_ "Available disks")))
         (spacer)
         ;;
         (spacer)
         (hbox align "left"
	       (document:id add-button (button (_ "Add") (when clicked (add-disk))))
	       (label "")
	       (document:id del-button (button (_ "Remove") (when clicked (del-disk)))))
         (spacer)
         ;;
         (spacer)
         (label (_ "If you have any additional CDs or DVDs for this distribution<br>
please insert them one by one and press 'Add' button"))
         (spacer))

;;; Logic

(document:root (when loaded
                 (if (string=? (or (getenv "METHOD") "cdrom") "cdrom")
                   (woo-catch/message
                    (thunk (disk-list rows (woo-list-names "/pkg-register"))))
		   (frame:skip))))
