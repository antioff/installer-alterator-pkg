(document:surround "/std/frame")
(document:insert "/std/functions")

(document:envelop with-translation _ "alterator-pkg")

;;; Functions

(define (message-handler . args)
  (woo-catch/ignore
    (thunk
      (let* ((data (woo-read-first "/pkg-upgrade"))
	     (data-msg (woo-get-option data 'msg))
	     (data-state (woo-get-option data 'state)))
	(msg text data-msg)
	((widgets check-button
		  cancel-button
		  continue-button
		  update-button) visibility #f)
	(cond
	  ((string=? data-state "ready")
	   ((widgets check-button update-button)
	    visibility #t))
	  ((member data-state '("upgrade" "check"))
	   (cancel-button visibility #t))
	  ((string=? data-state "waiting")
	   (continue-button visibility #t)))))))


(define (do-pkg button-name)
  (woo-catch/message
    (thunk (woo-write "/pkg-upgrade" button-name #t))))

;;; UI

(gridbox 
  columns "10;80;10"

  ;;
  (spacer)
  (document:id msg (textbox ""))
  (spacer)

  ;;
  (spacer)
  (hbox align "left"
    (document:id check-button
		 (button (_ "Check for updates")
		         align "left"
			 (when clicked (do-pkg 'check))))
    (document:id update-button
	       (button (_ "Update system")
	               align "left"
		       (when clicked (do-pkg 'upgrade))))
    (document:id cancel-button
		 (button (_ "Cancel")
		         align "left"
			 (when clicked (do-pkg 'cancel) (message-handler))))
    (document:id continue-button
		 (button (_ "Continue")
		         align "left"
			 (when clicked (do-pkg 'continue)))))

  (spacer))

(frame:on-leave (thunk (remove-mailbox message-handler)))

(document:root
  (when loaded
    (woo-catch/message
      (thunk
	(add-mailbox message-handler)
	(message-handler)))))

