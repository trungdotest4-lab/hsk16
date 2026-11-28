# Dùng lệnh DC trong AutoCAD

Lệnh `DC` lấy chữ từ các đối tượng TEXT/MTEXT đã chọn và bỏ hết mã định dạng. Chữ sạch được ghi vào `C:\Temp\cad_dich_input.txt` và copy luôn vào Clipboard. Sau đó lệnh mở ứng dụng trợ lý dịch nếu ứng dụng chưa chạy.

## 1. Nạp file vào AutoCAD

1. Chép `cad-dich.lsp` vào một thư mục cố định, ví dụ `C:\CadDich\`.
2. Trong AutoCAD gõ `APPLOAD`, chọn `cad-dich.lsp`, bấm **Load**. Dòng lệnh hiện `cad-dich.lsp da nap` là được.
3. Muốn tự nạp mỗi lần mở AutoCAD: trong hộp `APPLOAD`, bấm **Contents…** ở mục *Startup Suite*, rồi **Add…** file `cad-dich.lsp`.
4. Nếu AutoCAD hỏi có cho chạy file không (cảnh báo bảo mật), thêm thư mục `C:\CadDich` vào **Options → Files → Trusted Locations**.

## 2. Cách dùng

- Gõ `DC` rồi Enter, quét chọn chữ cần dịch, Enter lần nữa. Có thể chọn chữ trước rồi mới gõ `DC`.
- Chọn nhiều đối tượng một lúc: chữ được xếp theo thứ tự đọc, từ trên xuống, cùng hàng thì từ trái sang.
- Sau khi chạy, chữ đã nằm trong Clipboard, `Ctrl+V` vào đâu cũng được.
- Lệnh `CADDICH` làm y hệt `DC`. Trong file `acad.pgp` mặc định, `DC` là lệnh tắt của DesignCenter (`ADCENTER`). Nếu gõ `DC` mà DesignCenter bật lên thì dùng `CADDICH`, hoặc xóa dòng `DC` trong `acad.pgp` rồi gõ `REINIT`.

Đường dẫn ứng dụng trợ lý mặc định là `C:\CadDich\cad-dich-app.exe` (sẽ làm ở bước 3). Muốn đổi thì thêm dòng sau vào `acaddoc.lsp`, đặt trước dòng nạp `cad-dich.lsp`:

```lisp
(setq *cd-app* "D:\\CongCu\\cad-dich-app.exe")
```

Khi chưa có ứng dụng, lệnh vẫn ghi file và copy Clipboard bình thường, chỉ báo thêm dòng "Chua thay ung dung tro ly".

## 3. Tránh lỗi font chữ phồn thể

**Kiểm chế độ AutoLISP trước tiên.** Gõ `LISPSYS` ở dòng lệnh:

- Giá trị `1` (mặc định từ AutoCAD 2021) là tốt nhất: AutoLISP xử lý Unicode, chữ Hán ra đúng.
- Giá trị `0`, hoặc AutoCAD bản cũ hơn 2021: chữ nằm ngoài bảng mã của Windows sẽ ra dạng `\U+92C1` thay vì `鋁`. Ứng dụng trợ lý sẽ tự giải mã dạng này. Muốn chữ ra thẳng thì gõ `LISPSYS`, nhập `1`, rồi khởi động lại AutoCAD.

**Chữ trên bản vẽ hiện `???` hoặc ô vuông.** Lỗi này do kiểu chữ (text style) thiếu font tiếng Trung, không phải do lệnh `DC`. Gõ `STYLE` và chọn một trong hai cách:

- Font TrueType `PMingLiU` (新細明體) hoặc `Microsoft JhengHei` (微軟正黑體). Không chọn tên font có `@` ở đầu, đó là font chữ dọc.
- Font SHX, tích **Use Big Font**, chọn Big Font `chineset.shx` (bộ chữ phồn thể có sẵn trong AutoCAD). Đừng chọn `gbcbig.shx`, đó là bộ giản thể.

**Mở bản vẽ báo thiếu font SHX.** Chọn `chineset.shx` cho Big Font bị thiếu. Có thể đặt biến `FONTALT` để AutoCAD tự thay font SHX bị thiếu.

**Bản vẽ cũ làm trên máy Windows tiếng Trung.** Chữ có thể ra dạng `\M+2xxxx` (mã Big5). Lệnh `DC` giữ nguyên dạng này để ứng dụng trợ lý giải mã.

**Cài đặt Windows nên giữ:**

- *Language for non-Unicode programs* đặt là **Chinese (Traditional, Taiwan)**: giúp các bản AutoCAD và LISP cũ đọc đúng chữ Big5.
- Ô *Beta: Use Unicode UTF-8 for worldwide language support*: nếu bật mà AutoCAD hay LISP bị lỗi chữ thì tắt đi.

File `cad-dich.lsp` chỉ chứa ký tự ASCII, vì vậy câu báo ở dòng lệnh là tiếng Việt không dấu. Mở file bằng trình soạn thảo nào rồi lưu lại cũng không bị lỗi bảng mã.

## 4. Giao ước với ứng dụng trợ lý (cho bước 3)

| Mục | Quy ước |
|---|---|
| File đầu vào | `C:\Temp\cad_dich_input.txt`, UTF-8 có BOM, xuống dòng CRLF. Mỗi lần gõ `DC` ghi đè toàn bộ file. Mỗi đối tượng một dòng, MTEXT nhiều đoạn thì thành nhiều dòng. |
| Dạng còn sót cần giải mã | `\U+XXXX` (LISP cũ), `\M+2XXXX` (Big5), `%%c` `%%d` `%%p` (LISP cũ) |
| Báo đang chạy | Khi khởi động, ứng dụng ghi PID của mình (chỉ chữ số) vào `C:\Temp\cad_dich_app.pid`, khi thoát thì xóa. LISP dùng WMI kiểm PID này còn sống không. |
| Mở ứng dụng | `startapp` gọi `*cd-app*` kèm đường dẫn file đầu vào làm tham số đầu tiên. Ứng dụng đọc file này ngay khi mở. |
| Đang chạy ngầm | Ứng dụng theo dõi file đầu vào hoặc Clipboard. Nên chờ khoảng 200 ms sau sự kiện thay đổi rồi mới đọc, vì một lần ghi có thể bắn nhiều sự kiện. |

## 5. Đã kiểm và chưa kiểm

- Đã kiểm trên máy dev (không có AutoCAD): hàm làm sạch `cd:clean` chạy đúng 13 mẫu MTEXT/TEXT và ca Big5 2 byte, có ca đối chứng. Lệnh chạy kiểm: `node tools/cad-assistant/test-lsp.mjs`.
- Chưa kiểm, cần thử trên AutoCAD Windows thật:
  - nạp file không báo lỗi;
  - chọn 1 TEXT và nhiều MTEXT;
  - mở `cad_dich_input.txt` bằng Notepad thấy đúng chữ phồn thể;
  - `Ctrl+V` vào Notepad thấy đúng chữ, không ra `???`;
  - thử với `LISPSYS` bằng 1 và bằng 0;
  - thư mục `C:\Temp` được tự tạo khi chưa có.
