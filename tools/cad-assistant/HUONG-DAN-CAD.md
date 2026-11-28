# Trợ lý dịch ghi chú CAD (phồn thể → tiếng Việt)

Gồm các phần chạy trên Windows, không cần Internet:

- **Lệnh `DC` trong AutoCAD** (`cad-dich.lsp`): lấy chữ TEXT/MTEXT, bỏ mã định dạng, ghi vào `C:\Temp\cad_dich_input.txt` và copy vào Clipboard.
- **Lệnh `DQ` trong AutoCAD** (cùng file): quét chữ Hán trong vùng chọn hoặc cả bản vẽ, bỏ số đo và ký hiệu, gom chuỗi giống nhau và đếm số lần, ghi vào `%TEMP%\cad_scan_new.txt`.
- **Trợ lý dưới khay hệ thống** (`start-assistant.bat`, viết bằng PowerShell có sẵn trong Windows 10/11): thấy chữ mới thì bật popup ở góc phải dưới màn hình. Tab **Dịch ghi chú** hiện chữ phồn thể cỡ lớn và bảng tra Chữ / Pinyin / Zhuyin / Nghĩa. Tab **Từ mới từ bản vẽ** liệt kê các cụm chưa có nghĩa để gõ nghĩa và cập nhật từ điển ngay. Nếu máy có Ollama thì popup dịch thêm cả câu.
- **Node.js** (nên có, không bắt buộc): để ghi từ mới vào `data\cad-terms-tc.json` và build lại `data\dict-tc-offline.json`. Không có Node.js thì từ mới vẫn tra được ngay, nhưng chỉ nằm ở hàng chờ `data\cad-terms-queue.json`.

## 1. Cài đặt

