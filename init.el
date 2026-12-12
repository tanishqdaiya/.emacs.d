;;; init.el --- Emacs configuration  -*- lexical-binding: t; -*-

;; Requires Emacs 29+ (eglot, tree-sitter, use-package).
;; Emacs 30+ adds completion-preview-mode, which-key, html-ts-mode.


;;;; Bootstrap

;; Keep `customize' output out of this file.
(setq custom-file (locate-user-emacs-file "custom.el"))
(load custom-file 'noerror)

;; GNU ELPA (default archive) provides AUCTeX and Corfu.
(require 'package)
(package-initialize)

;; Refresh the archive index and retry once when a package install fails.
(define-advice package-install (:around (fn &rest args) my/refresh-and-retry)
  (condition-case nil
      (apply fn args)
    (error
     (package-refresh-contents)
     (apply fn args))))


;;;; Platform

;; New files use UTF-8 with LF line endings; existing files keep their detected encoding.
(prefer-coding-system 'utf-8)
(setq-default buffer-file-coding-system 'utf-8-unix)

;; Windows: add MSYS2 toolchain directories to `exec-path' and PATH; faster subprocess I/O.
(when (eq system-type 'windows-nt)
  (let ((msys (seq-find #'file-directory-p '("C:/msys64" "D:/msys64"))))
    (when msys
      (dolist (dir (list (expand-file-name "ucrt64/bin" msys)
                         (expand-file-name "mingw64/bin" msys)
                         (expand-file-name "usr/bin" msys)))
        (when (file-directory-p dir)
          (add-to-list 'exec-path dir t)
          (setenv "PATH" (concat (subst-char-in-string ?/ ?\\ dir) ";" (getenv "PATH")))))))
  (setq w32-pipe-read-delay 0
        w32-pipe-buffer-size (* 64 1024)))

;; WSL: terminal frames send kills to the Windows clipboard via clip.exe.
;; `my/wsl-paste' inserts the Windows clipboard at point.
(defun my/wsl-p ()
  "Non-nil when Emacs runs inside WSL."
  (and (eq system-type 'gnu/linux)
       (or (getenv "WSL_DISTRO_NAME")
           (with-temp-buffer
             (ignore-errors (insert-file-contents "/proc/version"))
             (re-search-forward "microsoft" nil t)))))

(defvar my/wsl-clip-exe
  (or (executable-find "clip.exe")
      (let ((f "/mnt/c/Windows/System32/clip.exe"))
        (and (file-executable-p f) f))))

(defun my/wsl-copy (text)
  "Send TEXT to the Windows clipboard.
UTF-16LE with a BOM is what clip.exe needs to keep non-ASCII text intact."
  (with-temp-buffer
    (insert text)
    (let ((coding-system-for-write 'utf-16le-with-signature))
      (call-process-region (point-min) (point-max) my/wsl-clip-exe nil 0))))

(defun my/wsl-paste ()
  "Insert the Windows clipboard at point."
  (interactive "*")
  (let ((ps (or (executable-find "powershell.exe")
                (user-error "powershell.exe not found"))))
    (push-mark)
    (insert
     (with-temp-buffer
       (let ((coding-system-for-read 'utf-8))
         (call-process ps nil t nil "-NoProfile" "-NonInteractive" "-Command"
                       "[Console]::OutputEncoding=[Text.UTF8Encoding]::new($false); Get-Clipboard -Raw"))
       (string-remove-suffix "\n" (replace-regexp-in-string "\r" "" (buffer-string)))))))

(when (and (my/wsl-p) my/wsl-clip-exe)
  (setq interprogram-cut-function
        (lambda (text)
          (if (display-graphic-p)
              (gui-select-text text)
            (my/wsl-copy text)))))


;;;; General

(save-place-mode 1)                 ; restore cursor position on reopen
(savehist-mode 1)                   ; persist minibuffer history
(recentf-mode 1)                    ; track recent files (M-x recentf-open)
(global-auto-revert-mode 1)         ; reload buffers changed on disk
(when (executable-find "rg")        ; project grep uses ripgrep when installed
  (setq xref-search-program 'ripgrep))

;; Scroll compilation output to the first error; save buffers without prompting.
(setq compilation-scroll-output 'first-error
      compilation-ask-about-save nil)

;; Write backup files to a single directory instead of next to the source.
(setq backup-directory-alist
      `(("." . ,(locate-user-emacs-file "backups"))))


;;;; Completion

;; Fuzzy matching: prefix first, then `flex' (in-order, non-adjacent letters).
;; Case-insensitive for commands, buffers and files.
(setq completion-styles '(basic flex)
      completion-category-overrides
      '((file         (styles basic partial-completion flex))
        (project-file (styles flex basic)))
      completion-ignore-case t
      read-buffer-completion-ignore-case t
      read-file-name-completion-ignore-case t)

;; Vertical candidate list in the minibuffer.
(fido-vertical-mode 1)

;; Popup completion UI over `completion-at-point'; RET stays a newline.
;; Toggle with `corfu-mode'; `my/corfu-toggle-auto' switches as-you-type popups per buffer.
(use-package corfu
  :ensure t
  :custom
  (corfu-auto t)              ; popup while typing
  (corfu-auto-delay 0.2)
  (corfu-auto-prefix 2)       ; characters typed before the popup appears
  (corfu-preselect 'prompt)   ; no candidate selected initially
  :hook ((prog-mode LaTeX-mode) . corfu-mode)
  :config
  (keymap-unset corfu-map "RET")
  (when (require 'corfu-popupinfo nil t) ; documentation popup beside the candidate
    (corfu-popupinfo-mode 1))
  (defun my/corfu-toggle-auto ()
    "Toggle as-you-type popups in this buffer."
    (interactive)
    (setq-local corfu-auto (not corfu-auto))
    (corfu-mode -1)
    (corfu-mode 1)
    (message "Corfu auto popup: %s" (if corfu-auto "on" "off"))))


;;;; Project

;; Directories containing these files are project roots even without a VCS.
(setq project-vc-extra-root-markers '(".project" "Cargo.toml" "package.json"))


;;;; Language server (Eglot)

;; Larger pipe read size for LSP traffic.
(setq read-process-output-max (* 1024 1024))

(use-package eglot
  :ensure nil
  ;; Start or attach a server when a buffer enters these modes.
  :hook ((c-mode c++-mode rust-ts-mode python-ts-mode
          js-ts-mode typescript-ts-mode tsx-ts-mode css-ts-mode)
         . eglot-ensure)
  :config
  (setq eglot-autoshutdown t        ; stop the server when its last buffer closes
        eglot-extend-to-xref t)     ; xref jumps outside the project reuse the same server

  ;; Ignore server-initiated formatting while typing; `eglot-format' still works on request.
  (add-to-list 'eglot-ignored-server-capabilities :documentOnTypeFormattingProvider)

  ;; clangd: no automatic #include insertion; no formatting without a .clang-format.
  (add-to-list 'eglot-server-programs
               '((c-ts-mode c++-ts-mode c-mode c++-mode)
                 . ("clangd" "--background-index" "--clang-tidy"
                    "--completion-style=detailed"
                    "--header-insertion=never"
                    "--fallback-style=none")))

  ;; rust-analyzer: run clippy for diagnostics.
  (setq-default eglot-workspace-configuration
                '(:rust-analyzer (:check (:command "clippy")))))


;;;; Tree-sitter

;; Grammars are built from source into `user-emacs-directory'/tree-sitter.
;; Requires git and a C/C++ compiler on `exec-path'.
(setq treesit-language-source-alist
      '((c          "https://github.com/tree-sitter/tree-sitter-c")
        (cpp        "https://github.com/tree-sitter/tree-sitter-cpp")
        (rust       "https://github.com/tree-sitter/tree-sitter-rust")
        (python     "https://github.com/tree-sitter/tree-sitter-python")
        (bash       "https://github.com/tree-sitter/tree-sitter-bash")
        (cmake      "https://github.com/uyha/tree-sitter-cmake")
        (toml       "https://github.com/tree-sitter/tree-sitter-toml")
        (json       "https://github.com/tree-sitter/tree-sitter-json")
        (css        "https://github.com/tree-sitter/tree-sitter-css")
        (javascript "https://github.com/tree-sitter/tree-sitter-javascript" "master" "src")
        (typescript "https://github.com/tree-sitter/tree-sitter-typescript" "master" "typescript/src")
        (tsx        "https://github.com/tree-sitter/tree-sitter-typescript" "master" "tsx/src")))

(defun my/treesit-install-all ()
  "Compile and install every grammar above that is not installed yet.
Emacs freezes while it builds; that is normal.  Restart Emacs afterwards."
  (interactive)
  (dolist (lang (mapcar #'car treesit-language-source-alist))
    (unless (treesit-language-available-p lang)
      (treesit-install-language-grammar lang))))

(when (and (fboundp 'treesit-available-p) (treesit-available-p))
  ;; Highlighting detail, 1 (minimal) to 4 (maximum).
  (setq treesit-font-lock-level 4)

  ;; Legacy mode -> tree-sitter mode, only when the grammar is installed.
  ;; C and C++ are excluded: `c-ts-mode' ignores cc-mode styles.
  (pcase-dolist (`(,lang ,old ,new)
                 '((python python-mode    python-ts-mode)
                   (bash   sh-mode        bash-ts-mode)
                   (javascript js-mode    js-ts-mode)
                   (css    css-mode       css-ts-mode)
                   (json   js-json-mode   json-ts-mode)
                   (toml   conf-toml-mode toml-ts-mode)))
    (when (treesit-language-available-p lang)
      (add-to-list 'major-mode-remap-alist (cons old new))))

  ;; File-name mappings for languages without a legacy mode.
  (pcase-dolist (`(,lang ,regexp ,mode)
                 '((rust       "\\.rs\\'"  rust-ts-mode)
                   (typescript "\\.ts\\'"  typescript-ts-mode)
                   (tsx        "\\.tsx\\'" tsx-ts-mode)
                   (cmake      "\\(?:CMakeLists\\.txt\\|\\.cmake\\)\\'" cmake-ts-mode)))
    (when (treesit-language-available-p lang)
      (add-to-list 'auto-mode-alist (cons regexp mode)))))


;;;; C / C++ style

;; Custom cc-mode style: K&R base, 4-space indent, no tabs, 80 columns.
(with-eval-after-load 'cc-mode
  (c-add-style "daiya"
               '("k&r"
                 (indent-tabs-mode . nil)
                 (c-basic-offset . 4)
                 (fill-column . 80)
                 (c-offsets-alist
                  (defun-open . (c-lineup-topmost-intro-cont))
                  (case-label . 0)
                  (arglist-intro . +)
                  (arglist-cont-nonempty . c-lineup-arglist)
                  (arglist-close . c-lineup-close-paren)
                  (statement-cont . +)
                  (knr-argdecl-intro . 0))))
  (setq c-default-style "daiya"))


;;;; TeX

;; AUCTeX with latexmk and SyncTeX; the PDF viewer depends on the platform.
(use-package tex
  :ensure auctex
  :defer t
  :custom
  (TeX-auto-save t)                          ; cache parsed document info
  (TeX-parse-self t)                         ; parse \usepackage, \newcommand, ...
  (TeX-save-query nil)                       ; save without prompting before compiling
  (TeX-PDF-mode t)
  (TeX-source-correlate-method 'synctex)     ; source <-> PDF navigation
  (TeX-source-correlate-start-server t)
  (TeX-view-program-selection
   (if (eq system-type 'windows-nt)
       '((output-pdf "SumatraPDF"))
     '((output-pdf "Evince"))))
  (reftex-plug-into-AUCTeX t)
  :config
  (setq-default TeX-master nil)              ; master file set per file via file-local variable
  (TeX-source-correlate-mode 1)
  (add-hook 'LaTeX-mode-hook
            (lambda () (setq TeX-command-default "LatexMk")))
  (add-hook 'LaTeX-mode-hook #'turn-on-reftex)       ; \ref / \cite helpers
  (add-hook 'LaTeX-mode-hook #'visual-line-mode)
  (when (or (executable-find "aspell") (executable-find "hunspell"))
    (add-hook 'LaTeX-mode-hook #'flyspell-mode)))


;;;; Optional (disabled)

;; Key bindings for eglot and flymake commands (C-c <letter> and C-c ! are user-reserved).
;; (with-eval-after-load 'eglot
;;   (define-key eglot-mode-map (kbd "C-c l r") #'eglot-rename)
;;   (define-key eglot-mode-map (kbd "C-c l f") #'eglot-format)
;;   (define-key eglot-mode-map (kbd "C-c l a") #'eglot-code-actions))
;; (with-eval-after-load 'flymake
;;   (define-key flymake-mode-map (kbd "C-c ! n") #'flymake-goto-next-error)
;;   (define-key flymake-mode-map (kbd "C-c ! p") #'flymake-goto-prev-error)
;;   (define-key flymake-mode-map (kbd "C-c ! l") #'flymake-show-buffer-diagnostics))

;; Available keys shown after a prefix key (Emacs 30+).
;; (which-key-mode 1)

;; Repeat maps for common commands (C-x o o ..., M-g n n ...).
;; (repeat-mode 1)

;; Automatic closing delimiters.
;; (electric-pair-mode 1)

;; Inline ghost-text completion (Emacs 30+); replaces the Corfu popup.
;; (add-hook 'prog-mode-hook #'completion-preview-mode)

;;; init.el ends here
