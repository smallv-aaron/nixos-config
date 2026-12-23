;;; ox-typst-touying.el --- Org to Touying slides and handout, through ox-typst  -*- lexical-binding: t; -*-

;;; Commentary:
;; An Org export for Touying (Typst slides), next to ox-typst's plain Typst
;; export: C-c C-e t.  One Org file gives FILE.typ, then three PDFs, one per
;; Touying export mode (--input export-mode=..):
;; - FILE-slides.pdf, presentation: a page per reveal step, for presenting,
;;   with FILE-slides.pdfpc (notes and steps for the pdfpc presenter console);
;; - FILE-print.pdf, handout: a page per slide with every step shown, to
;;   share or print;
;; - FILE-handout.pdf, article: the A4 handout, flowing text.
;;
;; The Org file loads Touying and a theme itself, for example:
;;   #+typst_header: #import "style.typ": *
;;   #+typst_header: #show: deck.with(...)
;;
;; What changes from ox-typst, for this export only:
;; - Headings are markup (== Title): Touying splits slides on those, not on
;;   #heading(level: n), and they carry no numbers.
;; - Pictures and tables are centred, not put in a figure: Touying 0.8 fails
;;   on a figure without a caption.
;; - Bullet lists are markup, so a list item ending in @@typst:#pause@@ puts
;;   the pause between items, where Touying finds it.

;;; Code:

(require 'ox-typst)

(defun org-touying-headline (headline contents info)
  "Transcode HEADLINE as a markup heading, with CONTENTS, using INFO."
  (concat (make-string (org-export-get-relative-level headline info) ?=)
          " " (org-export-data (org-element-property :title headline) info)
          "\n" contents))

(defun org-touying-plain-list (plain-list contents info)
  "Transcode PLAIN-LIST; bullet lists become markup.  CONTENTS, INFO as usual."
  (if (not (eq (org-element-property :type plain-list) 'unordered))
      (org-typst-plain-list plain-list contents info)
    (concat
     (mapconcat
      (lambda (item)
        (let* ((text (org-trim (org-export-data item info)))
               (pause (string-suffix-p "#pause" text))
               (text (org-trim (string-remove-suffix "#pause" text))))
          (concat "- " (replace-regexp-in-string "\n" "\n  " text)
                  (when pause "\n#pause"))))
      (org-element-contents plain-list) "\n")
     "\n\n")))

(defun org-touying--figure (orig content element info)
  "Centre CONTENT for Touying; call ORIG with ELEMENT and INFO otherwise."
  (if (eq (org-export-backend-name (plist-get info :back-end)) 'touying)
      (format "#align(center)[%s]" content)
    (funcall orig content element info)))

(advice-add 'org-typst--figure :around #'org-touying--figure)

(org-export-define-derived-backend 'touying 'typst
  :translate-alist '((headline . org-touying-headline)
                     (plain-list . org-touying-plain-list))
  :menu-entry
  '(?t "Export to Touying"
       ((?f "As Typst file" org-touying-export-to-typst)
        (?p "As slides, print and handout PDFs" org-touying-export-to-pdf)
        (?o "As PDFs and open slides"
            (lambda (a s v b)
              (org-open-file (org-touying-export-to-pdf a s v b)))))))

;;;###autoload
(defun org-touying-export-to-typst (&optional _async subtreep visible-only body-only ext-plist)
  "Export the Org buffer to a Typst file for Touying; return its name.
SUBTREEP, VISIBLE-ONLY, BODY-ONLY and EXT-PLIST are as in `org-export-to-file'."
  (interactive)
  (setq org-typst--file-paths nil)
  ;; Picture paths go on the typst command line, which ox-typst writes at the
  ;; top of the file; running the file with sh runs it: with $OUT and $MODE it
  ;; compiles; with CMD="eval --in" and $EVAL an expression it prints that.
  (let ((org-typst-process
         "typst ${CMD:-c} \"%s\" ${EVAL:-\"$OUT\" --input export-mode=$MODE}")
        (org-typst-heading-numbering 'none))
    (org-export-to-file 'touying (org-export-output-file-name ".typ" subtreep)
      nil subtreep visible-only body-only ext-plist)))

;;;###autoload
(defun org-touying-export-to-pdf (&optional async subtreep visible-only body-only ext-plist)
  "Export to Typst, then compile BASE-slides.pdf, BASE-print.pdf and BASE-handout.pdf.
Return the slides' file name.  The arguments are as in
`org-touying-export-to-typst'."
  (interactive)
  (let* ((typ (expand-file-name
               (org-touying-export-to-typst async subtreep visible-only body-only ext-plist)))
         (base (file-name-sans-extension typ))
         (log (get-buffer-create "*Org Touying compile*"))
         (default-directory (file-name-directory typ)))
    (with-current-buffer log (erase-buffer))
    (dolist (job `(("presentation" . ,(concat base "-slides.pdf"))
                   ("handout" . ,(concat base "-print.pdf"))
                   ("article" . ,(concat base "-handout.pdf"))))
      (let ((process-environment (append (list (concat "OUT=" (cdr job))
                                               (concat "MODE=" (car job)))
                                         process-environment)))
        (unless (zerop (call-process "sh" nil log nil typ))
          (display-buffer log)
          (user-error "Typst failed for %s; see *Org Touying compile*"
                      (file-name-nondirectory (cdr job))))))
    ;; pdfpc reads FILE-slides.pdfpc beside the PDF: notes, and which pages
    ;; are steps of one slide.
    (let ((process-environment (append (list "CMD=eval --in"
                                                   "EVAL=query(<pdfpc-file>).first().value")
                                             process-environment)))
      (with-temp-file (concat base "-slides.pdfpc")
        (unless (zerop (call-process "sh" nil (list t nil) nil typ))
          (user-error "Could not write %s-slides.pdfpc" (file-name-nondirectory base)))))
    (let ((name (file-name-nondirectory base)))
      (message "Wrote %s-slides.pdf (with .pdfpc), %s-print.pdf and %s-handout.pdf"
               name name name))
    (concat base "-slides.pdf")))

(provide 'ox-typst-touying)
;;; ox-typst-touying.el ends here
