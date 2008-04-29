(document:surround "/std/frame")
(document:insert "/std/functions")

(document:envelop with-translation _ "alterator-pkg")

(define *name* (global 'name))

width 600
height 400
title (_ "License agreement")

(gridbox columns "5;90;5"
	 ;;
	 (spacer)
	 (label text (_ "This package has a non-free license that may restrict installation."))
	 (spacer)

	 ;;
	 (spacer)
	 (label text (_ "Please read the following license carefully:"))
	 (spacer)

	 ;;
	 (spacer)
	 (document:id license (textbox "<p></p>"))
	 (spacer)

	 ;;
	 (spacer)
	 (label text (_ "Install the package anyway?"))
	 (spacer)

	 (label colspan 3)

	 ;;
	 (spacer)
	 (hbox align "left"
	       (button text (_ "Yes") (when clicked (document:end #t)))
	       (button text (_ "No") (when clicked (document:end #f)))))

(document:root
  (when loaded
    (woo-catch
      (thunk (license url (woo-get-option (woo-read-first '/notes 'name *name*)
				           'url)))
      (lambda args (license text (string-append "<b>" (_ "License file not found") "</b>"))))))