1. Chọn một trong hai cách:
   - **Chạy thẳng từ bản clone repo** (nên dùng): ví dụ `D:\hsk16\tools\cad-assistant`. Từ mới thêm trên máy này nằm ngay trong repo, `git commit` + `git push` là về được máy Mac. Phải báo đường dẫn cho lệnh `DC`/`DQ` bằng biến `*cd-app*` (mục 5).
   - **Chép cả thư mục `tools/cad-assistant` thành `C:\CadDich`** (đường dẫn mặc định của `cad-dich.lsp`). Sau khi chép phải có `C:\CadDich\start-assistant.bat`, `C:\CadDich\app\`, `C:\CadDich\data\dict-tc-offline.json`. Từ mới thêm sẽ nằm ở `C:\CadDich\data`, muốn đưa về repo thì chép `cad-terms-tc.json` ngược lại.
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
- Lệnh `CADDICH` làm y hệt `DC`, `CADQUET` làm y hệt `DQ`. Trong `acad.pgp` mặc định, `DC` là lệnh tắt của DesignCenter. Nếu gõ `DC` mà DesignCenter bật lên thì dùng `CADDICH`, hoặc xóa dòng `DC` trong `acad.pgp` rồi gõ `REINIT`.

## 3. Quét từ mới cả bản vẽ và thêm nghĩa

1. Mở bản vẽ mới, gõ `DQ`. Chọn một vùng, hoặc bấm **Enter** để quét cả bản vẽ: mọi layout, và chữ bên trong định nghĩa block (mỗi block tính 1 lần; không quét xref). Lệnh lấy TEXT, MTEXT và MULTILEADER.
2. Lệnh bỏ hết mã định dạng MTEXT, bỏ số đo và ký hiệu (`+536.5`, `cb9-2`, `3mm`…), chỉ giữ cụm chữ Hán. Chuỗi giống nhau được gom và đếm. Kết quả ghi vào `%TEMP%\cad_scan_new.txt`. Trợ lý tự mở (nếu chưa chạy) và chuyển sang tab **Từ mới từ bản vẽ**.
3. Bảng liệt kê các cụm **chưa có nghĩa**, cụm xuất hiện nhiều nhất đứng đầu. Chữ đơn chỉ có nghĩa bộ thủ (ví dụ `高` trong `牆底部高程`) vẫn tính là chưa có nghĩa, vì nó thường là một phần của thuật ngữ chưa có.
4. Gõ nghĩa tiếng Việt vào cột **Nghĩa**. Cột **Chữ** sửa được để tách cụm: ví dụ đổi `牆底部高程` thành `高程`, rồi thêm dòng mới ở cuối bảng cho `牆底部`. Cột **Pinyin** gõ số thanh sau mỗi âm tiết (`gao1 cheng2`, `lv3` = lǚ, số 5 = thanh nhẹ). Để trống thì máy tự lấy (cần `npm install`) và đánh dấu "(cần kiểm)". Zhuyin tự sinh từ pinyin.
5. Bấm **Cập nhật hệ thống**. Từ mới tra được ngay trên cả hai tab, không cần tắt mở trợ lý. Ở nền, trợ lý gọi `node add-terms.mjs`: ghi vào `data\cad-terms-tc.json` (đánh dấu `"confidence": "user"`, bỏ qua từ đã có trong danh sách chuẩn) rồi build lại `data\dict-tc-offline.json`. Kết quả hiện ở dòng trạng thái.
6. Cụm không cần dịch (hư từ như `及`, `與`): chọn ô ở dòng đó, bấm **Bỏ qua dòng đang chọn**. Lần quét sau không hiện lại (danh sách ở `data\scan-ignore.txt`, mỗi dòng 1 cụm, sửa được bằng Notepad).

Thêm nhanh từ màn hình dịch (`DC`): bấm vào dòng xám "(chưa có trong từ điển, bấm để thêm)", hoặc bôi đen một đoạn chữ ở ô trên cùng (ví dụ `高程` trong `牆底部高程+536.5`) rồi bấm **Thêm từ...**. Hộp thêm từ có ô Chữ, Pinyin, Zhuyin, Nghĩa, Loại. Từ đã tự thêm trước đây hiện "(tự thêm)" trong bảng tra. Mở lại hộp thêm từ với từ đó để sửa nghĩa.

Từ pinyin sai (thiếu âm tiết, âm tiết lạ) không được ghi vào `cad-terms-tc.json`. Từ đó ở lại hàng chờ kèm lý do, vẫn tra được. Sửa bằng cách thêm lại đúng chữ đó.

## 4. Dịch cả câu bằng Ollama (không bắt buộc)

Không có Ollama thì popup vẫn tra từ điển ngay. Ô bản dịch AI được thu gọn, dòng trạng thái chỉ ghi "Chế độ từ điển Offline". Muốn có bản dịch cả câu:

1. Cài Ollama cho Windows, rồi chạy `ollama pull qwen2.5` trong cửa sổ lệnh. Đây là bước duy nhất cần Internet, sau đó chạy hoàn toàn offline.
2. Trợ lý tự tìm model có tên bắt đầu bằng `qwen2.5` (ví dụ `qwen2.5:7b`). Trên máy chỉ có CPU, mỗi câu có thể mất 10–30 giây. Popup không bị đơ trong lúc chờ.
3. Không muốn tự dịch mỗi lần popup bật: bỏ dấu ở **Tự dịch cả câu bằng AI** trong menu khay. Khi đó chỉ dịch khi bấm nút.

Bản dịch AI có thể sai. Thuật ngữ trong bảng tra mới là nguồn chính.

## 5. Cấu hình (không bắt buộc)

Tạo `C:\CadDich\config.json`, chỉ ghi mục cần đổi:

```json
{ "Model": "qwen2.5:3b", "WatchClipboard": false, "AutoAI": false, "OllamaUrl": "http://localhost:11434", "NodePath": "D:\\Tools\\node\\node.exe" }
```

`NodePath` chỉ cần khi `node.exe` không nằm trong PATH (ví dụ dùng bản Node.js giải nén, không cài).

Đổi chỗ cài trợ lý thì báo cho lệnh `DC`/`DQ` bằng dòng sau trong `acaddoc.lsp`, đặt trước dòng nạp `cad-dich.lsp`:

```lisp
(setq *cd-app* "D:\\hsk16\\tools\\cad-assistant\\start-assistant.bat")
```

File quét của `DQ` mặc định là `%TEMP%\cad_scan_new.txt`. Muốn đổi thì đặt `*cd-scan*` trong `acaddoc.lsp` và `ScanPath` trong `config.json` cùng một đường dẫn.

## 6. Tránh lỗi font chữ phồn thể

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

## 7. Khi có lỗi

- Chạy `start-assistant.bat debug`: cửa sổ PowerShell sẽ hiện ra cùng thông báo lỗi.
- Nhật ký nằm ở `%TEMP%\cad-dich-app.log`.
- Phần mềm diệt virus có thể chặn PowerShell chạy ẩn. Khi đó thêm thư mục trợ lý vào danh sách ngoại lệ.
- Nhật ký có dòng `add-terms: ...` cho mỗi lần cập nhật từ điển (kết quả JSON của Node.js).
- Dòng trạng thái báo "Máy chưa có Node.js": cài Node.js LTS (hoặc giải nén bản zip rồi đặt `NodePath`). Từ trong hàng chờ được ghi vào file ở lần mở trợ lý kế tiếp.

## 8. Giao ước giữa lệnh DC/DQ và trợ lý

| Mục | Quy ước |
|---|---|
| File đầu vào | `C:\Temp\cad_dich_input.txt`, UTF-8 có BOM, CRLF, ghi đè mỗi lần gõ `DC`. Mỗi đối tượng một dòng. |
| Dạng còn sót | `\U+XXXX`, `\M+NXXXX` (N=2 là Big5), `%%c` `%%d` `%%p`: trợ lý tự giải mã. |
| Báo đang chạy | Trợ lý ghi PID của mình vào `C:\Temp\cad_dich_app.pid` và xóa khi thoát. `DC` dùng WMI kiểm PID đó còn sống không. |
| Mở trợ lý | `DC` gọi `cmd /c "C:\CadDich\start-assistant.bat"`. Nếu file đầu vào mới ghi trong 15 giây, trợ lý hiện nó ngay khi mở. |
| Theo dõi | Trợ lý kiểm file mỗi 200 ms, kiểm Clipboard mỗi 400 ms. Cùng một ghi chú đến từ cả file lẫn Clipboard chỉ xử lý một lần. |
| File quét (DQ) | `%TEMP%\cad_scan_new.txt` (`getenv "TEMP"` trong AutoCAD = `$env:TEMP` của trợ lý), UTF-8 có BOM, CRLF. Dòng 1: `#CADSCAN<TAB>1<TAB>tên bản vẽ<TAB>số đối tượng chữ`. Mỗi dòng sau: `số lần<TAB>chuỗi chỉ còn chữ Hán`, các đoạn bị bỏ thay bằng 1 dấu cách. Còn `\U+`/`\M+` thì trợ lý giải mã. |
| Hàng chờ từ mới | `data\cad-terms-queue.json`: `{ "format": "hsk16-cad-queue", "version": 1, "terms": [{ tc, pinyin, zhuyin, vi, category, context, at }] }`. Trợ lý ghi, `add-terms.mjs` đọc; từ lỗi ở lại kèm `error`. Không đưa lên git. |
| Cập nhật từ điển | `node --no-warnings add-terms.mjs --queue … --terms … --dict …` in đúng 1 dòng JSON: `{ ok, added, updated, unchanged, skipped, rejected, warnings, dictCount, rebuilt }`. |
| Sổ ôn tập | `data\saved-cad-words.json`: `{ "format": "hsk16-cad-words", "version": 1, "words": [{ tc, pinyin, zhuyin, vi, category, source, check, context, savedAt }] }` |

