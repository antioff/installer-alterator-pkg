; Copyright (C) 2025  Fedor Moseichuck <phobos@altlinux.org>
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

(define *option-mappings* (make-cell '()))

(define *widget-registry* (make-cell '()))

(define *parent-package-lists* (make-cell ""))

(define *groups-list* (make-cell #f))

(define *group-content-cache* (make-hash-table))

(define (pkg-lookup-field pkg-groups id field)
  (if (not-empty-string? id)
    (woo-get-option
      (car
        (filter (lambda (x) (string=? (woo-get-option x 'name) id)) pkg-groups))
	  field)))

(define (pkg-exists? name)
  (and
    (not-empty-string? name)
    (any
      (lambda (x) (string=? (woo-get-option x 'name) name))
      (cell-ref *groups-list*))))

(define (string-prefix-at-pos str prefix pos)
  (and (string-prefix? prefix str)
       (list-ref (string-cut str #\:) pos)))

(define (pkg-size-string msg)
  (if (string-null? msg)
    msg
    (let* ((len (- (string-length msg) 1))
	   (first-msg (substring msg 0 len))
	   (last-msg (string-ref msg len)))
      (string-append
	first-msg
	(case last-msg
	  ((#\k) (_ " kB"))
	  ((#\M) (_ " MB"))
	  ((#\G) (_ " GB"))
	  ((#\T) (_ " TB"))
	  (else (string last-msg)))))))

(define (pkg-size-label msg)
  (size text (format #f "~A: ~A" (_ "Required disk space") msg)))

(define (pkg-message-handler msg)
  (and-let* ((msg (cond-plistq 'message msg #f)))
	    (cond
	      ((string=? msg "pkg-size:start")
	       (pkg-size-label (_ "calculating...")))
	      ((string-prefix-at-pos msg "apt-get:status:disk-size:" 3)
	        => (lambda(msg) (pkg-size-label (pkg-size-string msg))))
	      ((string-prefix-at-pos msg "pkg-size:finish" 2) =>
	        (lambda(result)
		  (if (string=? result "100")
		    (begin
		      (pkg-size-label (_ "unable to install in selected configuration"))
		      (frame:next-activity #f)
		    )
		    (frame:next-activity #t)))))))

(define (pkg-error-handler msg)
  (and-let* ((error-text (cond-plistq 'error msg #f)))
	    (format #t "alterator-pkg: ~S~%" error-text)))

(define (make-pkg-size)
  (add-mailbox pkg-message-handler)
  (add-mailbox pkg-error-handler)
  (pkg-size-label "0 kB"))

(define (remove-pkg-size)
  (remove-mailbox pkg-message-handler)
  (remove-mailbox pkg-error-handler))

(define (update-group-details group)
  (let ((group (cond
                 ((string? group) group)
                 ((symbol? group) (symbol->string group))
                 (else (format #f "~A" group)))))

    (if (not-empty-string? group)
        (let ((cached-content (hash-ref *group-content-cache* group 'not-found)))

          (if (not (eq? cached-content 'not-found))
              (begin
                 (details text cached-content))

              (begin
                (let* ((raw-obj (woo-read-first "/pkg-groups" 'group group))
                       (raw-content (if raw-obj (woo-get-option raw-obj 'content) #f))
                       (safe-content (if (string? raw-content) raw-content "")))

                  (hash-set! *group-content-cache* group safe-content)
                  (details text safe-content)))))

        (details text ""))))

(define (details-pane-update)
  (form-update-visibility "details-box" (form-value "show-details")))

(define (is-before-disk-partitioning)
  (if (not (file-exists? "/tmp/fstab"))
  #t
  #f))

(define (go-next-frame)
  (if (is-before-disk-partitioning)
    (frame:next)
    (frame:replace "/pkg/install" 'lists (pkg-install-list))))

(define (is-required? group-name)
  (let ((group-data (find (lambda (g)
                            (string=? (woo-get-option g 'name) group-name))
                          (cell-ref *groups-list*))))
    (if group-data
        (let ((required (woo-get-option group-data 'required)))
          (or (string=? required "yes")
              (string=? required "true")))
        #f)))

(define (find-required-index category-options)
  (let loop ((opts category-options)
             (index 0))
    (if (null? opts)
        0
        (let ((opt-name (getf (car opts) "name")))
          (if (is-required? opt-name)
              index
              (loop (cdr opts) (+ index 1)))))))

(define (getf plist key)
  (let loop ((lst plist))
    (if (null? lst) #f
        (if (string=? (car lst) key) (cadr lst) (loop (cddr lst))))))

(define (register-widget name widget-creator)
  (cell-set! *widget-registry*
             (acons name widget-creator (cell-ref *widget-registry*))))

(define (get-widget-creator name)
  (assoc-ref (cell-ref *widget-registry*) name))

(define (get-widget-value name)
  (let ((creator (get-widget-creator name)))
    (if creator
        (let ((widget (creator)))
          widget)
        #f)))

(define (create-dynamic-package-selector)
  (cell-set! *option-mappings* '())
  (cell-set! *widget-registry* '())

  (let* ((all-pkg-groups (woo-list "/pkg-groups"))
        (materialized-groups (map (lambda (g)
                                    (list "name"   (woo-get-option g 'name)
                                          "parent" (woo-get-option g 'parent)
                                          "label"  (woo-get-option g 'label)
                                          "lists"  (woo-get-option g 'lists)))
                                   all-pkg-groups))
         (parent-names (delete-duplicates
                         (filter-map (lambda (g)
                                       (let ((p (getf g "parent")))
                                         (if (not (string-null? p)) p #f)))
                                     materialized-groups)))

         (categories (filter (lambda (g)
                               (and (string-null? (getf g "parent"))
                                    (any (lambda (p) (string-suffix? p (getf g "name")))
                                         parent-names)))
                             materialized-groups))

         (options    (filter (lambda (g) (not (string-null? (getf g "parent")))) materialized-groups))

         (apps       (filter (lambda (g)
                               (and (string-null? (getf g "parent"))
                                    (not (any (lambda (p) (string-suffix? p (getf g "name")))
                                              parent-names))))
                             materialized-groups)))

         (let ((cat-pkg-lists (filter-map (lambda (cat)
                                       (let ((l (getf cat "lists")))
                                         (if (and (string? l) (not-empty-string? l)) l #f)))
                                     categories)))
         (cell-set! *parent-package-lists* (string-join cat-pkg-lists " ")))

    (cell-set! *groups-list* all-pkg-groups)

    (for-each
      (lambda (category)
        (let* ((category-name (getf category "name"))
               (category-options (filter (lambda (opt)
                                           (string-suffix? (getf opt "parent") category-name))
                                         options)))
          (register-option-mapping category-name category-options)))
      categories)

    (let ((category-widgets
            (append-map
              (lambda (category)
                (let* ((category-name (getf category "name"))
                       (category-label (getf category "label"))
                       (category-options (filter (lambda (opt)
                                                   (string-suffix? (getf opt "parent") category-name))
                                                 options))
                       (widget-name (string->symbol (string-append "category-" category-name))))

                  (let ((radiolist-widget
                          (radiolistbox
                            name widget-name
                            rows (map (lambda (opt) (getf opt "label")) category-options)
                            current (find-required-index category-options)
                            min-height 150
                            (when changed
                              (check-pkg-size))
                            (when selected
                              (update-selected-group-details category-name)))))

                    (register-widget category-name (lambda () radiolist-widget))

                    (list
                      (label text (_ category-label))
                      radiolist-widget
                      (spacer)))))
              categories)))

      (let ((app-widgets
              (if (not (null? apps))
                  (let* ((checktree-data (map (lambda (app)
                                                (list (getf app "name") "" (getf app "label")))
                                              apps))
                         (required-ids (map (lambda (app) (getf app "name"))
                                            (filter (lambda (app) (is-required? (getf app "name"))) apps)))

                         (checktree-widget (checktree
                                            name 'additional-apps-list
                                            rows checktree-data
                                            current-rows required-ids
                                            min-height 120
                                            (when changed
                                              (check-pkg-size))
                                            (when selected
                                              (update-additional-apps-details)))))

                    (register-widget "additional-apps" (lambda () checktree-widget))
                    (list
                      (spacer)
                      (label text (_ "Additional applications:"))
                      checktree-widget))
                  '())))

        (append category-widgets app-widgets)))))

(define (get-selected-categories)
  (let ((selected '())
        (registry (cell-ref *widget-registry*)))

    (for-each
      (lambda (entry)
        (let ((name (car entry))
              (creator (cdr entry)))

          (if (procedure? creator)
              (let ((widget (creator)))
                (if (procedure? widget)
                    (let ((current-value (widget current)))
                      (if current-value
                          (set! selected (acons name current-value selected)))))))))
      registry)
    selected))

(define (update-additional-apps-details)
  (let ((creator (get-widget-creator "additional-apps")))
    (if creator
        (let ((widget (creator)))
          (update-group-details (widget current))))))

(define (get-selected-apps)
  (let ((creator (get-widget-creator "additional-apps")))
    (if creator
        (let ((widget (creator)))
          (let ((rows (widget current-rows)))
            (if (or (not rows) (eq? rows #f))
                '()
                rows)))
        '())))

(define (register-option-mapping category-name options)
  (let ((mapping (map (lambda (opt index)
                        (list index
                              (getf opt "name")
                              (getf opt "label")
                              (getf opt "lists")))
                      options
                      (iota (length options)))))

    (cell-set! *option-mappings*
               (acons category-name mapping (cell-ref *option-mappings*)))))


(define (get-selected-package-lists)
  (let ((package-lists '()))

    (let ((selected-categories (filter (lambda (pair)
                                         (not (string=? (car pair) "additional-apps")))
                                       (get-selected-categories))))

      (for-each (lambda (category-pair)
                  (let* ((category-name (car category-pair))
                         (selected-index (cdr category-pair))
                         (mapping (assoc-ref (cell-ref *option-mappings*) category-name)))

                    (if (and mapping (>= selected-index 0))
                        (let ((option-entry (assoc selected-index mapping)))
                          (if option-entry
                              (let ((package-list (list-ref option-entry 3)))
                                (if (and (string? package-list) (not (string-null? package-list)))
                                    (begin
                                      (set! package-lists (cons package-list package-lists))))))))))
                selected-categories))

    (let ((selected-app-names (get-selected-apps))
          (all-groups (cell-ref *groups-list*)))

      (for-each (lambda (app-name)
                  (let* ((group-data (find (lambda (g) (string=? (woo-get-option g 'name) app-name))
                                           all-groups)))
                    (if group-data
                        (let ((pkg-list (woo-get-option group-data 'lists)))
                          (if (and (string? pkg-list) (not (string-null? pkg-list)))
                              (begin
                                (set! package-lists (cons pkg-list package-lists))))
                          )
                        )))
                selected-app-names))

    package-lists))

(define (pkg-install-list)
  (let* ((selected-lists (get-selected-package-lists))
         (parent-lists (cell-ref *parent-package-lists*)))

    (let ((all-lists (if (and parent-lists (not (string-null? parent-lists)))
                       (string-append parent-lists " " (string-join selected-lists " "))
                       (string-join selected-lists " "))))
    all-lists)))

(define (check-pkg-size)
  (let ((install-list (pkg-install-list)))
    (woo-write "/pkg-size" 'lists install-list 'language (form-value "language"))))

(define (update-selected-group-details category-name)
  (if category-name
      (let* ((selected-categories (get-selected-categories))
             (category-pair (assoc category-name selected-categories)))

        (if category-pair
            (let* ((selected-index (cdr category-pair))
                   (mapping (assoc-ref (cell-ref *option-mappings*) category-name)))

              (if (and mapping (>= selected-index 0))
                  (let ((option-entry (assoc selected-index mapping)))
                    (if option-entry
                        (let ((group-name (list-ref option-entry 1)))
                          (update-group-details group-name))))))))))

(define (apply-profile-to-widgets groups)
  (let ((registry (cell-ref *widget-registry*))
        (mappings (cell-ref *option-mappings*)))

    (for-each
      (lambda (entry)
        (let ((category-name (car entry))
              (creator (cdr entry)))

          (if (not (string=? category-name "additional-apps"))
              (let ((mapping (assoc-ref mappings category-name)))
                (if mapping
                    (begin
                      (let ((selected-option (find-matching-option mapping groups)))
                        (if selected-option
                            (let ((index (car selected-option)))
                              (set-radiolistbox-value category-name index))))))))))
      registry)

    (set-apps-selection groups)))

(define (find-matching-option mapping groups)
  (let loop ((entries mapping))
    (if (null? entries)
        (begin #f)
        (let* ((entry (car entries))
               (index (list-ref entry 0))
               (name (list-ref entry 1)))
          (if (member name groups)
              (begin
                entry)
              (loop (cdr entries)))))))

(define (set-radiolistbox-value category-name index)
  (let ((creator (get-widget-creator category-name)))
    (if creator
        (let ((widget (creator)))
          (widget current index))
        #f)))

(define (set-apps-selection names)
  (let ((creator (get-widget-creator "additional-apps")))
    (if creator
        (let ((widget (creator)))
          (widget current-rows names))
        #f)))

(define (reset-all-widgets)
  (let ((registry (cell-ref *widget-registry*)))

    (for-each
      (lambda (entry)
        (let ((category-name (car entry)))
          (if (not (string=? category-name "additional-apps"))
              (begin
                (set-radiolistbox-value category-name 0)))))
      registry)

    (set-apps-selection '())))

(define (pkg-profile-fill)
  (let ((profiles (woo-list "/pkg-groups" 'objects "profiles")))
    (form-update-enum "profile" profiles)))

(define (pkg-profile-groups profile)
  (if (not-empty-string? profile)
    (let* ((profiles-list (woo-list "/pkg-groups" 'objects "profiles"))
           (filtered (filter (lambda (x)
                              (string=? (woo-get-option x 'name) profile))
                            profiles-list)))
      (if (not (null? filtered))
          (let* ((groups-string (woo-get-option (car filtered) 'groups))
                 (groups-list (filter (lambda (y) (pkg-exists? y))
                                     (string-split groups-string #\ ))))
            groups-list)
          (begin
            '())))
    (begin
      '())))

(define (pkg-profile-apply)
  (let* ((profile-name (cadr (form-value-list '("profile"))))
         (groups (pkg-profile-groups profile-name)))

    (if (not (null? groups))
        (begin
          (apply-profile-to-widgets groups))
        (begin
          (reset-all-widgets)))

    (check-pkg-size)))

(gridbox
  columns "1;3;1"

  (spacer)
  (gridbox columns "0;0"
    (label text (_ "Profiles and groups that were selected at this stage of installation in previous versions can now be selected after rebooting the installed system")
      visibility (woo-get-option
        (woo-read-first "/pkg-groups" 'objects "notifi_transfer_select_grp") 'show_message))
    (label text "" name "details-pane" visibility #f))
  (spacer)

  (spacer)
  (gridbox visibility (not (null-list? (woo-list "/pkg-groups" 'objects "profiles")))
    columns "1;99"
    (label text (_ "Profile:"))
    (combobox name "profile"
              (when changed
                    (pkg-profile-apply)
                    (check-pkg-size))))
  (spacer)

  (spacer)
  (gridbox columns "0;0"
    (document:id main-package-container
      (gridbox columns "1"
        (create-dynamic-package-selector)))
    (document:id details-vbox (vbox
      visibility (woo-get-option
                  (woo-read-first "/pkg-groups" 'objects "pkg_groups-config")
                  'expand_description)
      name "details-box"
      (label text (_ "Selected group contains:") name "details-label")
      (document:id details (textbox text "" name "details-pane" alterability #f))
    ))
  )
  (spacer)

  (spacer)
  (document:id size (label text (_ "Preparing...")))
  (check-pkg-size)
  (spacer)

  (spacer)
  (checkbox
    name "show-details"
    text (_ "Show group details")
    state (woo-get-option
          (woo-read-first "/pkg-groups" 'objects "pkg_groups-config") 'expand_description)
    (when toggled
      (details-pane-update)
    )
  )
  (spacer))

(frame:on-next (thunk (remove-pkg-size)
              (check-pkg-size)
              (woo-write "pkg-groups-cleanup")
              (go-next-frame)
              'cancel))

(frame:on-back (thunk (remove-pkg-size)))

(document:root
  (when loaded
    (woo-catch/message
      (thunk
        (if (is-before-disk-partitioning)
            (frame:back-activity #t)
            (frame:back-activity #f))

        (let* ((pkg-groups (woo-list "/pkg-groups")))
          (if (null? pkg-groups)
              (go-next-frame)
              (begin
                (woo-write "pkg-groups-init")
                (pkg-profile-fill)
                (make-pkg-size)
                (check-pkg-size)
)))))))
