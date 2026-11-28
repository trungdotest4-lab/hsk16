;;; cad-dich.lsp - Lenh DC (hoac CADDICH): lay chu tu TEXT/MTEXT, bo ma dinh dang,
;;; ghi ra C:\Temp\cad_dich_input.txt (UTF-8) va copy vao Clipboard,
;;; roi mo ung dung tro ly dich neu no chua chay.
;;; Lenh DQ (hoac CADQUET): quet chu Han trong vung chon hoac ca ban ve, gom nhom, dem so lan,
;;; ghi ra %TEMP%\cad_scan_new.txt de tro ly mo tab "Tu moi tu ban ve".
;;; File nay chi dung ky tu ASCII de AutoCAD doc dung o moi bang ma Windows.
;;; Huong dan: HUONG-DAN-CAD.md

(vl-load-com)

;; ---------- Cau hinh (co the dat truoc trong acaddoc.lsp de ghi de) ----------
(or *cd-dir*   (setq *cd-dir*   "C:\\Temp"))
(or *cd-input* (setq *cd-input* "C:\\Temp\\cad_dich_input.txt"))
(or *cd-pid*   (setq *cd-pid*   "C:\\Temp\\cad_dich_app.pid"))   ; ung dung tro ly ghi PID vao day
(or *cd-app*   (setq *cd-app*   "C:\\CadDich\\start-assistant.bat")) ; duong dan ung dung tro ly (.bat hoac .exe)
;; File quet cua lenh DQ: thu muc TEMP cua Windows (luon ghi duoc, ke ca may cong ty khoa o C:\)
(or *cd-scan*
    (setq *cd-scan* (strcat (if (getenv "TEMP") (vl-string-right-trim "\\" (getenv "TEMP")) *cd-dir*)
                            "\\cad_scan_new.txt")))

;; ---------- Lam sach chuoi (ham thuan, khong goi AutoCAD) ----------

(defun cd:hexval (c)
  (cond ((<= 48 c 57) (- c 48)) ((<= 65 c 70) (- c 55)) ((<= 97 c 102) (- c 87))))

;; 4 ma ky tu dau cua l la so hex -> gia tri, nguoc lai nil
(defun cd:hex4 (l / v d k)
  (setq v 0 k 0)
  (while (and v (< k 4))
    (if (and l (setq d (cd:hexval (car l))))
      (setq v (+ (* v 16) d) l (cdr l) k (1+ k))
      (setq v nil)))
  v)

