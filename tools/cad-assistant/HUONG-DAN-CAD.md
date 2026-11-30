# Trợ lý dịch phồn thể → tiếng Việt (dùng cả ngoài AutoCAD)

Trợ lý chạy dưới khay hệ thống suốt buổi làm việc, ở mọi ứng dụng (AutoCAD, Word, Excel, Outlook, trình duyệt, LINE...). Bôi chọn hoặc `Ctrl+C` một đoạn có chữ Hán là popup bật lên dịch. Câu đã dịch được lưu vào thư viện, gặp lại đúng câu đó thì lấy ngay, không dịch lại.

Gồm các phần chạy trên Windows, không cần Internet (trừ khi bật DeepSeek, mục 4):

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
- **Ngoài AutoCAD**, ở ứng dụng bất kỳ:
  - **Bôi chọn** (kéo chuột qua) một đoạn có chữ Hán là popup bật lên, không cần copy. Cách này đọc chữ đang chọn qua UI Automation của Windows, không đụng Clipboard. Chạy được ở ứng dụng có hỗ trợ (thường là Word, Notepad, Edge, Chrome). Ứng dụng không hỗ trợ (ví dụ một số trình xem PDF, phần mềm cũ) thì bôi chọn rồi `Ctrl+C`. Bôi chọn trong AutoCAD bị bỏ qua vì đã có lệnh `DC` (mục `SelectionIgnore`, mục 5). Muốn tắt: chuột phải biểu tượng 譯 dưới khay, bỏ dấu **Dịch khi bôi chọn chữ**.
  - **`Ctrl+C`** một đoạn có chữ Hán. Muốn tắt: bỏ dấu **Theo dõi Clipboard**.
  - Popup bật lên ở góc phải dưới nhưng không lấy mất con trỏ: anh gõ hay bôi chọn tiếp ở cửa sổ đang làm việc được ngay.
- Trên popup:
  - Dòng chữ xanh đậm là thuật ngữ CAD. Dòng có "(cần kiểm)" là từ chưa được thẩm định. Dòng xám là chữ chưa có trong từ điển.
  - **Dịch cả câu (AI)**: gửi cả ghi chú cho Ollama trên máy (hoặc DeepSeek nếu đã bật, xem mục 4), kèm bảng thuật ngữ vừa tra để AI dùng đúng từ.
  - Câu đã có trong **thư viện bản dịch**: ô bản dịch hiện ngay bản đã lưu, dòng trạng thái ghi "Bản dịch lấy từ thư viện", không gọi AI (không tốn tiền, chạy cả khi không có mạng).
  - **Lưu bản dịch**: sửa bản dịch trong ô (ô này gõ được) rồi bấm để lưu vào thư viện. Bản sửa tay được giữ, AI không tự ghi đè. Máy không có AI: bấm lần đầu để mở ô, gõ bản dịch, bấm lần nữa để lưu.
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

Thêm nhanh từ màn hình dịch (`DC`): bấm vào dòng xám "(chưa có trong từ điển, bấm để thêm)", hoặc bôi đen một đoạn chữ ở ô trên cùng (ví dụ `高程` trong `牆底部高程+536.5`) rồi bấm **Thêm từ...**. Khung nhập hiện ở cuối popup, có ô Chữ, Pinyin, Zhuyin, Nghĩa, Loại; `Enter` để lưu, `Esc` để hủy. Từ đã tự thêm trước đây hiện "(tự thêm)" trong bảng tra. Mở lại khung này với từ đó để sửa nghĩa.

Từ pinyin sai (thiếu âm tiết, âm tiết lạ) không được ghi vào `cad-terms-tc.json`. Từ đó ở lại hàng chờ kèm lý do, vẫn tra được. Sửa bằng cách thêm lại đúng chữ đó.

## 4. Dịch cả câu bằng AI (không bắt buộc)

Không có AI thì popup vẫn tra từ điển ngay. Ô bản dịch AI được thu gọn, dòng trạng thái chỉ ghi "Chế độ từ điển Offline". Có hai cách để có bản dịch cả câu.

### Cách A: Ollama trên máy (offline)

1. Cài Ollama cho Windows, rồi chạy `ollama pull qwen2.5` trong cửa sổ lệnh. Đây là bước duy nhất cần Internet, sau đó chạy hoàn toàn offline.
2. Trợ lý tự tìm model có tên bắt đầu bằng `qwen2.5` (ví dụ `qwen2.5:7b`). Trên máy chỉ có CPU, mỗi câu có thể mất 10–30 giây. Popup không bị đơ trong lúc chờ.
3. Không muốn tự dịch mỗi lần popup bật: bỏ dấu ở **Tự dịch cả câu bằng AI** trong menu khay. Khi đó chỉ dịch khi bấm nút.

