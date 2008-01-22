(document:surround "/std/frame")
(document:insert "/std/functions")

(document:envelop with-translation _ "alterator-pkg")

(define *name* (global 'name))

width 600
height 400
title (_ "License agreement")

(gridbox columns "10;80;10"
	 ;;
	 (spacer)
	 (label (string-append "<p><b>"
			       (_ "This package has a non-free license that may restrict installation.<br/>Please read the following license carefully")
			       "</b></p>"))
	 (spacer)
   
	 ;;
	 (spacer)
	 (document:id license (textbox "<p></p>"))
	 (spacer)

	 ;;
	 (spacer)
	 (label (string-append "<b>" (_ "Install the package anyway?") "</b>"))
	 (spacer)
   
	 ;;
	 (spacer)
	 (hbox align "center"
	       (button (_ "Yes") (when clicked (document:end #t)))
	       (button (_ "No") (when clicked (document:end #f)))))

(document:root
  (when loaded
    (woo-catch
      (thunk (license text (woo-get-option (woo-read-first '/license 'name *name*)
				           'license)))
      (lambda args (license text (string-append "<b>" (_ "License file not found") "</b>"))))))
