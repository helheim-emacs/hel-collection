;;; hel-collection-eat.el --- Hel bindings for Eat -*- lexical-binding: t -*-
;;
;; This file is not part of GNU Emacs.
;;
;;; Commentary:
;;
;; Hel integration for Eat (Emulate A Terminal).
;; https://codeberg.org/akib/emacs-eat
;;
;; Synchronizes Eat's interaction modes with Hel states:
;; - `eat-semi-char-mode' <-> Hel insert state (live shell input)
;; - `eat-emacs-mode'     <-> Hel normal state (read-only scrollback/yank)
;; - `eat-char-mode'       -> Hel Emacs state (raw TUI input, including <escape>)
;; - `eat-line-mode'          left untouched so normal/insert editing works on the input line
;;
;;; Code:

(require 'hel)
(require 'hel-collection)

(defvar eat-terminal)
(defvar eat--semi-char-mode)
(defvar eat--char-mode)
(defvar eat--line-mode)

(declare-function eat-emacs-mode "eat")
(declare-function eat-semi-char-mode "eat")
(declare-function eat-char-mode "eat")
(declare-function eat-previous-shell-prompt "eat")
(declare-function eat-next-shell-prompt "eat")

;;; Keybindings

(hel-collection-setup eat
  (:initial-state 'eat-mode 'insert)
  (:after-load
    (:keymap eat-mode-map
      (:bind :state normal
        "[ [" 'eat-previous-shell-prompt
        "] ]" 'eat-next-shell-prompt
        ;; `hel-insert'/`hel-append' use `(interactive "*")', which errors on
        ;; `eat-emacs-mode''s read-only buffer; switch back to `eat-semi-char-mode'
        ;; before entering insert state.
        "<remap> <hel-insert>"      'hel-collection-eat-insert
        "<remap> <hel-append>"      'hel-collection-eat-insert
        "<remap> <hel-insert-line>" 'hel-collection-eat-insert
        "<remap> <hel-append-line>" 'hel-collection-eat-insert))

    (add-hook 'hel-normal-state-enter-hook #'hel-collection-eat--sync-emacs-mode-h)
    (add-hook 'hel-insert-state-enter-hook #'hel-collection-eat--sync-semi-char-mode-h)

    (hel-advice-add 'eat-emacs-mode     :after #'hel-collection-eat--sync-normal-a)
    (hel-advice-add 'eat-semi-char-mode :after #'hel-collection-eat--sync-insert-a)
    (hel-advice-add 'eat-char-mode      :after #'hel-collection-eat--sync-emacs-a)))

;;; Commands

(hel-define-command hel-collection-eat-insert ()
  "Return to `eat-semi-char-mode' and Hel insert state."
  :multiple-cursors nil
  (declare (modes eat-mode))
  (interactive)
  (when (and eat-terminal
             (not (bound-and-true-p eat--line-mode)))
    (eat-semi-char-mode))
  (hel-insert-state 1))

;;; Hooks and Advices

(defun hel-collection-eat--sync-emacs-mode-h ()
  "Switch to `eat-emacs-mode' when entering Hel normal state in `eat-mode'."
  (when (and (derived-mode-p 'eat-mode)
             (or (bound-and-true-p eat--semi-char-mode)
                 (bound-and-true-p eat--char-mode)))
    (eat-emacs-mode)))

(defun hel-collection-eat--sync-semi-char-mode-h ()
  "Switch to `eat-semi-char-mode' when entering Hel insert state in `eat-mode'."
  (when (and (derived-mode-p 'eat-mode)
             eat-terminal
             (not (bound-and-true-p eat--semi-char-mode))
             (not (bound-and-true-p eat--char-mode))
             (not (bound-and-true-p eat--line-mode)))
    (eat-semi-char-mode)))

(defun hel-collection-eat--sync-normal-a (&rest _)
  "Enter Hel normal state after switching to `eat-emacs-mode'."
  (when (and hel-local-mode
             (derived-mode-p 'eat-mode)
             (not (eq hel-state 'normal)))
    (hel-normal-state 1)))

(defun hel-collection-eat--sync-insert-a (&rest _)
  "Enter Hel insert state after switching to `eat-semi-char-mode'."
  (when (and hel-local-mode
             (derived-mode-p 'eat-mode)
             (not (eq hel-state 'insert)))
    (hel-insert-state 1)))

(defun hel-collection-eat--sync-emacs-a (&rest _)
  "Enter Hel Emacs state after switching to `eat-char-mode'."
  (when (and hel-local-mode
             (derived-mode-p 'eat-mode)
             (not (eq hel-state 'emacs)))
    (hel-emacs-state 1)))

;;; .
(provide 'hel-collection-eat)
;;; hel-collection-eat.el ends here
