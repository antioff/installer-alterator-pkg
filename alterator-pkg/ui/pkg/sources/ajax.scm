(define-module (ui pkg sources ajax)
	       :use-module (alterator ajax)
	       :export (init))

(define (advanced)
  (form-replace (format #f "/pkg/sources/mirrors?name=~A" (form-value "name"))))

(define (init)
  (form-bind "advanced" "click" advanced))

