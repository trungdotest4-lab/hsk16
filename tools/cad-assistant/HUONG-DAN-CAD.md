# Trợ lý dịch ghi chú CAD (phồn thể → tiếng Việt)

Gồm 2 phần chạy trên Windows, không cần cài thêm gì và không cần Internet:

- **Lệnh `DC` trong AutoCAD** (`cad-dich.lsp`): lấy chữ TEXT/MTEXT, bỏ mã định dạng, ghi vào `C:\Temp\cad_dich_input.txt` và copy vào Clipboard.
- **Trợ lý dưới khay hệ thống** (`start-assistant.bat`, viết bằng PowerShell có sẵn trong Windows 10/11): thấy chữ mới thì bật popup ở góc phải dưới màn hình. Popup hiện chữ phồn thể cỡ lớn và bảng tra Chữ / Pinyin / Zhuyin / Nghĩa. Nếu máy có Ollama thì popup dịch thêm cả câu.

## 1. Cài đặt

1. Chép cả thư mục `tools/cad-assistant` thành `C:\CadDich`. Sau khi chép phải có `C:\CadDich\start-assistant.bat`, `C:\CadDich\app\`, `C:\CadDich\data\dict-tc-offline.json`.
2. Bấm đúp `C:\CadDich\test-gia-lap.bat` để kiểm. Script này chạy các phép kiểm rồi tự mở trợ lý. Sau đó nó ghi lần lượt 3 ghi chú mẫu, popup phải bật lên 3 lần với đúng các cụm từ in trong cửa sổ đen. Dòng nào báo `TRƯỢT` thì gửi lại nội dung cửa sổ đó.
3. Trong AutoCAD gõ `APPLOAD`, chọn `C:\CadDich\cad-dich.lsp`, bấm **Load**. Muốn tự nạp mỗi lần mở AutoCAD: trong hộp `APPLOAD`, bấm **Contents…** ở mục *Startup Suite*, rồi **Add…** file này.
4. Nếu AutoCAD hỏi có cho chạy file không (cảnh báo bảo mật), thêm `C:\CadDich` vào **Options → Files → Trusted Locations**.
5. Muốn trợ lý chạy cùng Windows: bấm `Win+R`, gõ `shell:startup`, đặt vào thư mục vừa mở một shortcut tới `start-assistant.bat`.

## 2. Cách dùng

- Trong AutoCAD gõ `DC`, chọn chữ, Enter. Có thể chọn chữ trước rồi gõ `DC`. Nếu trợ lý chưa chạy, lệnh `DC` tự mở nó.
- Trợ lý cũng bật popup khi anh copy (`Ctrl+C`) một đoạn có chữ Hán ở bất kỳ đâu. Muốn tắt: bấm chuột phải vào biểu tượng 譯 dưới khay, bỏ dấu ở **Theo dõi Clipboard**.
- Trên popup:
  - Dòng chữ xanh đậm là thuật ngữ CAD. Dòng có "(cần kiểm)" là từ chưa được thẩm định. Dòng xám là chữ chưa có trong từ điển.
  - **Dịch cả câu (AI)**: gửi cả ghi chú cho Ollama trên máy, kèm bảng thuật ngữ vừa tra để AI dùng đúng từ.
  - **Copy bản dịch**: copy bản dịch AI. Chưa có bản dịch AI thì copy bảng tra từ, mỗi cụm một dòng. Sau đó `Ctrl+V` vào MTEXT trong CAD.
  - **Lưu để ôn tập**: chọn một hoặc vài dòng trong bảng (giữ `Ctrl` để chọn nhiều) rồi bấm. Từ được lưu vào `C:\CadDich\data\saved-cad-words.json`, từ đã lưu rồi thì bỏ qua. Mở trang **Từ CAD** trên hsk16 để nhập file này và ôn flashcard, nghe phát âm.
  - `Esc` hoặc **Đóng** để ẩn popup. Bấm đúp biểu tượng 譯 để mở lại.
- Lệnh `CADDICH` làm y hệt `DC`. Trong `acad.pgp` mặc định, `DC` là lệnh tắt của DesignCenter. Nếu gõ `DC` mà DesignCenter bật lên thì dùng `CADDICH`, hoặc xóa dòng `DC` trong `acad.pgp` rồi gõ `REINIT`.

## 3. Dịch cả câu bằng Ollama (không bắt buộc)

Không có Ollama thì popup vẫn tra từ điển ngay, chỉ báo "Không thấy Ollama". Muốn có bản dịch cả câu:

1. Cài Ollama cho Windows, rồi chạy `ollama pull qwen2.5` trong cửa sổ lệnh. Đây là bước duy nhất cần Internet, sau đó chạy hoàn toàn offline.
2. Trợ lý tự tìm model có tên bắt đầu bằng `qwen2.5` (ví dụ `qwen2.5:7b`). Trên máy chỉ có CPU, mỗi câu có thể mất 10–30 giây. Popup không bị đơ trong lúc chờ.
3. Không muốn tự dịch mỗi lần popup bật: bỏ dấu ở **Tự dịch cả câu bằng AI** trong menu khay. Khi đó chỉ dịch khi bấm nút.

Bản dịch AI có thể sai. Thuật ngữ trong bảng tra mới là nguồn chính.

## 4. Cấu hình (không bắt buộc)

Tạo `C:\CadDich\config.json`, chỉ ghi mục cần đổi:

```json
{ "Model": "qwen2.5:3b", "WatchClipboard": false, "AutoAI": false, "OllamaUrl": "http://localhost:11434" }
```

Đổi chỗ cài trợ lý thì báo cho lệnh `DC` bằng dòng sau trong `acaddoc.lsp`, đặt trước dòng nạp `cad-dich.lsp`:

```lisp
(setq *cd-app* "D:\\CongCu\\CadDich\\start-assistant.bat")
```

## 5. Tránh lỗi font chữ phồn thể

**Chế độ AutoLISP.** Gõ `LISPSYS` ở dòng lệnh:

- Giá trị `1` (mặc định từ AutoCAD 2021) là tốt nhất.
- Giá trị `0`, hoặc AutoCAD bản trước 2021: chữ ngoài bảng mã Windows ra dạng `\U+92C1`. Trợ lý tự giải mã dạng này nên vẫn dùng được. Muốn chữ ra thẳng thì đặt `LISPSYS` bằng `1` rồi khởi động lại AutoCAD.

**Chữ trên bản vẽ hiện `???` hoặc ô vuông.** Lỗi do kiểu chữ (text style) thiếu font tiếng Trung. Gõ `STYLE` và chọn một trong hai cách:

- Font TrueType `PMingLiU` (新細明體) hoặc `Microsoft JhengHei` (微軟正黑體). Không chọn tên font có `@` ở đầu, đó là font chữ dọc.
- Font SHX, tích **Use Big Font**, chọn `chineset.shx` (bộ phồn thể). Đừng chọn `gbcbig.shx`, đó là bộ giản thể.

**Mở bản vẽ báo thiếu SHX.** Chọn `chineset.shx` cho Big Font bị thiếu, hoặc đặt biến `FONTALT`.

**Bản vẽ cũ làm trên Windows tiếng Trung.** Chữ có thể ra dạng `\M+2xxxx` (mã Big5). Trợ lý tự giải mã dạng này.

**Cài đặt Windows:**

- *Language for non-Unicode programs* đặt là **Chinese (Traditional, Taiwan)**: giúp AutoCAD/LISP bản cũ đọc đúng Big5.
- Ô *Beta: Use Unicode UTF-8…*: nếu bật mà AutoCAD bị lỗi chữ thì tắt đi.

**Popup hiện ô vuông thay cho chữ.** Máy thiếu font `Microsoft JhengHei UI`. Cài gói ngôn ngữ phụ *Chinese (Traditional)* trong Windows Settings.

## 6. Khi có lỗi

- Chạy `start-assistant.bat debug`: cửa sổ PowerShell sẽ hiện ra cùng thông báo lỗi.
- Nhật ký nằm ở `%TEMP%\cad-dich-app.log`.
- Phần mềm diệt virus có thể chặn PowerShell chạy ẩn. Khi đó thêm `C:\CadDich` vào danh sách ngoại lệ.

## 7. Giao ước giữa lệnh DC và trợ lý

| Mục | Quy ước |
|---|---|
| File đầu vào | `C:\Temp\cad_dich_input.txt`, UTF-8 có BOM, CRLF, ghi đè mỗi lần gõ `DC`. Mỗi đối tượng một dòng. |
| Dạng còn sót | `\U+XXXX`, `\M+NXXXX` (N=2 là Big5), `%%c` `%%d` `%%p`: trợ lý tự giải mã. |
| Báo đang chạy | Trợ lý ghi PID của mình vào `C:\Temp\cad_dich_app.pid` và xóa khi thoát. `DC` dùng WMI kiểm PID đó còn sống không. |
| Mở trợ lý | `DC` gọi `cmd /c "C:\CadDich\start-assistant.bat"`. Nếu file đầu vào mới ghi trong 15 giây, trợ lý hiện nó ngay khi mở. |
| Theo dõi | Trợ lý kiểm file mỗi 200 ms, kiểm Clipboard mỗi 400 ms. Cùng một ghi chú đến từ cả file lẫn Clipboard chỉ xử lý một lần. |
| Sổ ôn tập | `data\saved-cad-words.json`: `{ "format": "hsk16-cad-words", "version": 1, "words": [{ tc, pinyin, zhuyin, vi, category, source, check, context, savedAt }] }` |

## 8. Đã kiểm và chưa kiểm

Đã kiểm trên máy dev (macOS, không có AutoCAD và không chạy được PowerShell):

- `node tools/cad-assistant/test-lsp.mjs`: hàm làm sạch chữ của lệnh `DC`.
- `node --no-warnings tools/cad-assistant/test-lookup.mjs`: từ điển và tốc độ tra.
- `node --no-warnings tools/cad-assistant/test-app.mjs`: mã hóa file `.ps1`/`.bat` và bộ ca `app/test-vectors.json` cho PowerShell.

Chưa kiểm, cần làm trên Windows:

- `test-gia-lap.bat`;
- lệnh `DC` trong AutoCAD (thử cả `LISPSYS` bằng 1 và bằng 0);
- `Ctrl+V` bản dịch vào Notepad và vào CAD;
- Ollama;
- nút **Lưu để ôn tập** rồi nhập file vào hsk16.