;; s: chuoi goc; mtext: T neu la MTEXT; uni: AutoLISP Unicode (LISPSYS=1);
;; dbcs: LISP cu tren Windows bang ma 2 byte (Trung/Nhat/Han) -> khong tach doi ky tu 2 byte
(defun cd:clean (s mtext uni dbcs / l c n h out)
  (setq l (vl-string->list s))
  (while l
    (setq c (car l) l (cdr l))
    (cond
      ;; byte dau ky tu 2 byte: chep nguyen 2 byte (byte sau co the trung ma dau \)
      ((and dbcs (>= c 129) l)
       (setq out (cons (car l) (cons c out)) l (cdr l)))
      ;; %%c %%d %%p %%u %%o %%%
      ((and (= c 37) (= (car l) 37) (cadr l))
       (setq n (cadr l))
       (cond
         ((member n '(117 85 111 79)) (setq l (cddr l)))
         ((= n 37) (setq out (cons 37 out) l (cddr l)))
         ((and uni (member n '(99 67))) (setq out (cons 216 out) l (cddr l)))
         ((and uni (member n '(100 68))) (setq out (cons 176 out) l (cddr l)))
         ((and uni (member n '(112 80))) (setq out (cons 177 out) l (cddr l)))
         (T (setq out (cons c out)))))
      ;; \U+XXXX -> ky tu (chi khi LISP Unicode; LISP cu giu nguyen de ung dung giai ma)
      ((and uni (= c 92) (= (car l) 85) (= (cadr l) 43) (setq h (cd:hex4 (cddr l))))
       (setq out (cons h out) l (cdddr (cdddr l))))
      ;; MTEXT: dau ngoac nhom
      ((and mtext (member c '(123 125))) nil)
      ;; MTEXT: ma bat dau bang dau \
      ((and mtext (= c 92) l)
       (setq n (car l) l (cdr l))
       (cond
         ((member n '(80 78 88)) (setq out (cons 10 (cons 13 out))))   ; \P \N \X -> xuong dong
         ((= n 126) (setq out (cons 32 out)))                            ; \~ -> dau cach
         ((member n '(92 123 125)) (setq out (cons n out)))              ; \\ \{ \}
         ((member n '(76 108 79 111 75 107)) nil)                        ; \L \l \O \o \K \k
         ((= n 83)                                                       ; \Stren^duoi; -> tren/duoi
          (while (and l (/= (car l) 59))
            (setq out (cons (if (member (car l) '(94 35)) 47 (car l)) out) l (cdr l)))
          (setq l (cdr l)))
         ((member n '(65 67 99 70 102 72 104 81 113 84 116 87 119 112)) ; \A \C \c \f \H \Q \T \W \p ...;
          (while (and l (/= (car l) 59)) (setq l (cdr l)))
          (setq l (cdr l)))
         (T (setq out (cons n (cons c out))))))                         ; ma la (\U+ \M+ ...): giu nguyen
      (T (setq out (cons c out)))))
  (vl-string-trim " \t\r\n" (vl-list->string (reverse out))))

;; Ky tu Han (LISP Unicode): CJK co ban, mo rong A, tuong thich, bo thu, U+3005 U+3007,
;; mo rong B tro di (dang nua surrogate UTF-16 hoac ma > FFFF, tuy ban AutoCAD)
(defun cd:han-p (c)
  (or (<= 13312 c 40959) (<= 63744 c 64255) (<= 11904 c 12255) (= c 12293) (= c 12295)
      (<= 55296 c 57343) (<= 131072 c 262143)))

;; Chi giu cac cum chu Han; so do, ky hieu, chu Latin, dau cau, xuong dong -> 1 dau cach giua 2 cum.
;; Giu nguyen ma \U+XXXX va \M+NXXXX chua giai (LISP cu) de ung dung giai ma.
;; dbcs: LISP cu tren Windows bang ma 2 byte -> moi ky tu 2 byte coi la chu Han.
(defun cd:han-only (s dbcs / l out sep k)
  (setq l (vl-string->list s))
  (while l
    (setq k (cond
              ((and dbcs (>= (car l) 129) (cdr l)) 2)
              ((and (= (car l) 92) (= (cadr l) 85) (= (caddr l) 43) (cd:hex4 (cdddr l))) 7)
              ((and (= (car l) 92) (= (cadr l) 77) (= (caddr l) 43)
                    (cadddr l) (<= 49 (cadddr l) 53) (cd:hex4 (cddddr l))) 8)
              ((cd:han-p (car l)) 1)))
    (if k
      (progn
        (if (and sep out) (setq out (cons 32 out)))
        (setq sep nil)
        (repeat k (setq out (cons (car l) out) l (cdr l))))
      (setq sep T l (cdr l))))
  (vl-list->string (reverse out)))

;; Gom chuoi giong nhau, dem so lan -> ((chuoi . so-lan) ...) xep nhieu lan truoc, cung so lan theo ma chu
(defun cd:group (strs / acc p)
  (foreach s strs
    (if (setq p (assoc s acc))
      (setq acc (subst (cons s (1+ (cdr p))) p acc))
      (setq acc (cons (cons s 1) acc))))
  (vl-sort acc
    (function (lambda (a b)
      (if (= (cdr a) (cdr b)) (< (car a) (car b)) (> (cdr a) (cdr b)))))))

;; Cac dong cua file quet: dong dau "#CADSCAN<TAB>1<TAB>ten-ban-ve<TAB>so-doi-tuong", sau do "so-lan<TAB>chuoi"
(defun cd:scan-lines (dwg n grp)
  (cons (strcat "#CADSCAN\t1\t" dwg "\t" (itoa n))
        (mapcar (function (lambda (p) (strcat (itoa (cdr p)) "\t" (car p)))) grp)))

;; ---------- Phan goi AutoCAD / Windows ----------

(defun cd:unicode-p (/ r)
  (setq r (vl-catch-all-apply 'chr '(30000)))
  (and (= (type r) 'STR) (= (ascii r) 30000)))

;; Noi dung day du cua TEXT/MTEXT (MTEXT dai > 250 ky tu nam o cac ma 3 roi ma 1)
(defun cd:raw (ed / s)
  (setq s "")
  (foreach p ed (if (= (car p) 3) (setq s (strcat s (cdr p)))))
  (strcat s (cdr (assoc 1 ed))))

;; Chu cua 1 doi tuong khi quet: TEXT/MTEXT, MULTILEADER (noi dung MTEXT o ma 304). Khong co chu -> nil
(defun cd:ent-text (ed / typ)
  (setq typ (cdr (assoc 0 ed)))
  (cond
    ((and (member typ '("TEXT" "MTEXT")) (= (type (cdr (assoc 1 ed))) 'STR)) (cd:raw ed))
    ((and (= typ "MULTILEADER") (= (type (cdr (assoc 304 ed))) 'STR)) (cdr (assoc 304 ed)))))

;; Thu tu doc: tren xuong duoi, cung dong thi trai sang phai
(defun cd:sort (eds)
  (vl-sort eds
    (function (lambda (a b / pa pb tol)
      (setq pa (cdr (assoc 10 a)) pb (cdr (assoc 10 b))
            tol (* 0.5 (cdr (assoc 40 a))))
      (if (> (abs (- (cadr pa) (cadr pb))) tol)
        (> (cadr pa) (cadr pb))
        (< (car pa) (car pb)))))))

(defun cd:write-utf8 (path str / st r)
  (if (setq st (vlax-create-object "ADODB.Stream"))
    (progn
      (setq r (vl-catch-all-apply
                (function (lambda ()
                  (vlax-put-property st 'Type 2)
                  (vlax-put-property st 'Charset "utf-8")
                  (vlax-invoke-method st 'Open)
                  (if (listp str)   ; danh sach dong: moi dong ket thuc bang CRLF
                    (foreach x str (vlax-invoke-method st 'WriteText (strcat x "\r\n")))
                    (vlax-invoke-method st 'WriteText str))
                  (vlax-invoke-method st 'SaveToFile path 2)
                  (vlax-invoke-method st 'Close)))
                nil))
      (vlax-release-object st)
      (not (vl-catch-all-error-p r)))))

(defun cd:clipboard (str / h r)
  (if (setq h (vlax-create-object "htmlfile"))
    (progn
      (setq r (vl-catch-all-apply
                (function (lambda ()
                  (vlax-invoke-method
                    (vlax-get-property (vlax-get-property h 'ParentWindow) 'ClipboardData)
                    'SetData "Text" str)))
                nil))
      (vlax-release-object h)
      (not (vl-catch-all-error-p r)))))

;; Ung dung dang chay neu file PID ton tai va WMI con thay tien trinh co PID do
(defun cd:app-running-p (/ f pid loc svc res r)
  (if (and (findfile *cd-pid*) (setq f (open *cd-pid* "r")))
    (progn
      (setq pid (read-line f))
      (close f)
      (if (and pid
               (setq pid (vl-string-trim " \t\r\n" pid))
               (wcmatch pid "#*")
               (not (wcmatch pid "*[~0-9]*")))
        (progn
          (setq r (vl-catch-all-apply
                    (function (lambda ()
                      (setq loc (vlax-create-object "WbemScripting.SWbemLocator")
                            svc (vlax-invoke-method loc 'ConnectServer "." "root\\cimv2")
                            res (vlax-invoke-method svc 'ExecQuery
                                  (strcat "SELECT ProcessId FROM Win32_Process WHERE ProcessId=" pid)))
                      (vlax-get-property res 'Count)))
                    nil))
          (foreach o (list res svc loc) (if (= (type o) 'VLA-OBJECT) (vlax-release-object o)))
          (and (numberp r) (> r 0)))))))

(defun cd:start-app ()
  (if (findfile *cd-app*)
    (progn
      (if (wcmatch (strcase *cd-app*) "*.BAT,*.CMD")
        (startapp "cmd.exe" (strcat "/c \"" *cd-app* "\""))   ; .bat phai chay qua cmd
        (startapp *cd-app* (strcat "\"" *cd-input* "\"")))
      T)
    (progn (princ (strcat "\nChua thay ung dung tro ly: " *cd-app*
                          "\n(Dat bien *cd-app* dung duong dan, xem HUONG-DAN-CAD.md)"))
           nil)))

(defun c:DC (/ flt ss i eds uni dbcs s txt n)
  (setq flt '((0 . "TEXT,MTEXT"))
        ss (cond ((ssget "_I" flt)) ((progn (princ "\nChon TEXT/MTEXT can dich: ") (ssget flt)))))
  (sssetfirst nil nil)
  (if (not ss)
    (princ "\nKhong chon duoc TEXT/MTEXT nao.")
    (progn
      (setq i 0 n 0
            uni (cd:unicode-p)
            dbcs (and (not uni)
                      (member (getvar "SYSCODEPAGE") '("ANSI_932" "ANSI_936" "ANSI_949" "ANSI_950"))))
      (repeat (sslength ss)
        (setq eds (cons (entget (ssname ss i)) eds) i (1+ i)))
      (foreach ed (cd:sort eds)
        (if (/= "" (setq s (cd:clean (cd:raw ed) (= "MTEXT" (cdr (assoc 0 ed))) uni dbcs)))
          (setq txt (if txt (strcat txt "\r\n" s) s) n (1+ n))))
      (cond
        ((not txt) (princ "\nCac doi tuong da chon khong co chu."))
        (T
         (if (not (vl-file-directory-p *cd-dir*)) (vl-mkdir *cd-dir*))
         (princ (strcat "\nDa lay " (itoa n) " doi tuong, " (itoa (strlen txt)) " ky tu."))
         (princ (if (cd:write-utf8 *cd-input* txt)
                  (strcat "\nDa ghi: " *cd-input*)
                  (strcat "\nLOI: khong ghi duoc " *cd-input*)))
         (princ (if (cd:clipboard txt) "\nDa copy vao Clipboard." "\nLOI: khong copy duoc vao Clipboard."))
         (if (not uni)
           (princ "\nCanh bao: AutoLISP dang o che do cu (LISPSYS khac 1), chu ngoai bang ma Windows se o dang \\U+XXXX."))
         (if (not (cd:app-running-p))
           (if (cd:start-app) (princ "\nDang mo ung dung tro ly...")))))))
  (princ))

(defun c:CADDICH () (c:DC))

;; Doi tuong chu nam trong dinh nghia block (khong tinh xref, block an danh *...): moi block tinh 1 lan
(defun cd:block-eds (/ rec e ed out)
  (while (setq rec (tblnext "BLOCK" (not rec)))
    (if (and (not (wcmatch (cdr (assoc 2 rec)) "`**"))
             (zerop (logand 20 (cdr (assoc 70 rec)))))
      (progn
        (setq e (cdr (assoc -2 rec)))
        (while e
          (setq ed (entget e))
          (if (member (cdr (assoc 0 ed)) '("TEXT" "MTEXT" "MULTILEADER")) (setq out (cons ed out)))
          (setq e (entnext e))))))
  out)

;; DQ: quet tu moi. Chon vung, hoac Enter de quet ca ban ve (moi layout + ben trong block).
(defun c:DQ (/ flt ss all i eds uni dbcs s strs grp dir)
  (setq flt '((0 . "TEXT,MTEXT,MULTILEADER"))
        ss (cond ((ssget "_I" flt))
                 ((progn (princ "\nChon vung can quet tu moi, hoac Enter de quet ca ban ve: ") (ssget flt)))))
  (sssetfirst nil nil)
  (if (not ss) (setq ss (ssget "_X" flt) all T))
  (setq uni (cd:unicode-p)
        dbcs (and (not uni)
                  (member (getvar "SYSCODEPAGE") '("ANSI_932" "ANSI_936" "ANSI_949" "ANSI_950"))))
  (if ss (progn (setq i 0) (repeat (sslength ss) (setq eds (cons (entget (ssname ss i)) eds) i (1+ i)))))
  (if all (setq eds (append (cd:block-eds) eds)))
  (foreach ed eds
    (if (and (setq s (cd:ent-text ed))
             (/= "" (setq s (cd:han-only (cd:clean s (/= "TEXT" (cdr (assoc 0 ed))) uni dbcs) dbcs))))
      (setq strs (cons s strs))))
  (princ (strcat "\nDa quet " (itoa (length eds)) " doi tuong chu" (if all " (ca ban ve)" "") "."))
  (if (not strs)
    (princ "\nKhong co chu Han nao.")
    (progn
      (setq grp (cd:group strs)
            dir (vl-filename-directory *cd-scan*))
      (if (not (vl-file-directory-p dir)) (vl-mkdir dir))
      (princ (strcat "\n" (itoa (length strs)) " chuoi co chu Han, " (itoa (length grp)) " chuoi khac nhau."))
      (princ (if (cd:write-utf8 *cd-scan* (cd:scan-lines (getvar "DWGNAME") (length eds) grp))
               (strcat "\nDa ghi: " *cd-scan*)
               (strcat "\nLOI: khong ghi duoc " *cd-scan*)))
      (if (not (cd:app-running-p))
        (if (cd:start-app) (princ "\nDang mo ung dung tro ly..."))
        (princ "\nXem tab \"Tu moi tu ban ve\" tren cua so tro ly."))))
  (princ))

(defun c:CADQUET () (c:DQ))

(princ "\ncad-dich.lsp da nap. Go DC (hoac CADDICH) de dich ghi chu, DQ (hoac CADQUET) de quet tu moi ca ban ve.")
(princ)