## 9. Đã kiểm và chưa kiểm

Đã kiểm trên máy dev (macOS, không có AutoCAD và không chạy được PowerShell):

- `node tools/cad-assistant/test-lsp.mjs`: các hàm thuần của lệnh `DC` và `DQ` (làm sạch chữ, lọc số đo, gom nhóm, dòng file quét).
- `node --no-warnings tools/cad-assistant/test-lookup.mjs`: từ điển và tốc độ tra.
- `node --no-warnings tools/cad-assistant/test-app.mjs`: mã hóa file `.ps1`/`.bat` và bộ ca `app/test-vectors.json` cho PowerShell.
- `node --no-warnings tools/cad-assistant/test-flow.mjs`: trọn luồng DQ → tìm từ mới → hàng chờ → `add-terms.mjs` → nạp lại, trên bản sao tạm.

Chưa kiểm, cần làm trên Windows (từng bước ở `HANDOVER-WINDOWS.md`):

- `test-gia-lap.bat`;
- lệnh `DC` và `DQ` trong AutoCAD (thử cả `LISPSYS` bằng 1 và bằng 0; `DQ` với block, MULTILEADER);
- tab Từ mới, hộp Thêm từ, nút Cập nhật hệ thống;
- `Ctrl+V` bản dịch vào Notepad và vào CAD;
- Ollama;
- nút **Lưu để ôn tập** rồi nhập file vào hsk16.