### Cách B: API DeepSeek (qua Internet, trả tiền theo token)

**Dữ liệu gửi đi:** mỗi lần dịch, trợ lý gửi lên máy chủ DeepSeek chữ của ghi chú đang dịch và bảng thuật ngữ đã tra cho ghi chú đó. Không gửi file bản vẽ, file quét `DQ` hay từ điển. Hỏi quy định của công ty trước khi bật cách này.

1. Tạo API key ở platform.deepseek.com (mục API Keys) và nạp tiền vào tài khoản.
2. Đặt khóa vào biến môi trường của người dùng Windows (không cần quyền admin). Mở cửa sổ lệnh `cmd` và chạy:

   ```bat
   setx DEEPSEEK_API_KEY "sk-...khóa của anh..."
   ```

   Không ghi khóa vào file trong repo, không gửi khóa qua chat. Có thể ghi `"DeepSeekApiKey"` trong `config.json` (file này không được commit), nhưng biến môi trường an toàn hơn.
3. Bật DeepSeek trong `config.json` (cùng thư mục với `start-assistant.bat`):

   ```json
   { "AiProvider": "deepseek" }
   ```

4. Thoát trợ lý (chuột phải biểu tượng 譯 → **Thoát**) rồi mở lại `start-assistant.bat`, để trợ lý đọc được biến môi trường mới.
5. Popup có nút **Dịch cả câu (DeepSeek)**. Mặc định chỉ gửi khi bấm nút. Muốn tự gửi mỗi ghi chú thì đánh dấu **Tự gửi mỗi ghi chú lên DeepSeek để dịch** trong menu khay, hoặc ghi `"CloudAutoAI": true` vào `config.json`. Nếu đang bật **Theo dõi Clipboard**, mọi chữ Hán anh copy cũng sẽ được gửi đi.

Các mục khác trong `config.json`: `DeepSeekModel` (mặc định `deepseek-flash`, rẻ và nhanh; `deepseek-v4-pro` tốt hơn nhưng đắt hơn), `DeepSeekUrl` (mặc định `https://api.deepseek.com`). Trợ lý tắt chế độ suy nghĩ của model cho nhanh và rẻ. Dòng trạng thái ghi số token đã dùng cho mỗi câu.

Dòng trạng thái khi lỗi:

| Thông báo | Cách xử lý |
| --- | --- |
| Chưa có API key DeepSeek | Làm lại bước 2, rồi thoát và mở lại trợ lý. |
| API key DeepSeek sai hoặc đã bị thu hồi | Tạo khóa mới, chạy lại `setx`. |
| Tài khoản DeepSeek hết tiền | Nạp thêm tiền ở platform.deepseek.com. |
| Không kết nối được DeepSeek | Mạng công ty chặn `api.deepseek.com`, hoặc proxy cần đăng nhập. Hỏi bộ phận IT. |

Bản dịch AI có thể sai. Thuật ngữ trong bảng tra mới là nguồn chính.

### Thư viện bản dịch

Mỗi câu AI dịch xong được lưu vào `data\translation-memory.json`. Lần sau gặp lại đúng câu đó (bỏ qua khoảng trắng đầu cuối, chữ/số toàn khổ như `３ｍｍ` coi như `3mm`), trợ lý lấy bản đã lưu, không gọi AI. Bấm **Dịch cả câu** để dịch lại câu đó nếu muốn.

- Thư viện chỉ so khớp **cả câu**. Từ đơn và cụm từ thì đã có từ điển tra ngay (mục 3 để thêm từ mới).
- File này nằm trên máy, không được đưa lên git (có thể chứa nội dung email, tài liệu đã copy). Muốn dùng chung giữa các máy thì đồng bộ qua Google Drive (dưới đây).
- Muốn xóa một câu đã lưu sai: sửa bản dịch rồi bấm **Lưu bản dịch**. Muốn xóa cả thư viện: thoát trợ lý rồi xóa file.

### Đồng bộ thư viện giữa các máy qua Google Drive

