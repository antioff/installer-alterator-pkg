(document:surround "/std/frame")
(document:insert "/std/functions")

(document:envelop with-translation _ "alterator-pkg")

;;; Functions

(define (add-disk)
  (woo-catch/message
   (thunk
    (woo-new "/pkg-register")
    (disk-list rows (woo-list-names "/pkg-register")))))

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
         (document:id add-button (button (_ "Add") (when clicked (add-disk))))
         (spacer)
         ;;
         (spacer)
         (label (_ "<p>If you have any additional CDs or DVDs for this distribution
please insert them one by one and press 'Add' button</p>"))
         (spacer))

;;; Logic

(document:root (when loaded
                 (if (string=? (or (getenv "METHOD") "cdrom") "cdrom")
                   (woo-catch/message
                    (thunk (disk-list rows (woo-list-names "/pkg-register"))))
		   (frame:skip))))
