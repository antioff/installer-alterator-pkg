; Copyright (C) 2008-2009  Stanislav Ievlev <inger@altlinux.org>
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