Mỗi máy ghi một file riêng vào cùng một thư mục trên Google Drive, ví dụ `translation-memory-PC-CONGTY.json`, `translation-memory-MacBook-Pro.json`. Trợ lý đọc gộp file của mọi máy, nên hai máy không bao giờ ghi đè file của nhau. Câu máy kia vừa lưu sẽ dùng được sau khoảng 5 giây, cộng thời gian Google Drive đồng bộ.

1. Cài **Google Drive for desktop** (google.com/drive/download) trên mỗi máy rồi đăng nhập cùng một tài khoản Google. Trên máy công ty, bước cài có thể cần quyền admin, khi đó nhờ bộ phận IT.
2. Trong Google Drive, tạo thư mục `TroLyDich`.
3. Tìm đường dẫn thư mục đó trên máy. Windows: mở File Explorer, thường là `G:\My Drive\TroLyDich` (giao diện tiếng Việt có thể là `G:\Drive của tôi\TroLyDich`).
4. Ghi vào `config.json`, nhớ viết `\\` thay cho mỗi dấu `\`:

   ```json
   { "TmSyncDir": "G:\\My Drive\\TroLyDich" }
   ```

5. Thoát trợ lý rồi mở lại. Câu đã lưu trước đó trên máy được chép sang file trên Drive ở lần lưu câu tiếp theo.

Khi cùng một câu có hai bản dịch khác nhau: bản sửa tay thắng bản AI; cùng là bản AI hoặc cùng sửa tay thì bản lưu sau thắng. Google Drive chưa chạy (chưa có ổ `G:`) thì trợ lý lưu tạm vào `data\translation-memory.json` trên máy, và lần lưu sau khi Drive chạy lại sẽ tự chép sang.

Nội dung các câu đã dịch sẽ nằm trên Google Drive của tài khoản đó. Hỏi quy định của công ty trước khi bật.

## 5. Cấu hình (không bắt buộc)

Tạo `C:\CadDich\config.json`, chỉ ghi mục cần đổi:

```json
{ "Model": "qwen2.5:3b", "WatchClipboard": false, "AutoAI": false, "OllamaUrl": "http://localhost:11434", "NodePath": "D:\\Tools\\node\\node.exe", "AiProvider": "ollama", "WatchSelection": true, "SelectionIgnore": ["acad"] }
```

`WatchSelection`: dịch khi bôi chọn chữ (mặc định bật). `SelectionIgnore`: tên tiến trình bỏ qua khi bôi chọn, xem tên trong Task Manager, tab Details, bỏ đuôi `.exe` (mặc định `["acad"]`). `TmPath`: đường dẫn thư viện bản dịch trên máy. `TmSyncDir`: thư mục đồng bộ thư viện giữa các máy (mục 4, Google Drive).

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

## 10. Bản macOS (MacBook)

Ứng dụng nhỏ trên thanh menu (biểu tượng 譯), viết bằng Swift, mã ở `mac/`. Làm giống bản Windows: bôi chọn chữ Hán hoặc Cmd+C ở ứng dụng bất kỳ là bật popup tra từ điển; dịch cả câu bằng Ollama hoặc DeepSeek; thư viện bản dịch cùng định dạng, đồng bộ chung thư mục Google Drive với máy Windows; nút **Lưu để ôn tập** ghi `data/saved-cad-words.json` như bản Windows. Không có lệnh `DC`/`DQ` (không có AutoCAD) và chưa có hộp thêm từ mới vào từ điển (thêm từ trên máy Windows rồi `git pull`).

**Dựng và chạy** (cần Command Line Tools của Xcode: `xcode-select --install`):

```bash
tools/cad-assistant/mac/test.sh     # kiểm phần lõi bằng app/test-vectors.json
tools/cad-assistant/mac/build.sh    # dựng mac/build/TroLyDich.app
open tools/cad-assistant/mac/build/TroLyDich.app
```

Ứng dụng đọc từ điển và `config.json` trong thư mục `tools/cad-assistant` của repo đã dựng nó (đường dẫn ghi sẵn trong ứng dụng). Chuyển repo sang chỗ khác, hoặc sau khi `git pull` có mã mới, thì chạy lại `build.sh`. Repo nằm trên ổ ngoài thì phải cắm ổ trước khi mở ứng dụng.

**Quyền Accessibility** (để dịch khi bôi chọn): menu 譯 → **Cấp quyền Accessibility…** → bật **TroLyDich** trong System Settings → Privacy & Security → Accessibility. Chưa cấp quyền thì Cmd+C vẫn dùng được. Dựng lại ứng dụng thì có thể phải tắt rồi bật lại quyền này. Bôi chọn chạy được ở ứng dụng có hỗ trợ Accessibility (Safari, Notes, Pages, Word, Mail; Chrome và ứng dụng Electron được yêu cầu bật hỗ trợ khi đọc). Bấm đúp chọn 1 từ cũng được.

**DeepSeek trên Mac:** lưu khóa vào Keychain (ứng dụng mở từ Finder không thấy biến môi trường của Terminal). Mở Terminal, chạy lệnh dưới đây rồi dán khóa khi được hỏi (khóa không hiện trên màn hình, không lưu vào lịch sử lệnh):

```bash
security add-generic-password -a "$USER" -s TroLyDich-DeepSeek -w
```

Rồi tạo `tools/cad-assistant/config.json` trên Mac (file này không đưa lên git, mỗi máy một file):

```json
{ "AiProvider": "deepseek", "CloudAutoAI": true, "TmSyncDir": "~/Library/CloudStorage/GoogleDrive-<email>/My Drive/TroLyDich" }
```

`TmSyncDir` trên Mac là thư mục Google Drive for desktop tạo trong `~/Library/CloudStorage` (mở Finder, mục Google Drive ở thanh bên để xem tên thật). Bỏ `TmSyncDir` nếu chưa cài Google Drive. `SelectionIgnore` trên Mac ghi tên ứng dụng hoặc bundle id, ví dụ `["Terminal", "com.apple.Terminal"]`.

**Mở cùng máy:** System Settings → General → Login Items → bấm **+** → chọn `TroLyDich.app`.

**Khi có lỗi:** nhật ký ở `~/Library/Logs/TroLyDich.log`. Chạy kèm nhật ký chi tiết: `TROLYDICH_DEBUG=1 tools/cad-assistant/mac/build/TroLyDich.app/Contents/MacOS/TroLyDich`.

## 9. Đã kiểm và chưa kiểm

Đã kiểm trên máy dev (macOS, không có AutoCAD; PowerShell 7 chạy tạm để kiểm phần lõi):

- `node tools/cad-assistant/test-lsp.mjs`: các hàm thuần của lệnh `DC` và `DQ` (làm sạch chữ, lọc số đo, gom nhóm, dòng file quét).
- `node --no-warnings tools/cad-assistant/test-lookup.mjs`: từ điển và tốc độ tra.
- `node --no-warnings tools/cad-assistant/test-app.mjs`: mã hóa file `.ps1`/`.bat` và bộ ca `app/test-vectors.json` cho PowerShell.
- `node --no-warnings tools/cad-assistant/test-flow.mjs`: trọn luồng DQ → tìm từ mới → hàng chờ → `add-terms.mjs` → nạp lại, trên bản sao tạm.
- `tools/cad-assistant/mac/test.sh`: lõi bản macOS (tách cụm so với `app/test-vectors.json`, DeepSeek, thư viện và gộp nhiều máy, sổ ôn tập).
- Bản macOS chạy thật trên MacBook: Cmd+C bật popup không lấy con trỏ, dịch bằng DeepSeek thật, lưu vào thư mục đồng bộ, gộp câu do mã PowerShell (giả làm máy Windows) ghi, câu lặp lại lấy từ thư viện. Chưa kiểm trên Mac: dịch khi bôi chọn (cần người dùng cấp quyền Accessibility), Google Drive thật.

Chưa kiểm, cần làm trên Windows (từng bước ở `HANDOVER-WINDOWS.md`):

- `test-gia-lap.bat`;
- lệnh `DC` và `DQ` trong AutoCAD (thử cả `LISPSYS` bằng 1 và bằng 0; `DQ` với block, MULTILEADER);
- tab Từ mới, hộp Thêm từ, nút Cập nhật hệ thống;
- `Ctrl+V` bản dịch vào Notepad và vào CAD;
- dịch khi bôi chọn ở Word, Edge, Chrome, Notepad, PDF; popup không lấy mất con trỏ;
- thư viện bản dịch trong ứng dụng thật (phần lưu/tìm/sửa và gộp file nhiều máy được kiểm trong `test-gia-lap.bat`);
- đồng bộ qua Google Drive for desktop thật (ổ `G:`, thời gian đồng bộ, file xung đột do Drive tạo);
- Ollama;
- DeepSeek: khóa, kết nối qua mạng công ty, bản dịch và thông báo lỗi (phần dựng yêu cầu và đọc trả lời được kiểm không cần mạng trong `test-gia-lap.bat`);
- nút **Lưu để ôn tập** rồi nhập file vào hsk16.
