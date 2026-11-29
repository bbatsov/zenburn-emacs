;;; zenburn-test.el --- Tests for zenburn-theme -*- lexical-binding: t -*-

;;; Commentary:
;;
;; Buttercup test suite for the Zenburn theme.
;;
;; Face assertions read directly from the `theme-face' property rather
;; than going through `face-attribute' - in batch mode, faces aren't
;; recomputed to reflect theme specs, so `face-attribute' would miss
;; what the theme actually sets.  `theme-face' is the source of truth.
;;

;;; Code:

(require 'buttercup)
(require 'seq)
(require 'zenburn-face-audit
         (expand-file-name
          "zenburn-face-audit.el"
          (file-name-directory
           (or load-file-name buffer-file-name default-directory))))


;; Make the theme loadable from the project root.
(let ((dir (file-name-directory
            (or load-file-name buffer-file-name default-directory))))
  (add-to-list 'custom-theme-load-path
               (expand-file-name ".." dir)))

(defconst zenburn-test--source-file
  (expand-file-name
   "../zenburn-theme.el"
   (file-name-directory (or load-file-name buffer-file-name default-directory)))
  "Path to the theme source, for the checks that read it as text.")

(defun zenburn-test--hex-p (color)
  "Return non-nil if COLOR is a six-digit hex string.
A few faces use named colors such as \"grey70\", which we can't measure
without a display, so they sit outside the contrast checks."
  (and (stringp color) (string-match-p "\\`#[0-9a-fA-F]\\{6\\}\\'" color)))

(defun zenburn-test--luminance (hex)
  "Return the WCAG relative luminance of the color HEX."
  (let ((channels (mapcar
                   (lambda (offset)
                     (let ((v (/ (string-to-number
                                  (substring hex offset (+ offset 2)) 16)
                                 255.0)))
                       (if (<= v 0.04045) (/ v 12.92)
                         (expt (/ (+ v 0.055) 1.055) 2.4))))
                   '(1 3 5))))
    (+ (* 0.2126 (nth 0 channels))
       (* 0.7152 (nth 1 channels))
       (* 0.0722 (nth 2 channels)))))

(defun zenburn-test--contrast (a b)
  "Return the WCAG contrast ratio between the colors A and B."
  (let* ((la (zenburn-test--luminance a))
         (lb (zenburn-test--luminance b))
         (lighter (max la lb)) (darker (min la lb)))
    (/ (+ lighter 0.05) (+ darker 0.05))))

(defun zenburn-test--color (name)
  "Return NAME's value from the default palette."
  (cdr (assoc name zenburn-default-colors-alist)))

(defun zenburn-test--reload ()
  "Disable and (re-)load the Zenburn theme.
Reloading re-evaluates the theme file, which picks up any let-bound
customization the caller wants to exercise (heading scaling, color
overrides, variable pitch, ...)."
  (when (custom-theme-enabled-p 'zenburn)
    (disable-theme 'zenburn))
  (put 'zenburn 'theme-settings nil)
  (put 'zenburn 'theme-face nil)
  (setq custom-known-themes (delq 'zenburn custom-known-themes))
  (load-theme 'zenburn t))

(defun zenburn-test--face-attr (face attr &optional theme)
  "Return ATTR from FACE's theme-face spec for THEME, or nil.
THEME defaults to `zenburn'.  Reads directly from the theme-face property
so we don't depend on frame-side face recomputation (which is unreliable
in batch)."
  (let* ((theme-face (get face 'theme-face))
         (entry      (assoc (or theme 'zenburn) theme-face))
         (specs      (cadr entry))
         (first      (car specs))
         (props      (cadr first)))
    (plist-get props attr)))

;;; Theme loading smoke test

(describe "theme loading"
  (after-each
    (when (custom-theme-enabled-p 'zenburn)
      (disable-theme 'zenburn)))

  (it "loads without error"
    (expect (load-theme 'zenburn t) :to-be-truthy)
    (expect (custom-theme-enabled-p 'zenburn) :to-be-truthy)))

;;; Palette integrity

(describe "color palettes"
  (it "have hex-formatted values in the positional palette"
    (dolist (entry zenburn-default-colors-alist)
      (expect (cdr entry) :to-match "\\`#[0-9a-fA-F]\\{6\\}\\'")))

  (it "resolve every semantic color to a known palette entry or hex"
    (dolist (entry zenburn-default-semantic-colors-alist)
      (let ((value (cdr entry)))
        (if (symbolp value)
            (expect (assoc (symbol-name value) zenburn-default-colors-alist)
                    :not :to-be nil)
          (expect value :to-match "\\`#[0-9a-fA-F]\\{6\\}\\'"))))))

;;; Heading scaling

(describe "zenburn-scale-org-headlines"
  (after-each
    (when (custom-theme-enabled-p 'zenburn)
      (disable-theme 'zenburn)))

  (describe "when enabled"
    (before-each
      (let ((zenburn-scale-org-headlines t))
        (zenburn-test--reload)))

    (it "scales org-level-1..4"
      (expect (zenburn-test--face-attr 'org-level-1 :height) :to-equal zenburn-height-plus-4)
      (expect (zenburn-test--face-attr 'org-level-2 :height) :to-equal zenburn-height-plus-3)
      (expect (zenburn-test--face-attr 'org-level-3 :height) :to-equal zenburn-height-plus-2)
      (expect (zenburn-test--face-attr 'org-level-4 :height) :to-equal zenburn-height-plus-1))

    (it "leaves org-level-5..8 without a :height"
      (dolist (face '(org-level-5 org-level-6 org-level-7 org-level-8))
        (expect (zenburn-test--face-attr face :height) :to-be nil)))

    (it "scales org-document-title"
      (expect (zenburn-test--face-attr 'org-document-title :height) :to-equal zenburn-height-plus-4)))

  (describe "when disabled (default)"
    (before-each
      (let ((zenburn-scale-org-headlines nil))
        (zenburn-test--reload)))

    (it "leaves org-level-1..4 without a :height"
      (dolist (face '(org-level-1 org-level-2 org-level-3 org-level-4))
        (expect (zenburn-test--face-attr face :height) :to-be nil)))

    (it "leaves org-document-title without a :height"
      (expect (zenburn-test--face-attr 'org-document-title :height) :to-be nil))))

(describe "zenburn-scale-outline-headlines"
  (after-each
    (when (custom-theme-enabled-p 'zenburn)
      (disable-theme 'zenburn)))

  (describe "when enabled"
    (before-each
      (let ((zenburn-scale-outline-headlines t))
        (zenburn-test--reload)))

    (it "scales outline-1..4"
      (expect (zenburn-test--face-attr 'outline-1 :height) :to-equal zenburn-height-plus-4)
      (expect (zenburn-test--face-attr 'outline-2 :height) :to-equal zenburn-height-plus-3)
      (expect (zenburn-test--face-attr 'outline-3 :height) :to-equal zenburn-height-plus-2)
      (expect (zenburn-test--face-attr 'outline-4 :height) :to-equal zenburn-height-plus-1))

    (it "leaves outline-5..8 without a :height"
      (dolist (face '(outline-5 outline-6 outline-7 outline-8))
        (expect (zenburn-test--face-attr face :height) :to-be nil))))

  (describe "when disabled (default)"
    (before-each
      (let ((zenburn-scale-outline-headlines nil))
        (zenburn-test--reload)))

    (it "leaves outline-1..4 without a :height"
      (dolist (face '(outline-1 outline-2 outline-3 outline-4))
        (expect (zenburn-test--face-attr face :height) :to-be nil)))))

;;; Variable pitch toggle

(describe "zenburn-use-variable-pitch"
  (after-each
    (when (custom-theme-enabled-p 'zenburn)
      (disable-theme 'zenburn)))

  (it "inherits variable-pitch when enabled"
    (let ((zenburn-use-variable-pitch t))
      (zenburn-test--reload))
    (expect (zenburn-test--face-attr 'zenburn-variable-pitch :inherit)
            :to-equal 'variable-pitch))

  (it "inherits default when disabled (default)"
    (let ((zenburn-use-variable-pitch nil))
      (zenburn-test--reload))
    (expect (zenburn-test--face-attr 'zenburn-variable-pitch :inherit)
            :to-equal 'default)))

;;; Color overrides

(describe "zenburn-override-colors-alist"
  (after-each
    (when (custom-theme-enabled-p 'zenburn)
      (disable-theme 'zenburn)))

  (it "flows a positional override through to faces"
    (let ((zenburn-override-colors-alist '(("zenburn-bg" . "#123456"))))
      (zenburn-test--reload))
    (expect (zenburn-test--face-attr 'default :background) :to-equal "#123456")))

(describe "zenburn-override-semantic-colors-alist"
  (after-each
    (when (custom-theme-enabled-p 'zenburn)
      (disable-theme 'zenburn)))

  (it "lets a semantic color point at another one"
    (let ((zenburn-override-semantic-colors-alist
           '(("zenburn-doc" . zenburn-comment))))
      (zenburn-test--reload))
    (expect (zenburn-test--face-attr 'font-lock-doc-face :foreground)
            :to-equal (zenburn-test--color "zenburn-green")))

  (it "complains about a color that doesn't exist"
    (let ((zenburn-override-semantic-colors-alist
           '(("zenburn-doc" . zenburn-nope))))
      (expect (zenburn-test--reload) :to-throw 'error)))

  (it "lets a palette override point at another palette entry"
    (let ((zenburn-override-colors-alist '(("zenburn-bg" . zenburn-bg-1))))
      (zenburn-test--reload))
    (expect (zenburn-test--face-attr 'default :background)
            :to-equal (zenburn-test--color "zenburn-bg-1"))))

;;; Package face coverage
;;
;; One entry per package: representative faces that the theme must set.
;; Guards against sections silently disappearing during refactors.

(defconst zenburn-test--package-faces
  '(;; Popular third-party packages, kept free of off-palette colors.
    ;; "eldev audit-faces" checks them in full.
    (helm helm-selection helm-match helm-source-header helm-visible-mark
          helm-ff-directory helm-ff-dotted-directory helm-buffer-not-saved
          helm-grep-lineno helm-ff-rsync-progress-1)
    (lsp-mode lsp-headerline-breadcrumb-path-error-face
              lsp-headerline-breadcrumb-symbols-warning-face
              lsp-dired-path-error-face lsp-installation-buffer-face)
    (popular-packages magit-diff-our-heading magit-diff-added-indicator
                      company-template-field corfu-indexed corfu-quick1
                      vertico-quick1 flycheck-annotate-error-background
                      markdown-highlighting-face)
    ;; Built-in faces whose defaults hardcode colors from outside the palette.
    (basic help-key-binding nobreak-space nobreak-hyphen separator-line
           tool-bar tty-menu-enabled-face tty-menu-selected-face
           minibuffer-nonselected confusingly-reordered textsec-suspicious
           icon-button widget-single-line-field widget-documentation)
    (customize custom-invalid custom-modified custom-set custom-changed
               custom-themed custom-rogue custom-comment
               custom-variable-obsolete)
    (diff diff-error diff-changed-unspecified)
    (ediff ediff-current-diff-Ancestor ediff-fine-diff-Ancestor
           ediff-even-diff-Ancestor ediff-odd-diff-Ancestor)
    (gnus gnus-cite-1 gnus-cite-11 gnus-server-opened gnus-server-denied
          gnus-server-offline gnus-summary-normal-undownloaded mm-uu-extract)
    (hi-lock hi-aquamarine hi-salmon)
    (org org-column org-column-title org-date-selected org-table-header
         org-clock-overlay org-agenda-restriction-lock org-headline-todo
         org-habit-clear-face org-habit-ready-face org-habit-alert-face
         org-habit-overdue-face org-habit-overdue-future-face)
    (ruler-mode ruler-mode-comment-column ruler-mode-goal-column
                ruler-mode-fringes ruler-mode-margins ruler-mode-pad
                ruler-mode-tab-stop)
    (tabs tab-bar-tab-highlight tab-line-tab-inactive-alternate
          tab-line-close-highlight)
    (whitespace whitespace-missing-newline-at-eof)
    (proced proced-cpu proced-mem proced-pid proced-executable
            proced-memory-high-usage proced-run-status-code)
    (package package-mark-install-line package-mark-delete-line)
    (log-view log-view-file log-view-message)
    (elisp-mode elisp-condition elisp-rx elisp-symbol-role
                elisp-symbol-at-mouse elisp-unknown-call)
    (rcirc rcirc-my-nick rcirc-other-nick rcirc-prompt rcirc-server)
    (rst-mode rst-level-1 rst-level-6)
    (todo-mode todo-done todo-mark todo-search todo-top-priority)
    (window-tool-bar window-tool-bar-button window-tool-bar-button-disabled)
    (misc-built-ins cua-rectangle edebug-disabled-breakpoint edmacro-label
                    ert-test-result-expected ert-test-result-unexpected
                    breakpoint-enabled hexl-ascii-region highlight-changes
                    ibuffer-locked-buffer image-dired-thumb-mark makefile-space
                    markdown-ts-code-block-markup-hidden nxml-glyph table-cell
                    which-func cperl-array-face pulse-highlight-face
                    eww-form-file icomplete-vertical-selected-prefix-indicator-face)
    (asciidoc-mode asciidoc-document-title-face asciidoc-title-1-face
                   asciidoc-title-5-face asciidoc-markup-face
                   asciidoc-code-face asciidoc-link-face asciidoc-url-face
                   asciidoc-metadata-key-face asciidoc-highlight-face
                   asciidoc-admonition-note-label-face
                   asciidoc-admonition-note-face
                   asciidoc-admonition-tip-label-face
                   asciidoc-admonition-important-label-face
                   asciidoc-admonition-caution-label-face
                   asciidoc-admonition-warning-label-face
                   asciidoc-admonition-warning-face)
    (cider cider-repl-prompt-face cider-repl-stdout-face
           cider-repl-stderr-face cider-error-highlight-face
           cider-warning-highlight-face cider-stacktrace-error-class-face
           cider-stacktrace-fn-face cider-fringe-bad-face
           cider-reader-conditional-face cider-debug-prompt-face
           nrepl-message-1-face nrepl-message-8-face)
    (inf-ruby inf-ruby-result-overlay-face)
    (vundo vundo-node vundo-stem vundo-branch-stem vundo-highlight
           vundo-saved vundo-last-saved vundo-diff-highlight)
    (easy-kill easy-kill-selection easy-kill-origin)
    (copilot copilot-overlay-face)
    (mistty mistty-fringe-face)
    (keycast keycast-key keycast-command)
    (dictionary dictionary-word-entry-face dictionary-word-definition-face
                dictionary-reference-face dictionary-button-face)
    (clojure-mode clojure-keyword-face clojure-character-face
                  clojure-discard-face)
    (haskell-mode haskell-keyword-face haskell-type-face
                  haskell-constructor-face haskell-definition-face
                  haskell-operator-face haskell-pragma-face
                  haskell-hole-face haskell-error-face haskell-warning-face
                  haskell-interactive-face-prompt
                  haskell-interactive-face-compile-error
                  haskell-interactive-face-result)
    (erlang erlang-font-lock-exported-function-name-face
            erlang-edoc-heading erlang-edoc-tag erlang-edoc-macro
            erlang-edoc-verbatim erlang-edoc-todo)
    (git-timemachine git-timemachine-commit
                     git-timemachine-minibuffer-author-face
                     git-timemachine-minibuffer-detail-face)
    (gptel gptel-context-highlight-face gptel-context-deletion-face
           gptel-rewrite-highlight-face gptel-response-highlight
           gptel-response-fringe-highlight))
  "Alist of (PACKAGE . FACES) the theme is expected to cover.")

(describe "package face coverage"
  (before-all
    (zenburn-test--reload))
  (after-all
    (disable-theme 'zenburn))

  (dolist (entry zenburn-test--package-faces)
    (let ((package (car entry))
          (faces (cdr entry)))
      (it (format "themes %s" package)
        (dolist (face faces)
          (expect (assq 'zenburn (get face 'theme-face))
                  :to-be-truthy))))))
;;; Text has to be readable on its own background

(defconst zenburn-test--legibility-floor 3.0
  "Contrast a face's own text must reach against its own background.")

(defconst zenburn-test--legibility-exceptions
  '(;; the cursor's background is the cursor, not a backdrop for text
    cursor
    ;; fringe and margin indicators, drawn as a glyph or a bar rather than
    ;; text on a background
    diff-hl-change diff-hl-delete diff-hl-insert
    bm-fringe-persistent-face bm-persistent-face ctbl:face-continue-bar
    ;; deliberately receding chrome
    line-number mode-line-inactive hydra-face-amaranth
    ;; diff and merge tints, where the background carries the meaning
    diff-added diff-removed diff-refine-changed smerge-refined-changed
    ediff-fine-diff-A ediff-fine-diff-Ancestor ediff-fine-diff-C
    isearch-group-1 neo-vc-unlocked-changes-face)
  "Faces allowed below `zenburn-test--legibility-floor'.
Each is a deliberate choice rather than an oversight: a cursor, a fringe
glyph, chrome that is supposed to recede, or a tint whose background does
the talking.  Anything arriving here new should be argued for.")

(describe "text on its own background"
  (before-each (zenburn-test--reload))

  (it "stays readable"
    (let ((illegible '()))
      (mapatoms
       (lambda (sym)
         (let ((fg (zenburn-test--face-attr sym :foreground))
               (bg (zenburn-test--face-attr sym :background)))
           (when (and (zenburn-test--hex-p fg) (zenburn-test--hex-p bg)
                      ;; ansi and term color faces set both alike on purpose,
                      ;; and so do the whitespace block markers, which mark a
                      ;; region with a color rather than a glyph
                      (not (string-equal (upcase fg) (upcase bg)))
                      (not (string-match-p "\\`\\(ansi\\|term\\)-color-" (symbol-name sym)))
                      ;; the two foregrounds Zenburn hands to de-emphasized text
                      (not (member (upcase fg)
                                   (list (upcase (zenburn-test--color "zenburn-fg-1"))
                                         (upcase (zenburn-test--color "zenburn-fg-05")))))
                      (not (memq sym zenburn-test--legibility-exceptions))
                      (< (zenburn-test--contrast fg bg) zenburn-test--legibility-floor))
             (push (list sym (zenburn-test--contrast fg bg)) illegible)))))
      (expect illegible :to-equal '()))))

;;; The light variant

(defun zenburn-test--light-color (name)
  "Return the value of the color NAME in the light palette.
Semantic names are followed to the palette entry they point to."
  (let ((value (or (cdr (assoc name zenburn-light-colors-alist))
                   (cdr (assoc name zenburn-light-semantic-colors-alist)))))
    (if (symbolp value)
        (cdr (assoc (symbol-name value) zenburn-light-colors-alist))
      value)))

(defun zenburn-test--reload-variant (theme)
  "Disable and (re-)load THEME, like `zenburn-test--reload'."
  (when (custom-theme-enabled-p theme)
    (disable-theme theme))
  (put theme 'theme-settings nil)
  (put theme 'theme-face nil)
  (setq custom-known-themes (delq theme custom-known-themes))
  (load-theme theme t))

(defun zenburn-test--reload-light ()
  "Disable and (re-)load the light theme."
  (zenburn-test--reload-variant 'zenburn-light))

(defun zenburn-test--load-with-confirmation (theme)
  "Load THEME the way `load-theme' does when it asks first.
That path evaluates the file in a temporary buffer, where
`load-file-name' is nil.  The shared faces are dropped beforehand, as
in a session that never loaded the dark theme."
  (disable-theme theme)
  (fmakunbound 'zenburn--apply-theme)
  (let ((custom-safe-themes
         (list (with-temp-buffer
                 (insert-file-contents
                  (expand-file-name (format "%s-theme.el" theme)
                                    (file-name-directory
                                     zenburn-test--source-file))
                  nil nil nil t)
                 (secure-hash 'sha256 (current-buffer))))))
    (load-theme theme)))

(defun zenburn-test--illegible-faces (theme dimmed)
  "Return the faces of THEME whose text is hard to read on its background.
DIMMED lists the foregrounds THEME hands to de-emphasized text, which
are left out along with `zenburn-test--legibility-exceptions'."
  (let ((illegible '()))
    (mapatoms
     (lambda (sym)
       (let ((fg (zenburn-test--face-attr sym :foreground theme))
             (bg (zenburn-test--face-attr sym :background theme)))
         (when (and (zenburn-test--hex-p fg) (zenburn-test--hex-p bg)
                    (not (string-equal (upcase fg) (upcase bg)))
                    (not (string-match-p "\\`\\(ansi\\|term\\)-color-"
                                         (symbol-name sym)))
                    (not (member (upcase fg) dimmed))
                    (not (memq sym zenburn-test--legibility-exceptions))
                    (< (zenburn-test--contrast fg bg)
                       zenburn-test--legibility-floor))
           (push (list sym (zenburn-test--contrast fg bg)) illegible)))))
    illegible))

(describe "zenburn-light"
  (before-each
    (disable-theme 'zenburn)
    (zenburn-test--reload-light))
  (after-each
    (mapc #'disable-theme '(zenburn-light zenburn)))

  (it "brings in the shared faces without enabling the dark theme"
    ;; as in a session that never loaded the dark theme
    (disable-theme 'zenburn-light)
    (fmakunbound 'zenburn--apply-theme)
    (zenburn-test--reload-light)
    (expect (fboundp 'zenburn--apply-theme) :to-be-truthy)
    (expect (custom-theme-enabled-p 'zenburn-light) :to-be-truthy)
    (expect (custom-theme-enabled-p 'zenburn) :not :to-be-truthy))

  (it "loads when `load-theme' asks for confirmation first"
    (expect (zenburn-test--load-with-confirmation 'zenburn-light)
            :to-be-truthy)
    (expect (zenburn-test--face-attr 'default :background 'zenburn-light)
            :to-equal (zenburn-test--light-color "zenburn-bg")))

  (it "defines the color names of the dark theme, in the same order"
    (expect (mapcar #'car zenburn-light-colors-alist)
            :to-equal (mapcar #'car zenburn-default-colors-alist))
    (expect (mapcar #'car zenburn-light-semantic-colors-alist)
            :to-equal (mapcar #'car zenburn-default-semantic-colors-alist)))

  (it "has hex-formatted values in its palette"
    (dolist (entry zenburn-light-colors-alist)
      (expect (zenburn-test--hex-p (cdr entry)) :to-be-truthy)))

  (it "puts dark text on a light background"
    (let ((fg (zenburn-test--face-attr 'default :foreground 'zenburn-light))
          (bg (zenburn-test--face-attr 'default :background 'zenburn-light)))
      (expect fg :to-equal (zenburn-test--light-color "zenburn-fg"))
      (expect bg :to-equal (zenburn-test--light-color "zenburn-bg"))
      (expect (zenburn-test--luminance bg)
              :to-be-greater-than (zenburn-test--luminance fg))
      (expect (zenburn-test--contrast fg bg) :to-be-greater-than 7.0)))

  (it "keeps the colors that carry code readable"
    (let ((bg (zenburn-test--light-color "zenburn-bg")))
      (dolist (name '("zenburn-keyword" "zenburn-function-name"
                      "zenburn-variable-name" "zenburn-type"
                      "zenburn-constant" "zenburn-string" "zenburn-doc"
                      "zenburn-preprocessor" "zenburn-error"
                      "zenburn-warning"))
        (expect (zenburn-test--contrast (zenburn-test--light-color name) bg)
                :to-be-greater-than 4.5))
      ;; comments sit back, as they do in the dark theme, but not further
      (expect (zenburn-test--contrast
               (zenburn-test--light-color "zenburn-comment") bg)
              :to-be-greater-than
              (zenburn-test--contrast (zenburn-test--color "zenburn-green")
                                      (zenburn-test--color "zenburn-bg")))))

  (it "keeps the steps around the background on the same side as in the dark theme"
    ;; -N is further from the text than the background, +N is closer to it
    (let ((luminance (lambda (name)
                       (zenburn-test--luminance
                        (zenburn-test--light-color name)))))
      (expect (funcall luminance "zenburn-bg-1")
              :to-be-greater-than (funcall luminance "zenburn-bg"))
      (expect (funcall luminance "zenburn-bg")
              :to-be-greater-than (funcall luminance "zenburn-bg+1"))
      (expect (funcall luminance "zenburn-bg+1")
              :to-be-greater-than (funcall luminance "zenburn-bg+3"))))

  (it "sets the variables from its own palette"
    (expect (aref (car (cdr (assq 'zenburn-light
                                  (get 'ansi-color-names-vector 'theme-value))))
                  0)
            :to-equal (zenburn-test--light-color "zenburn-bg")))

  (it "takes its own color overrides"
    (let ((zenburn-light-override-colors-alist '(("zenburn-bg" . "#FFFFFF")))
          (zenburn-override-colors-alist '(("zenburn-bg" . "#000000"))))
      (zenburn-test--reload-light))
    (expect (zenburn-test--face-attr 'default :background 'zenburn-light)
            :to-equal "#FFFFFF"))

  (it "takes its own semantic overrides"
    (let ((zenburn-light-override-semantic-colors-alist
           '(("zenburn-comment" . zenburn-magenta))))
      (zenburn-test--reload-light))
    (expect (zenburn-test--face-attr 'font-lock-comment-face :foreground
                                     'zenburn-light)
            :to-equal (zenburn-test--light-color "zenburn-magenta")))

  (it "themes the same faces as the dark theme"
    (zenburn-test--reload)
    (let (only-dark)
      (mapatoms
       (lambda (face)
         (let ((themes (get face 'theme-face)))
           (when (and (assq 'zenburn themes)
                      (not (assq 'zenburn-light themes)))
             (push face only-dark)))))
      (expect only-dark :to-equal nil)))

  (it "keeps text readable on its own background"
    (expect (zenburn-test--illegible-faces
             'zenburn-light
             (list (zenburn-test--light-color "zenburn-fg-1")
                   (zenburn-test--light-color "zenburn-fg-05")))
            :to-equal '())))

;;; The high contrast variant

(describe "zenburn-high-contrast"
  (before-each
    (disable-theme 'zenburn)
    (zenburn-test--reload-variant 'zenburn-high-contrast))
  (after-each
    (mapc #'disable-theme '(zenburn-high-contrast zenburn)))

  (it "brings in the shared faces without enabling the dark theme"
    (disable-theme 'zenburn-high-contrast)
    (fmakunbound 'zenburn--apply-theme)
    (zenburn-test--reload-variant 'zenburn-high-contrast)
    (expect (custom-theme-enabled-p 'zenburn-high-contrast) :to-be-truthy)
    (expect (custom-theme-enabled-p 'zenburn) :not :to-be-truthy))

  (it "loads when `load-theme' asks for confirmation first"
    (expect (zenburn-test--load-with-confirmation 'zenburn-high-contrast)
            :to-be-truthy)
    (expect (zenburn-test--face-attr 'default :background
                                     'zenburn-high-contrast)
            :to-equal (cdr (assoc "zenburn-bg"
                                  zenburn-high-contrast-colors-alist))))

  (it "only redefines colors that Zenburn has"
    (dolist (entry zenburn-high-contrast-colors-alist)
      (expect (assoc (car entry) zenburn-default-colors-alist) :to-be-truthy)
      (expect (zenburn-test--hex-p (cdr entry)) :to-be-truthy)))

  (it "puts the text of Zenburn on a darker background"
    (let ((fg (zenburn-test--face-attr 'default :foreground
                                       'zenburn-high-contrast))
          (bg (zenburn-test--face-attr 'default :background
                                       'zenburn-high-contrast)))
      (expect fg :to-equal (zenburn-test--color "zenburn-fg"))
      (expect (zenburn-test--contrast fg bg)
              :to-be-greater-than
              (zenburn-test--contrast fg (zenburn-test--color "zenburn-bg")))))

  (it "keeps the steps around the background in order"
    (let ((luminances
           (mapcar (lambda (name)
                     (zenburn-test--luminance
                      (cdr (assoc name zenburn-high-contrast-colors-alist))))
                   '("zenburn-bg-2" "zenburn-bg-1" "zenburn-bg-08"
                     "zenburn-bg-05" "zenburn-bg" "zenburn-bg+05"
                     "zenburn-bg+1" "zenburn-bg+2" "zenburn-bg+3"))))
      (expect (apply #'< luminances) :to-be-truthy)))

  (it "takes its own color overrides"
    (let ((zenburn-high-contrast-override-colors-alist
           '(("zenburn-bg" . "#111111")))
          (zenburn-high-contrast-override-semantic-colors-alist
           '(("zenburn-comment" . zenburn-magenta))))
      (zenburn-test--reload-variant 'zenburn-high-contrast))
    (expect (zenburn-test--face-attr 'default :background
                                     'zenburn-high-contrast)
            :to-equal "#111111")
    (expect (zenburn-test--face-attr 'font-lock-comment-face :foreground
                                     'zenburn-high-contrast)
            :to-equal (zenburn-test--color "zenburn-magenta")))

  (it "keeps text readable on its own background"
    (expect (zenburn-test--illegible-faces
             'zenburn-high-contrast
             (list (zenburn-test--color "zenburn-fg-1")
                   (zenburn-test--color "zenburn-fg-05")))
            :to-equal '())))

;;; Switching between the variants

(require 'zenburn-select
         (expand-file-name "zenburn-select.el"
                           (file-name-directory zenburn-test--source-file)))

(describe "zenburn-select"
  (after-each
    (mapc #'disable-theme zenburn-select-variants))

  (it "knows a theme file for every variant"
    (dolist (variant zenburn-select-variants)
      (expect (file-exists-p
               (expand-file-name (format "%s-theme.el" variant)
                                 (file-name-directory
                                  zenburn-test--source-file)))
              :to-be-truthy)))

  (it "replaces the enabled variant with the chosen one"
    (load-theme 'zenburn t)
    (zenburn-select 'zenburn-light)
    (expect (custom-theme-enabled-p 'zenburn-light) :to-be-truthy)
    (expect (custom-theme-enabled-p 'zenburn) :not :to-be-truthy))

  (it "leaves a single variant enabled, however many were"
    (load-theme 'zenburn t)
    (load-theme 'zenburn-light t)
    (zenburn-select 'zenburn-high-contrast)
    (expect (seq-filter #'custom-theme-enabled-p zenburn-select-variants)
            :to-equal '(zenburn-high-contrast)))

  (it "keeps the current variant when the new one fails to load"
    (load-theme 'zenburn t)
    (spy-on 'load-theme :and-throw-error 'file-missing)
    (expect (zenburn-select 'zenburn-light) :to-throw 'file-missing)
    (expect (custom-theme-enabled-p 'zenburn) :to-be-truthy))

  (it "prompts for the variant when called interactively"
    (spy-on 'completing-read :and-return-value "zenburn-high-contrast")
    (call-interactively #'zenburn-select)
    (expect (custom-theme-enabled-p 'zenburn-high-contrast) :to-be-truthy))

  (it "refuses themes from outside the family"
    (expect (zenburn-select 'tango) :to-throw 'user-error)))

(describe "theme family"
  (it "declares every variant a member of the zenburn family"
    (dolist (variant zenburn-select-variants)
      (load-theme variant t t)
      (let ((properties (get variant 'theme-properties)))
        (expect (plist-get properties :family) :to-be 'zenburn)
        (expect (plist-get properties :kind) :to-be 'color-scheme)
        (expect (plist-get properties :background-mode)
                :to-be (if (eq variant 'zenburn-light) 'light 'dark)))))

  (it "autoloads the properties, so Emacs knows them before any theme is loaded"
    (dolist (variant zenburn-select-variants)
      (with-temp-buffer
        (insert-file-contents
         (expand-file-name (format "%s-theme.el" variant)
                           (file-name-directory zenburn-test--source-file)))
        (expect (re-search-forward
                 (format "^;;;###autoload\n(put '%s 'theme-properties" variant)
                 nil t)
                :to-be-truthy))))

  (it "lets `theme-choose-variant' find the other variants"
    (unless (fboundp 'theme-list-variants)
      (buttercup-skip "Needs Emacs 29"))
    (mapc (lambda (variant) (load-theme variant t t)) zenburn-select-variants)
    (expect (sort (theme-list-variants 'zenburn) #'string<)
            :to-equal '(zenburn-high-contrast zenburn-light))))

;;; The shape of the source itself

(defun zenburn-test--face-body ()
  "Return the part of the source holding the face definitions."
  (with-temp-buffer
    (insert-file-contents zenburn-test--source-file)
    (goto-char (point-min))
    (search-forward "custom-theme-set-faces")
    (buffer-substring-no-properties (point) (point-max))))

(defun zenburn-test--matches (regexp string &optional group)
  "Return every GROUP match of REGEXP in STRING."
  (let ((start 0) (found '()))
    (while (string-match regexp string start)
      (push (match-string (or group 1) string) found)
      (setq start (match-end 0)))
    (nreverse found)))

(describe "the source"
  (it "defines each face exactly once"
    (let* ((faces (zenburn-test--matches
                   "`(\\([^ ()]+\\) ((t (" (zenburn-test--face-body)))
           (seen (make-hash-table :test 'equal)) (dupes '()))
      (dolist (face faces)
        (when (gethash face seen) (push face dupes))
        (puthash face t seen))
      (expect (delete-dups dupes) :to-equal '())))

  (it "only refers to colors the palette defines"
    (let* ((defined (append (mapcar #'car zenburn-default-colors-alist)
                            (mapcar #'car zenburn-default-semantic-colors-alist)))
           (used (delete-dups (zenburn-test--matches
                               ",\\(zenburn-[a-z0-9+-]+\\)" (zenburn-test--face-body)))))
      (expect (seq-remove (lambda (name)
                            (or (member name defined)
                                ;; the theme also binds a few non-palette locals
                                (string-prefix-p "zenburn-test" name)))
                          used)
              :to-equal '()))))

;;; Package headers

(describe "package headers"
  (it "opens with a summary and a lexical-binding cookie"
    (let ((first-line (with-temp-buffer
                        (insert-file-contents zenburn-test--source-file)
                        (buffer-substring-no-properties
                         (point-min) (line-end-position)))))
      (expect first-line :to-match
              (rx-to-string '(seq ";;; " (1+ nonl) " --- " (1+ nonl)
                                  "-*- lexical-binding: t" (opt ";") " -*-")))))

  (it "keeps the summary to MELPA's conventions"
    (let ((summary (with-temp-buffer
                     (insert-file-contents zenburn-test--source-file)
                     (buffer-substring-no-properties (point-min) (line-end-position)))))
      (expect summary :not :to-match "for Emacs")
      (expect summary :not :to-match (rx "." (0+ blank) "-*-"))))

  (it "declares the headers a package needs"
    (let ((text (with-temp-buffer
                  (insert-file-contents zenburn-test--source-file)
                  (buffer-string))))
      ;; no Package-Requires here: the theme has never declared one, so
      ;; there is no stated minimum Emacs version to check against
      (dolist (header '("Author" "URL" "Version"))
        (expect (string-match-p (concat "^;; " header ": ") text) :not :to-be nil)))))

;;; Emphasis restraint

(describe "emphasis"
  (before-each (zenburn-test--reload))

  (it "never stacks three emphasis attributes on one face"
    (let ((overwrought '()))
      (mapatoms
       (lambda (sym)
         (when (assoc 'zenburn (get sym 'theme-face))
           (when (> (seq-count (lambda (attr) (zenburn-test--face-attr sym attr))
                               '(:weight :slant :underline :box :overline :strike-through))
                    2)
             (unless (memq sym '(cscope-separator-face))
               (push sym overwrought))))))
      (expect overwrought :to-equal '()))))

;;; Built-in face audit
;;
;; The coverage list above only knows the faces someone thought to put in
;; it.  This reads the `defface' forms of the Emacs running the suite and
;; flags every face that hardcodes a color the theme doesn't override, so a
;; new Emacs release can't quietly bring in faces that ignore the palette.

(defconst zenburn-test--unthemed-built-in-faces
  '(;; Colors that stand for themselves: mIRC color codes, the page of a
    ;; document, an X-Face bitmap.
    "\\`[bf]g:erc-color-face" "\\`doc-view-svg-face\\'" "\\`gnus-x-face\\'"
    ;; Games.
    "\\`gomoku-" "\\`mpuz-"
    ;; Libraries with few users left, which aren't worth a palette mapping.
    "\\`antlr-" "\\`cvs-" "\\`ebrowse-" "\\`eieio-custom-"
    "\\`\\(?:emacs\\|etc\\)-authors-" "\\`erts-mode-" "\\`idlwave-"
    "\\`newsticker-" "\\`prolog-" "\\`semantic-" "\\`senator-"
    "\\`show-tabs-" "\\`srecode-" "\\`strokes-" "\\`vcursor\\'" "\\`vera-"
    "\\`verilog-" "\\`vhdl-" "\\`viper-")
  "Regexps matching the built-in faces the theme deliberately leaves alone.")

(describe "built-in face audit"
  (before-all
    (zenburn-test--reload))
  (after-all
    (disable-theme 'zenburn))

  (it "themes every face of Emacs that hardcodes a color"
    (let ((directory (zenburn-face-audit-lisp-directory)))
      (unless directory
        (buttercup-skip "The Lisp sources of Emacs are not installed"))
      (let ((faces (zenburn-face-audit-scan directory)))
        ;; A scan that finds next to nothing would pass for the wrong reason.
        (expect (length faces) :to-be-greater-than 500)
        (expect (seq-remove
                 (lambda (face)
                   (seq-some (lambda (regexp)
                               (string-match-p regexp (symbol-name face)))
                             zenburn-test--unthemed-built-in-faces))
                 (zenburn-face-audit-unthemed 'zenburn faces))
                :to-equal nil)))))

;;; zenburn-test.el ends here
