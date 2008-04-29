(document:surround "/std/frame")
(document:insert "/std/functions")

(document:envelop with-translation _ "alterator-pkg")


(define *total* (global 'total))
(define *error-text* (global 'error-text))

(label (format #f "<b>~A: </b>~A<br/><b>~A: </b>~A<br/>~A"
               (_ "Please insert CDROM labeled as")
               (or (global 'name) (_ "Unknown"))
               (_ "Into drive")
               (or (global 'drive) (_ "Unknown"))
               (_ "Press 'Next' button to continue"))
       align "center")

(frame:on-next (thunk (frame:replace "/pkg/install"
                                     'notify "y"
				     'error-text *error-text*
				     'total *total*)
		      'cancel))

(document:root (when loaded
                 (frame:next-activity #t)
                 (frame:back-activity #f)))
