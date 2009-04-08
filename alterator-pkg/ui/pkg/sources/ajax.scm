(define-module (ui pkg sources ajax)
	       :use-module (alterator ajax)
	       :export (init))

(define (advanced)
  (form-replace "/pkg/sources/mirrors" 'name (form-value "name")))

(define (init)
  (form-bind "advanced" "click" advanced))

