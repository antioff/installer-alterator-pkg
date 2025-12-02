; Copyright (C) 2008-2009  Stanislav Ievlev <inger@altlinux.org>
; Copyright (C) 2009  Sergey V Turchin <zerg@altlinux.org>
; Copyright (C) 2011  Andrey Cherepanov <cas@altlinux.org>
; Copyright (C) 2011  Mikhail Efremov <sem@altlinux.org>
; Copyright (C) 2013  Andrey Cherepanov <cas@altlinux.org>
; Copyright (C) 2018  Michael Shigorin <mike@altlinux.org>
; Copyright (C) 2024  Ajrat Makhmutov <rauty@altlinux.org>
;
; This program is free software: you can redistribute it and/or modify
; it under the terms of the GNU General Public License as published by
; the Free Software Foundation, either version 3 of the License, or
; (at your option) any later version.
;
; This program is distributed in the hope that it will be useful,
; but WITHOUT ANY WARRANTY; without even the implied warranty of
; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
; GNU General Public License for more details.
;
; You should have received a copy of the GNU General Public License
; along with this program. If not, see <https://www.gnu.org/licenses/>.
(document:surround "/std/frame")

(define (stop)
  (remove-mailbox message-handler)
  (remove-mailbox error-handler))

;;; Feature: counter
(define *total* (make-cell 0))
(define (total++ value)
  (cell-set! *total* (+ (cell-ref *total*) value)))

(define (string-prefix-at-pos str prefix pos)
  (and (string-prefix? prefix str)
       (list-ref (string-cut str #\:) pos)))

;;; Feature: error message
(define *error-text* (make-cell '()))

(define (error-handler msg)
  (and-let* ((txt (cond-plistq 'error msg #f)))
            (cell-set! *error-text* (append1 (cell-ref *error-text*) txt))))

(define (stage v)
  (cell-set! *total* 0)
  (progress maximum 0 value 0)
  (stage-l text (bold v))
  (status-l text ""))

(define (message-handler args)
  (and-let* ((msg (cond-plistq 'message args #f)))
            (cond
             ;;stages
             ((string=? "pkg-install:stage-index" msg)
              (stage (_ "Building packages list")))
             ((string=? "pkg-install:stage-rpm" msg)
              (stage (_ "Installing base system")))
             ((string=? "pkg-install:stage-install-base" msg)
              (stage (_ "Installing software"))
              (status-l text (_ "Loading package information...")))
             ((string=? "pkg-install:stage-install-rest" msg)
              (stage (_ "Installing additional software"))
              (status-l text (_ "Loading package information...")))

             ;;yesno/finish/change
	     ((string-prefix? "apt-get:media-change:" msg)
              (stop)
              (let* ((msg (string-cut msg #\:))
                     (drive (list-ref msg 2))
                     (name (list-ref msg 3)))
                (frame:replace "/pkg/cdrom"
		               'drive drive
			       'name name
			       'error-text (cell-ref *error-text*)
			       'total (cell-ref *total*))))
	     ((string=? msg "apt-get:wait-yes-no:")
	      (woo-write "/pkg-install/notify" 'message "y")) ;;always yes to confirmation
             ((string-prefix-at-pos msg "pkg-install:finish:" 2) =>
              (lambda(result)
                (stop)
                (if (string=? result "0")
		    (frame:next)
		    (frame:replace "/pkg/error"
		                   'message
		                   (string-join (reverse (cell-ref *error-text*)) (string #\newline) )))))
             ;;status collection
             ((string-prefix-at-pos msg "apt-get:status:upgrade:" 3) =>
              (lambda(count)
                (total++ (string->number count))))
             ((string-prefix-at-pos msg "apt-get:status:install:" 3) =>
              (lambda(count)
                (total++ (string->number count))))

             ;;download progress
             ((string-match "^Get:[0-9]+" msg)
	      ;(progress text (_ "Acquiring packages..."))
	      (progress value (+ (progress value) 1))
	      (progress maximum (cell-ref *total*)))

             ;;install progress
             ((string-prefix?  "Preparing..." msg)
              ;(progress text (_ "Installing packages..."))
              (progress maximum (cell-ref *total*) value 0))
	     ; rpm-4.0.4, stdout: "1: pkg ################ [ 10%]"
	     ; rpm-4.0.4,  piped: "pkg ##########################"
	     ; rpm-4.13, anyways: " 1: pkg-1.2.3-alt4 #### [ 10%]"
	     ; note that long pkgnames/versions can get truncated!
             ((string-match "^([ 0-9]+: )?([^[:blank:]#]+)[[:space:]]*#.+" msg) =>
              (lambda(m)
	        (progress value (+ (progress value) 1))
		(status-l text (match:substring m 2)))))))

(define (slideshow-config)
  (catch/message
	(lambda()
	  (let ((config (woo-read-first "/pkg-install/slideshow-config")))
		(sl step (woo-get-option config 'step))
		(sl once (woo-get-option config 'once))
		(sl url (woo-get-option config 'url))))))


;;; UI

(frame:on-back (thunk (frame:replace "/pkg/groups") 'cancel))

(box
  orientation "vertical"
  margin 10
  (document:id sl (slideshow))
  (label)
  (document:id stage-l (label))
  (document:id progress (progressbar maximum 1 value 1 text ""))
  (document:id status-l (label)))

;;; Logic
(document:root (when loaded
                 (woo-write "pkg-install-init")
                 (and (global 'frame:next) (frame:next-activity #f))
                 (and (global 'frame:next) (frame:back-activity #f))
                 (add-mailbox message-handler)
                 (add-mailbox error-handler)
                 (slideshow-config)
                 (sl start #t)
		 (and (global 'total) (total++ (global 'total)))
		 (and (global 'error-text)
		      (cell-set! *error-text* (append (cell-ref *error-text*) (global 'error-text))))
                 (if (global 'notify)
                     (woo-write "/pkg-install/notify" 'message (global 'notify))
                     (woo-write "/pkg-install" 'lists (global 'lists)))))
