(document:surround "/std/frame")

;;; UI

(gridbox
  columns "100"
  margin "50"
  (document:id question (label))
  (document:id profiles (listbox)))

;;; Logic

(frame:on-next (thunk
		 (catch/message
		   (thunk (woo-write "/pkg-profiles" 'current (profiles value))))))

(document:root
  (when loaded
    (catch/message
      (thunk
        (let ((data (woo-read-first "/pkg-profiles")))
          (question text (string-append (woo-get-option data 'question) ":"))
          (profiles enumref "/pkg-profiles"
                    value (woo-get-option data 'current)))))))

