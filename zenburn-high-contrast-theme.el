;;; zenburn-high-contrast-theme.el --- Zenburn on a darker background  -*- lexical-binding: t -*-

;; Copyright (C) 2026 Bozhidar Batsov

;; Author: Bozhidar Batsov <bozhidar@batsov.com>
;; URL: https://github.com/bbatsov/zenburn-emacs

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <http://www.gnu.org/licenses/>.

;;; Commentary:

;; The colors of Zenburn on a much darker background, for those who like
;; the palette but want more contrast out of it.  The Vim original has a
;; switch for this and the background here is the one it uses.  The rest
;; is made up, as the canonical theme for Emacs only ever had one variant:
;; the greys around the background move down with it and keep their
;; distance from it, and the accents stay exactly as they are.
;;
;; To tweak the colors set `zenburn-high-contrast-override-colors-alist'
;; and `zenburn-high-contrast-override-semantic-colors-alist' before
;; loading the theme.

;;; Code:

;; The faces live in zenburn-theme.el, next to this file.  See
;; zenburn-light-theme.el for why it's loaded this way.
(unless (fboundp 'zenburn--apply-theme)
  (load (expand-file-name
         "zenburn-theme.el"
         (file-name-directory
          (or (locate-file "zenburn-high-contrast-theme.el"
                           (custom-theme--load-path))
              load-file-name buffer-file-name)))
        nil t))

(deftheme zenburn-high-contrast
  "The Zenburn color theme on a darker background.")

;;;###autoload
(put 'zenburn-high-contrast 'theme-properties
     '(:background-mode dark :family zenburn :kind color-scheme))

;;;###autoload
(defcustom zenburn-high-contrast-override-colors-alist '()
  "Place to override the colors of the high contrast theme.
This is the counterpart of `zenburn-override-colors-alist'."
  :group 'zenburn-theme
  :type '(alist
          :key-type (string :tag "Name")
          :value-type (string :tag " Hex")))

;;;###autoload
(defcustom zenburn-high-contrast-override-semantic-colors-alist '()
  "Place to override the semantic colors of the high contrast theme.
This is the counterpart of `zenburn-override-semantic-colors-alist'."
  :group 'zenburn-theme
  :type '(alist
          :key-type (string :tag "Name")
          :value-type (choice (string :tag "Hex")
                              (symbol :tag "Palette entry"))))

(defvar zenburn-high-contrast-colors-alist
  '(("zenburn-bg-2"     . "#000000")
    ("zenburn-bg-1"     . "#0A0A0A")
    ("zenburn-bg-08"    . "#0F0F0F")
    ("zenburn-bg-05"    . "#161616")
    ("zenburn-bg"       . "#1F1F1F")
    ("zenburn-bg+05"    . "#2A2A2A")
    ("zenburn-bg+1"     . "#323232")
    ("zenburn-bg+2"     . "#424242")
    ("zenburn-bg+3"     . "#5A5A5A"))
  "The colors of the high contrast theme that differ from Zenburn's.
Each element has the form (NAME . HEX).  Every other color comes from
`zenburn-default-colors-alist'.")

(zenburn--apply-theme
 'zenburn-high-contrast
 (append zenburn-high-contrast-override-colors-alist
         zenburn-high-contrast-colors-alist
         zenburn-default-colors-alist)
 (append zenburn-high-contrast-override-semantic-colors-alist
         zenburn-default-semantic-colors-alist))

(provide-theme 'zenburn-high-contrast)

;; Local Variables:
;; no-byte-compile: t
;; indent-tabs-mode: nil
;; End:
;;; zenburn-high-contrast-theme.el ends here
