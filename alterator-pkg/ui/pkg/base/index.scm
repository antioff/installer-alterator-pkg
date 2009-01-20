(document:surround "/std/frame")

(define (pkg-replace . args)
  (remove-mailbox pkg-message-handler)
  (apply frame:replace args))

(define (pkg-message-handler args)
  (and-let* ((msg (cond-plistq 'message args #f)))
	    (cond
	      ;;yesno/finish/change
	      ((string-prefix? "pkg-base:begin" msg)
	       'ignore)
	      ((string-prefix? "pkg-base:end" msg)
	       (pkg-replace "/pkg/groups"))
	      ((string-prefix? "pkg-base:error:" msg)
	       (lbl text (format #f
				 "<font color=\"red\"><b>~A:</b></font><br/><pre>~A</pre>~%"
				 (_ "Critical error")
				 (substring msg (string-length "pkg-base:error:"))))))))
;;; UI
(frame:on-next (remove-mailbox pkg-message-handler))
(frame:on-back (remove-mailbox pkg-message-handler))

(gridbox columns "100"
        margin 50
	(document:id lbl (label (_ "Installing base system. Please wait..."))))

;;; Logic
(document:root (when loaded
                 (catch/message
                   (lambda()
			(and (global 'frame:next) (frame:next-activity #f))
			(and (global 'frame:next) (frame:back-activity #f))
			(add-mailbox pkg-message-handler)
			(woo-write "/pkg-base")))))
