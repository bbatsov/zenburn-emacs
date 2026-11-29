;;; zenburn-light-theme.el --- A light take on Zenburn  -*- lexical-binding: t -*-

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

;; The canonical Zenburn has only one variant, the dark one, so this one
;; is made up and any lapse of taste in it is mine.  Every color keeps its
;; hue and, as far as that works, its contrast against the background: the
;; muted green of the comments is as far from the paper here as it is from
;; the dark grey there.  The brightest pastels are the exception.  Yellow
;; that dark turns into brown, so the accents are held a little lighter
;; and given more chroma instead.
;;
;; The color names are the ones of the dark theme and keep their role.
;; `zenburn-bg+1' is still one step from the background towards the text,
;; which here means a shade darker, and `zenburn-bg-1' is still a step
;; away from it, so the region and the mode line come out lighter than
;; the paper.  That way both themes share one set of face definitions.
;;
;; To tweak the colors set `zenburn-light-override-colors-alist' and
;; `zenburn-light-override-semantic-colors-alist' before loading the
;; theme.

;;; Code:

;; The faces live in zenburn-theme.el, next to this file.  `load-theme'
;; evaluates a theme in a temporary buffer when it asks for confirmation,
;; so `load-file-name' can't be relied on to find it.  A plain `require'
;; won't do either: an older zenburn-theme that's already loaded provides
;; the feature without the function this file needs.
(unless (fboundp 'zenburn--apply-theme)
  (load (expand-file-name
         "zenburn-theme.el"
         (file-name-directory
          (or (locate-file "zenburn-light-theme.el" (custom-theme--load-path))
              load-file-name buffer-file-name)))
        nil t))

(deftheme zenburn-light "A light take on the Zenburn color theme.")

;;;###autoload
(put 'zenburn-light 'theme-properties
     '(:background-mode light :family zenburn :kind color-scheme))

;;;###autoload
(defcustom zenburn-light-override-colors-alist '()
  "Place to override the colors of the light theme.
This is the counterpart of `zenburn-override-colors-alist'."
  :group 'zenburn-theme
  :type '(alist
          :key-type (string :tag "Name")
          :value-type (string :tag " Hex")))

