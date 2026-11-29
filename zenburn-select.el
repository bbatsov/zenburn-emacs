;;; zenburn-select.el --- Switch between the Zenburn themes  -*- lexical-binding: t -*-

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

;; `zenburn-select' switches between the variants of Zenburn.  It lives in
;; a file of its own, so that calling it doesn't have to load a theme file
;; to get at the command.  On Emacs 26 and older that would apply the
;; theme's faces on the spot.

;;; Code:

(defconst zenburn-select-variants
  '(zenburn zenburn-high-contrast zenburn-light)
  "The themes of the Zenburn family.")

;;;###autoload
(defun zenburn-select (variant)
  "Load the Zenburn theme VARIANT and disable the other variants.
Interactively, prompt for one of `zenburn-select-variants'."
  (interactive
   (let ((names (mapcar #'symbol-name zenburn-select-variants)))
     (list (intern (completing-read "Zenburn theme: " names nil t nil nil
                                    (car names))))))
  (unless (memq variant zenburn-select-variants)
    (user-error "`%s' is not a Zenburn theme" variant))
  ;; Load first: if the variant can't be loaded the current one stays.
  (load-theme variant t)
  (mapc #'disable-theme (remq variant zenburn-select-variants)))

(provide 'zenburn-select)

;; Local Variables:
;; indent-tabs-mode: nil
;; End:
;;; zenburn-select.el ends here
