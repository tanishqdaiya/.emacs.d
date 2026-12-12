;;; init.el -- opinionated emacs configuration
;;; Commentary: This emacs configuration aims to provide a work environment that
;; is minimal. You can always build off of this configuration since very little
;; is changed. However, it should be noted, it aims to serve me and thus, I make
;; changes as I see them fit.
;;
;;; Author (config file): Tanishq Daiya <tanishqdaiya@yahoo.com>

;; The editor should blink on modeline errors but not beep
(setq visible-bell nil)
(setq ring-bell-function (lambda ()
			   (invert-face 'mode-line)
			   (run-with-timer 0.5 nil 'invert-face 'mode-line)))

;; Set different custom.el path
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(load custom-file 'noerror)

;; Turn off all the graphical bars to give space for the text editing
;;(if (fboundp 'menu-bar-mode) (menu-bar-mode -1))
(if (fboundp 'tool-bar-mode) (tool-bar-mode -1))
(if (fboundp 'scroll-bar-mode) (scroll-bar-mode -1))

;; Set custom theme path
(setq custom-theme-directory (concat user-emacs-directory "themes"))
(dolist
    (path (directory-files custom-theme-directory t "\\w+"))
  (when (file-directory-p path)
    (add-to-list 'custom-theme-load-path path)))

;;(load-file (expand-file-name "themes/brutalist-build.el" user-emacs-directory))
;;(load-file (expand-file-name "themes/brutalist-theme.el" user-emacs-directory))

;; (set-face-attribute 'mode-line-inactive nil :box nil)

;(with-eval-after-load 'brutalist-theme
;  (set-face-attribute 'mode-line-inactive nil
;                      :box '(:line-width 1 :color "grey10")))

(setq w32-use-native-image-API t)
(setq inhibit-compacting-font-caches t)

(defun use-default-theme ()
 (interactive)
 (load-theme 'eclipse))
;(use-default-theme)
;;(set-face-attribute 'default nil :font "Consolas" :weight 'normal :height 160 :width 'normal)
;(setq-default line-spacing 0.25)




;;; Editor Configuration -- Defines (good) editor-behavior for emacs.



;; Allow pasting selection outside of Emacs
(setq x-select-enable-clipboard t)

;; Auto refresh buffers
(global-auto-revert-mode 1)

;; Also auto refresh dired, but be quiet about it
(setq global-auto-revert-non-file-buffers t)
(setq auto-revert-verbose nil)

;; Move files to trash when deleting
(setq delete-by-moving-to-trash t)

;; Answering y or n should work
(defalias 'yes-or-no-p 'y-or-n-p)

;; Default to UTF-8
(setq locale-coding-system 'utf-8)
(set-terminal-coding-system 'utf-8)
(set-keyboard-coding-system 'utf-8)
(set-selection-coding-system 'utf-8)
(prefer-coding-system 'utf-8)

;; When Delete Selection mode is enabled, typed text replaces the selection if
;; the selection is active. Otherwise, typed text is just inserted at point
;; regardless of any selection.
(delete-selection-mode 1)

;; Show line and column numbers
(setq column-number-mode t)
(global-display-line-numbers-mode 1)

;; fill-width for 80 character terminal screens
(setq fill-column 80)
(set-default 'fill-column 80)

;; Show fill-column-indicator
(global-display-fill-column-indicator-mode 1)



;; Package-Management -- I am not a fan of a lot of packages. I will add some
;; time-to-time as required. Maintainance increases exponentially with an
;; increase in the number of packages. I am not a fan of rapidly-changing flashy
;; projects that barely increase my productivity. You have to learn tools, yes;
;; But not all tools are worth learning



;; Add melpa to package repos
(require 'package)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)
(add-to-list 'package-archives '("melpa-stable" . "https://stable.melpa.org/packages/") t)

(unless (file-exists-p "~/.emacs.d/elpa/archives/melpa")
  (package-refresh-contents))

(unless (fboundp 'package-activate-all) (package-initialize))

;; Install the required packages



;;; Functions -- Defines custom helper functions to enhance daily use.
;;; Commentary: No keybindings are changed and you can setup them up yourself as
;; required.



;; Toggle Window Split (Credit: https://github.com/magnars)
(defun toggle-window-split ()
  (interactive)
  (if (= (count-windows) 2)
      (let* ((this-win-buffer (window-buffer))
	     (next-win-buffer (window-buffer (next-window)))
	     (this-win-edges (window-edges (selected-window)))
	     (next-win-edges (window-edges (next-window)))
	     (this-win-2nd (not (and (<= (car this-win-edges)
					 (car next-win-edges))
				     (<= (cadr this-win-edges)
					 (cadr next-win-edges)))))
	     (splitter
	      (if (= (car this-win-edges)
		     (car (window-edges (next-window))))
		  'split-window-horizontally
		'split-window-vertically)))
	(delete-other-windows)
	(let ((first-win (selected-window)))
	  (funcall splitter)
	  (if this-win-2nd (other-window 1))
	  (set-window-buffer (selected-window) this-win-buffer)
	  (set-window-buffer (next-window) next-win-buffer)
	  (select-window first-win)
	  (if this-win-2nd (other-window 1))))))

;; Rotate Windows (Credit: https://github.com/magnars)
(defun rotate-windows ()
  "Rotate your windows"
  (interactive)
  (cond ((not (> (count-windows) 1))
	 (message "You can't rotate a single window!"))
	(t
	 (setq i 1)
	 (setq numWindows (count-windows))
	 (while  (< i numWindows)
	   (let* (
		  (w1 (elt (window-list) i))
		  (w2 (elt (window-list) (+ (% i numWindows) 1)))

		  (b1 (window-buffer w1))
		  (b2 (window-buffer w2))

		  (s1 (window-start w1))
		  (s2 (window-start w2))
		  )
	     (set-window-buffer w1  b2)
	     (set-window-buffer w2 b1)
	     (set-window-start w1 s2)
	     (set-window-start w2 s1)
	     (setq i (1+ i)))))))

;; Kill other buffers
(defun kill-other-buffers ()
  "Kill all other buffers."
  (interactive)
  (mapc 'kill-buffer 
        (delq (current-buffer) 
              (seq-filter 'buffer-file-name (buffer-list)))))

;; Delete all backup files in current directory
;; @Note it also removes ##autosave## files
(defun remove-backup-files ()
  "Delete all backup files in the current directory."
  (interactive)
  (let ((backup-files (directory-files default-directory t ".*\\(~\\|##\\).*")))
    (dolist (file backup-files)
      (when (file-exists-p file)
        (delete-file file)))
    (message "Successfully removed %d backup files" (length backup-files))))


;; Package-specific configuration

(require 'project)

;; A directory is a project root if it contains .git OR any of these files.
;; For a bare non-git project, drop an empty .project file at the root.
(setq project-vc-extra-root-markers
      '("build.bat" "build.sh" "compile_commands.json" ".project"))

(defun my/project-root ()
  (when-let ((pr (project-current)))
    (project-root pr)))

(defun my/build-command ()
  (let ((root (or (my/project-root) default-directory)))
    (cond
     ((file-exists-p (expand-file-name "build.bat" root)) "build.bat")
     ((file-exists-p (expand-file-name "build.sh"  root)) "./build.sh")
     (t "make"))))

(defun my/run-command ()
  (let ((root (or (my/project-root) default-directory)))
    (cond
     ((file-exists-p (expand-file-name "run.bat" root)) "run.bat")
     ((file-exists-p (expand-file-name "run.sh"  root)) "./run.sh"))))

(defun my/compile ()
  (interactive)
  (let ((compile-command (my/build-command)))
    (call-interactively 'compile)))

(defun my/run ()
  (interactive)
  (let ((default-directory (or (my/project-root) default-directory)))
    (async-shell-command (my/run-command))))

(global-set-key [f4] #'my/compile)
(global-set-key [f5] #'my/run)
(global-set-key [f6] #'next-error)

;; Minimal eglot + builtin completion (no company)
(use-package eglot
  :ensure t
  :config
  (setq eglot-autoshutdown t
        eglot-events-buffer-size 0
        eglot-report-progress nil
        eglot-ignored-server-capabilities
        '(:hoverProvider
          :signatureHelpProvider
          :documentHighlightProvider
          :documentSymbolProvider
          :workspaceSymbolProvider
          :codeLensProvider
          :documentFormattingProvider
          :documentRangeFormattingProvider
          :documentOnTypeFormattingProvider
          :renameProvider
          :documentLinkProvider
          :colorProvider
          :foldingRangeProvider
          :executeCommandProvider
          :inlayHintProvider))

  ;; Diagnostics are pushed through flymake. Kill it entirely in managed buffers.
  (add-hook 'eglot-managed-mode-hook (lambda () (flymake-mode -1))))

;; Optional: auto-start eglot inside project-backed buffers only
(add-hook 'prog-mode-hook
          (lambda ()
            (when (and (buffer-file-name) (project-current))
              (eglot-ensure))))

;; Highly-specific preferences
(setq make-backup-files nil)
(setq auto-save-default nil)
(setq create-lockfiles nil)

(c-add-style "daiya"
	     '("k&r"
	       (indent-tabs-mode . nil)
	       (c-basic-offset . 4)
	       (fill-column . 80)
	       (c-offsets-alist
		(defun-open . (c-lineup-topmost-intro-cont))
;		(case-label . 0)
		(arglist-intro . +)
		(arglist-cont-nonempty . c-lineup-arglist)
		(arglist-close . c-lineup-close-paren)
		(statement-cont . +)
		(knr-argdecl-intro . 0))))
(setq c-default-style "daiya")

;; Experimental!!
(use-package tex
  :ensure auctex
  :defer t
  :hook ((LaTeX-mode . visual-line-mode)
         (LaTeX-mode . flyspell-mode)
         (LaTeX-mode . LaTeX-math-mode))
  :config
  (setq TeX-auto-save t
        TeX-parse-self t
        TeX-save-query nil
        TeX-PDF-mode t
        LaTeX-indent-level 4)

  (setq TeX-command-default "LaTeX")

  ;; If pdf-tools is installed and can be required, enable it safely.
  (when (require 'pdf-tools nil 'noerror)
    ;; only call install if function exists
    (when (fboundp 'pdf-tools-install)
      (pdf-tools-install))
    (setq TeX-view-program-selection '((output-pdf "PDF Tools"))
          TeX-view-program-list '(("PDF Tools" TeX-pdf-tools-sync-view)))
    ;; done for pdf-tools
    )

  ;; Otherwise fall back to platform default external viewer
  (unless (featurep 'pdf-tools)
    (cond
     ((eq system-type 'windows-nt)
      (setq TeX-view-program-selection '((output-pdf "start")))
      (setq TeX-view-program-list '(("start" "start %o"))))
     ((eq system-type 'darwin)
      (setq TeX-view-program-selection '((output-pdf "open")))
      (setq TeX-view-program-list '(("open" "open %o"))))
     (t
      (setq TeX-view-program-selection '((output-pdf "xdg-open")))
      (setq TeX-view-program-list '(("xdg-open" "xdg-open %o")))))))

(setq sentence-end-double-space t)
(setq mode-line-format
      '("%e"
        mode-line-buffer-identification
        "  %l:%c  "
        mode-line-modes))
(setq initial-major-mode 'emacs-lisp-mode)
(setq initial-scratch-message ";; Memory is writable.\n\n")

;;(setq font-lock-maximum-decoration '((t . 1)))

;; Toggles between foo.c and foo.h
(global-set-key (kbd "C-c o") #'ff-find-other-file)

(use-package imenu-list
  :ensure t
  :config
  (setq imenu-list-auto-resize t
        imenu-list-focus-after-activation t))

(when (getenv "WSL_DISTRO_NAME")
  (setq interprogram-cut-function
        (lambda (text &optional push)
          (with-temp-buffer
            (insert text)
            (call-process-region (point-min) (point-max) "clip.exe" nil 0))))
  (setq interprogram-paste-function
        (lambda ()
          (let ((clip (shell-command-to-string
                       "powershell.exe -command 'Get-Clipboard' 2>/dev/null")))
            (setq clip (replace-regexp-in-string "\r" "" clip))
            (when (string-match-p "\\S-" clip) clip)))))

;; My trial at editorconfig
(use-package editorconfig
  :ensure t
  :config
  (editorconfig-mode 1))

;;
(setq termguicolors t)