;;;###autoload
(defcustom zenburn-light-override-semantic-colors-alist '()
  "Place to override the semantic colors of the light theme.
This is the counterpart of `zenburn-override-semantic-colors-alist'."
  :group 'zenburn-theme
  :type '(alist
          :key-type (string :tag "Name")
          :value-type (choice (string :tag "Hex")
                              (symbol :tag "Palette entry"))))

(defvar zenburn-light-colors-alist
  '(("zenburn-fg-1"     . "#ACA691")
    ("zenburn-fg-05"    . "#696354")
    ("zenburn-fg"       . "#36342D")
    ("zenburn-fg+1"     . "#2F2D26")
    ("zenburn-fg+2"     . "#2F2D26")
    ("zenburn-bg-2"     . "#FEFAEE")
    ("zenburn-bg-1"     . "#F3EEDD")
    ("zenburn-bg-08"    . "#F2ECDB")
    ("zenburn-bg-05"    . "#EFE9D6")
    ("zenburn-bg"       . "#E7E0CA")
    ("zenburn-bg+05"    . "#D6D0BA")
    ("zenburn-bg+1"     . "#CDC7B1")
    ("zenburn-bg+2"     . "#B6AF9B")
    ("zenburn-bg+3"     . "#948D7A")
    ("zenburn-red-6"    . "#FFCCC9")
    ("zenburn-red-5"    . "#F2B0AE")
    ("zenburn-red-4"    . "#DB9A99")
    ("zenburn-red-3"    . "#C88686")
    ("zenburn-red-2"    . "#B57071")
    ("zenburn-red-1"    . "#A25D5E")
    ("zenburn-red"      . "#924F51")
    ("zenburn-red+1"    . "#89494B")
    ("zenburn-red+2"    . "#854548")
    ("zenburn-orange"   . "#93421C")
    ("zenburn-yellow-2" . "#785004")
    ("zenburn-yellow-1" . "#744E06")
    ("zenburn-yellow"   . "#704B00")
    ("zenburn-green-5"  . "#B7DCB5")
    ("zenburn-green-4"  . "#A0C39F")
    ("zenburn-green-3"  . "#8BAF8B")
    ("zenburn-green-2"  . "#769A75")
    ("zenburn-green-1"  . "#5E865E")
    ("zenburn-green"    . "#487549")
    ("zenburn-green+1"  . "#39663B")
    ("zenburn-green+2"  . "#356337")
    ("zenburn-green+3"  . "#2F6032")
    ("zenburn-green+4"  . "#285E2C")
    ("zenburn-cyan"     . "#075F62")
    ("zenburn-blue+3"   . "#0B5978")
    ("zenburn-blue+2"   . "#055D62")
    ("zenburn-blue+1"   . "#245A97")
    ("zenburn-blue"     . "#006265")
    ("zenburn-blue-1"   . "#07666B")
    ("zenburn-blue-2"   . "#0E767C")
    ("zenburn-blue-3"   . "#578E91")
    ("zenburn-blue-4"   . "#81A9AC")
    ("zenburn-blue-5"   . "#94C1C0")
    ("zenburn-magenta"  . "#9B3982"))
  "List of the colors of the light Zenburn theme.
Each element has the form (NAME . HEX).  The names are those of
`zenburn-default-colors-alist'.

`+N' suffixes indicate a color is further from the background.
`-N' suffixes indicate a color is closer to it.")

(defvar zenburn-light-semantic-colors-alist
  '(("zenburn-error"                    . zenburn-red)
    ("zenburn-warning"                  . zenburn-orange)
    ("zenburn-success"                  . zenburn-green)
    ("zenburn-info"                     . zenburn-blue)
    ("zenburn-comment"                  . zenburn-green)
    ("zenburn-comment-delimiter"        . zenburn-green-2)
    ("zenburn-doc"                      . zenburn-green+2)
    ("zenburn-string"                   . zenburn-red)
    ("zenburn-keyword"                  . zenburn-yellow)
    ("zenburn-function-name"            . zenburn-cyan)
    ("zenburn-variable-name"            . zenburn-orange)
    ("zenburn-type"                     . zenburn-blue-1)
    ("zenburn-constant"                 . zenburn-green+4)
    ("zenburn-preprocessor"             . zenburn-blue+1)
    ("zenburn-diff-added-bg"            . "#BFDEBE")
    ("zenburn-diff-added-fg"            . zenburn-green+2)
    ("zenburn-diff-changed-bg"          . "#E3D79E")
    ("zenburn-diff-changed-fg"          . zenburn-yellow)
    ("zenburn-diff-removed-bg"          . "#F0C5C2")
    ("zenburn-diff-removed-fg"          . zenburn-red+1)
    ("zenburn-diff-refine-added-bg"     . "#97C898")
    ("zenburn-diff-refine-added-fg"     . zenburn-green+4)
    ("zenburn-diff-refine-changed-bg"   . "#D2C069")
    ("zenburn-diff-refine-changed-fg"   . zenburn-yellow)
    ("zenburn-diff-refine-removed-bg"   . "#EBA8A5")
    ("zenburn-diff-refine-removed-fg"   . zenburn-red+2))
  "Semantic color mappings layered on top of `zenburn-light-colors-alist'.
See `zenburn-default-semantic-colors-alist'.")

(zenburn--apply-theme
 'zenburn-light
 (append zenburn-light-override-colors-alist zenburn-light-colors-alist)
 (append zenburn-light-override-semantic-colors-alist
         zenburn-light-semantic-colors-alist))

(provide-theme 'zenburn-light)

;; Local Variables:
;; no-byte-compile: t
;; indent-tabs-mode: nil
;; End:
;;; zenburn-light-theme.el ends here
