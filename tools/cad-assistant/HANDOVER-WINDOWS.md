# Bàn giao sang máy Windows công ty: lệnh DQ, tab "Từ mới từ bản vẽ", nạp nóng từ điển

Tài liệu này dành cho Claude Code chạy trên máy Windows ở công ty, đọc sau khi `git pull`. Đọc thêm `CLAUDE.md` ở gốc repo (quy tắc làm việc) và `HUONG-DAN-CAD.md` (hướng dẫn cho người dùng).

## 1. Luồng làm việc

| | MacBook (dev) | Windows công ty (chạy thật) |
|---|---|---|
| Có gì | VS Code + Claude Code, Node.js, repo hsk16. Không có AutoCAD, không chạy được PowerShell. | AutoCAD, Windows PowerShell 5.1, trợ lý đang chạy dưới khay. **Không có Ollama.** Có thể không ghi được ở gốc ổ `C:\`. |
| Làm gì | Viết code, kiểm bằng script Node (có giả lập AutoLISP và giả lập trọn luồng). | `git pull`, chạy `test-gia-lap.bat`, nạp lại `cad-dich.lsp`, thử `DC`/`DQ` trên bản vẽ thật, gõ nghĩa từ mới. |
| Dữ liệu đi về | Nhận `cad-terms-tc.json` + `dict-tc-offline.json` có từ mới khi máy Windows commit và push. | Từ mới ghi thẳng vào `data\cad-terms-tc.json` (nếu trợ lý chạy từ bản clone repo). |

Ảnh chụp người dùng gửi: lệnh `DC` và popup đã chạy trên máy công ty. Ghi chú `牆底部高程+536.5` ra ba dòng: `牆底部` (chưa có), `高` (nghĩa bộ thủ "cao"), `程` (chưa có). Dòng trạng thái báo dài "Không thấy Ollama...". Bản này sửa đúng hai việc đó: thêm từ mới ngay tại chỗ, và chỉ ghi gọn "Chế độ từ điển Offline".

## 2. File đã tạo hoặc sửa

Tất cả nằm trong `tools/cad-assistant/`. `git pull` là đủ. Nếu trợ lý đang chạy từ bản chép `C:\CadDich`, xem mục 3, bước 2.

| File | Trạng thái | Vai trò |
|---|---|---|
| `cad-dich.lsp` | sửa | Thêm lệnh `DQ`/`CADQUET` và các hàm `cd:han-p`, `cd:han-only`, `cd:group`, `cd:scan-lines`, `cd:ent-text`, `cd:block-eds`. Biến mới `*cd-scan*` (mặc định `%TEMP%\cad_scan_new.txt`). `DC` giữ nguyên. |
| `app/cad-dich-app.ps1` | sửa | Hai tab "Dịch ghi chú" / "Từ mới từ bản vẽ". Nút "Thêm từ...". Bấm dòng xám để thêm. Nút "Cập nhật hệ thống", "Bỏ qua dòng đang chọn", "Quét lại". Nạp nóng từ điển. Báo "Chế độ từ điển Offline". |
| `app/core.ps1` | sửa | Hàm mới: `Read-CadScan`, `ConvertFrom-CadScan`, `Get-CadScanRuns`, `Get-CadScanCandidates`, `Read-CadQueue`, `Add-CadQueue`, `Add-CadOverlay`, `Find-CadNode`, `Invoke-CadAddTerms`, `Read/Add-CadIgnore`, `Get-CadHanText`. Cấu hình mới: `ScanPath`, `TermsPath`, `QueuePath`, `IgnorePath`, `NodePath`. |
| `app/test-gia-lap.ps1` | sửa | Thêm kiểm quét từ mới, nạp đè vào bộ nhớ, `add-terms.mjs` chạy thật trên bản sao tạm, giả lập `DQ`. |
| `app/test-vectors.json` | sinh lại | Đáp án do Node sinh, kèm từ điển thu nhỏ để kết quả không đổi khi người dùng đã thêm từ. |
| `add-terms.mjs` | mới | Đọc hàng chờ, chuẩn hóa pinyin (`gao1 cheng2` → `gāo chéng`), sinh zhuyin, ghi `cad-terms-tc.json`, build lại `dict-tc-offline.json`, in 1 dòng JSON kết quả. |
| `build-dict.mjs` | sửa | Chạy được trên Windows (điều kiện chạy chính cũ không bao giờ đúng trên Windows). `pinyin-pro` thành không bắt buộc. Không có `src/data/bothu.json` thì lấy bộ thủ từ từ điển cũ. Chấp nhận `confidence: "user"`. |
| `lib/scan.mjs`, `lib/pinyin-input.mjs`, `lib/mini-lisp.mjs`, `lib/sample-scan.mjs` | mới | Bản gốc của thuật toán quét, chuẩn hóa pinyin, trình thông dịch AutoLISP để kiểm, bản vẽ giả lập. |
| `test-flow.mjs` | mới | Giả lập trọn luồng DQ → từ mới → hàng chờ → `add-terms.mjs` → nạp lại. |
| `test-lsp.mjs`, `test-app.mjs` | sửa | Kiểm thêm các hàm của `DQ`, sinh bộ ca mới. |
| `data/cad-terms-tc.json` | sửa | Chỉ sửa `_meta`: thêm mô tả `confidence: "user"`. Chưa thêm từ nào. |
| `.gitattributes` | mới | Giữ LF cho `.json`/`.mjs`/`.md` khi clone trên Windows. |
| `HUONG-DAN-CAD.md` | sửa | Mục 3 mới (quét và thêm nghĩa), cấu hình `NodePath`, `*cd-scan*`, giao ước file quét và hàng chờ. |
| `/.gitignore` (gốc repo) | sửa | Bỏ qua `data/cad-terms-queue.json`, `data/*.tmp`, `config.json`. |

Các file trợ lý tự tạo trên máy Windows: `data\cad-terms-queue.json` (hàng chờ, không đưa lên git), `data\scan-ignore.txt` (cụm bỏ qua), `data\saved-cad-words.json` (sổ ôn tập), `%TEMP%\cad_scan_new.txt`, `%TEMP%\cad-dich-app.log`.

## 3. Việc Claude bên Windows cần làm

### Bước 1: kiểm môi trường

Chạy trong PowerShell, chép kết quả lại để báo người dùng:

```powershell
$PSVersionTable.PSVersion                    # cần 5.1
node --version                               # nên từ v20 trở lên (add-terms.mjs cần tối thiểu v18.3)
$env:TEMP                                    # thư mục file quét của DQ
Test-Path C:\Temp; Test-Path C:\CadDich      # DC dùng C:\Temp; C:\CadDich là chỗ cài mặc định
'x' | Set-Content "$env:TEMP\cad-ghi-thu.txt"; Remove-Item "$env:TEMP\cad-ghi-thu.txt"   # ghi được vào TEMP
git config core.autocrlf
Get-Process powershell -ErrorAction SilentlyContinue | Select-Object Id, StartTime   # trợ lý cũ đang chạy?
Get-Content C:\Temp\cad_dich_app.pid -ErrorAction SilentlyContinue
```

- **Không có `node`:** báo người dùng. Cách không cần quyền admin: tải bản zip Windows x64 của Node.js LTS từ nodejs.org, giải nén vào thư mục người dùng, rồi ghi `"NodePath": "...\\node.exe"` vào `tools\cad-assistant\config.json`. Không có Node thì trợ lý vẫn chạy và từ mới vẫn tra được, nhưng chỉ nằm ở hàng chờ.
- **`pinyin-pro`** (để tự điền pinyin khi người dùng bỏ trống): chạy `npm install` ở gốc repo nếu mạng công ty cho phép. Không có cũng được, khi đó người dùng gõ pinyin số (`gao1 cheng2`) hoặc để trống pinyin.
- **Không ghi được vào `C:\Temp`:** lệnh `DC` và file PID dùng chỗ này. Popup trong ảnh đã chạy nên có lẽ ghi được. Nếu không ghi được thì đặt `*cd-dir*`, `*cd-input*`, `*cd-pid*` trong `acaddoc.lsp`, và `InputPath`, `PidPath` trong `config.json`, cùng trỏ vào thư mục `%TEMP%`.

### Bước 2: xác định trợ lý chạy từ đâu

- Nếu đang dùng bản chép `C:\CadDich`: hỏi người dùng muốn (a) chuyển sang chạy thẳng từ bản clone repo (nên dùng, vì từ mới vào thẳng git), hay (b) giữ `C:\CadDich` và chép đè bản mới vào.
  - Trước khi đổi hay chép đè, **sao lưu `C:\CadDich\data\saved-cad-words.json`** nếu có (sổ ôn tập của người dùng). Với (a), chép file đó sang `tools\cad-assistant\data\`. Không xóa `C:\CadDich` khi chưa hỏi.
  - Với (a), sửa `*cd-app*` (bước 4) và shortcut `shell:startup` sang `...\tools\cad-assistant\start-assistant.bat`.
- Thoát trợ lý cũ: chuột phải biểu tượng 譯 dưới khay, chọn **Thoát**. Nếu không thấy biểu tượng thì dừng tiến trình có PID trong `C:\Temp\cad_dich_app.pid`. Phải thoát trợ lý cũ thì bản mới mới chạy được, vì chỉ cho chạy 1 bản.

### Bước 3: chạy kiểm thử

Từ gốc repo:

```powershell
node --no-warnings tools/cad-assistant/test-lsp.mjs
node --no-warnings tools/cad-assistant/test-lookup.mjs
node --no-warnings tools/cad-assistant/test-app.mjs
node --no-warnings tools/cad-assistant/test-flow.mjs
node --no-warnings tools/cad-assistant/build-dict.mjs; git status --short tools/cad-assistant/data   # không được có thay đổi
```

Sau đó `tools\cad-assistant\test-gia-lap.bat -NoFlow`. Mọi dòng phải `ĐẠT`. Mục 8 của file này chạy `add-terms.mjs` thật trên bản sao trong `%TEMP%`, không đụng file thật. Cuối cùng chạy `test-gia-lap.bat` không tham số:

- popup bật 3 lần với các cụm in trong cửa sổ đen;
- rồi chuyển sang tab "Từ mới từ bản vẽ" với `牆底部高程 (3 lần)` đứng đầu.

Trên máy Mac (macOS, Node 26) tất cả script Node ở trên đều đạt. PowerShell và AutoCAD chưa chạy thử lần nào với bản này.

### Bước 4: nạp lại `cad-dich.lsp` trong AutoCAD

Hướng dẫn người dùng làm:

1. Nếu trợ lý chạy từ bản clone repo: thêm vào `acaddoc.lsp` (hoặc gõ ở dòng lệnh trước khi nạp) dòng sau, sửa đúng đường dẫn:
   `(setq *cd-app* "D:\\hsk16\\tools\\cad-assistant\\start-assistant.bat")`
2. Gõ `APPLOAD`, chọn `cad-dich.lsp` **bản mới**, bấm **Load**. Nếu file nằm trong Startup Suite thì sửa đường dẫn ở đó cho trỏ đúng bản mới. Dòng lệnh phải hiện "... DQ (hoac CADQUET) de quet tu moi ca ban ve."
3. Gõ `(princ *cd-scan*)`: phải ra `C:\Users\<tên>\AppData\Local\Temp\cad_scan_new.txt`, trùng `$env:TEMP` ở bước 1.

### Bước 5: thử thật trên bản vẽ

1. Mở bản vẽ trong ảnh (có `牆底部高程+536.5`). Gõ `DQ`, bấm Enter (quét cả bản vẽ). Dòng lệnh báo số đối tượng, số chuỗi, "Da ghi: ...". Trợ lý chuyển sang tab **Từ mới từ bản vẽ**, cụm lặp nhiều nhất đứng đầu.
2. **Nghĩa phải do người dùng gõ.** Claude không tự điền nghĩa vào dữ liệu thật (quy tắc 11 trong `CLAUDE.md`). Ví dụ người dùng sửa cột Chữ `牆底部高程` thành `高程`, gõ pinyin `gao1 cheng2` và nghĩa, thêm dòng `牆底部`, rồi bấm **Cập nhật hệ thống**.
3. Dòng trạng thái báo "Cập nhật từ điển: thêm 高程, 牆底部. Từ điển có ... mục."; `git diff tools/cad-assistant/data/cad-terms-tc.json` phải chỉ có thêm dòng mới với `"confidence": "user"`.
4. Không tắt trợ lý, gõ `DC` chọn lại `牆底部高程+536.5`: bảng phải ra `牆底部` và `高程` có nghĩa, kèm "(tự thêm)".
5. Thử nhanh trên tab Dịch ghi chú: bôi đen 1 đoạn chữ ở ô trên, bấm **Thêm từ...**; bấm 1 dòng xám.
6. Thử `DQ` với vùng chọn nhỏ, với bản vẽ có block và MULTILEADER (phần đọc MULTILEADER mã 304 và chữ trong block chưa được kiểm trên AutoCAD thật).
7. Nếu được, thử `LISPSYS` = 0 (cần khởi động lại AutoCAD): file quét sẽ có `\U+XXXX`, trợ lý phải tự giải mã.

### Bước 6: đưa từ mới về repo

Hỏi người dùng trước khi push (quy tắc 5 trong `CLAUDE.md`). Commit `tools/cad-assistant/data/cad-terms-tc.json` cùng `dict-tc-offline.json`. Không commit `cad-terms-queue.json`, `config.json`.

Nếu `git pull` báo xung đột ở 2 file này: sửa xung đột trong `cad-terms-tc.json` (giữ dòng của cả hai bên), rồi chạy `node --no-warnings tools/cad-assistant/build-dict.mjs` để sinh lại `dict-tc-offline.json`. Không sửa tay file từ điển sinh ra.

### Bước 7 (tùy chọn): dịch cả câu bằng DeepSeek

Bản này thêm cách dịch cả câu qua API DeepSeek. **Mặc định vẫn tắt**, trợ lý vẫn offline như trước.

- Chỉ bật khi người dùng tự yêu cầu và xác nhận công ty cho phép gửi chữ ghi chú lên Internet. Dữ liệu gửi đi gồm chữ của ghi chú đang dịch và bảng thuật ngữ đã tra, không gửi file bản vẽ hay file quét `DQ`.
- Người dùng tự gõ API key: `setx DEEPSEEK_API_KEY "sk-..."` trong `cmd`. **Không hỏi, không đọc, không in, không commit khóa.** Không chạy lệnh nào in giá trị biến này ra màn hình.
- Ghi `{ "AiProvider": "deepseek" }` vào `config.json` (cạnh `start-assistant.bat`; file này đã nằm trong `.gitignore`). Thoát trợ lý rồi mở lại.
- Kiểm: popup có nút "Dịch cả câu (DeepSeek)". Bấm nút thì ô bản dịch có chữ, dòng trạng thái ghi model và số token. Nếu báo "Không kết nối được DeepSeek": thử `curl -I https://api.deepseek.com` để xem mạng công ty có chặn không.
- Các bước người dùng làm và bảng thông báo lỗi ở `HUONG-DAN-CAD.md` mục 4, cách B.

### Bước 8: dịch ở mọi ứng dụng và thư viện bản dịch

Trợ lý không chỉ dùng trong AutoCAD nữa.

- **Bôi chọn chữ** ở ứng dụng bất kỳ là dịch. Trợ lý xem nút chuột trái mỗi 0,2 giây, nhả chuột sau khi kéo thì hỏi chữ đang chọn qua UI Automation ở luồng nền. Không gửi phím, không đụng Clipboard. AutoCAD (`acad`) bị bỏ qua.
- **Popup không lấy mất con trỏ** khi bật do bôi chọn hoặc `Ctrl+C`: hiện lên rồi trả con trỏ về cửa sổ trước đó. Lệnh `DC` vẫn đưa popup lên trước như cũ.
- **Thư viện bản dịch** `data\translation-memory.json`: câu AI đã dịch được lưu, gặp lại thì lấy ngay. Nút mới **Lưu bản dịch** lưu bản sửa tay. File này trong `.gitignore`, không commit.
- Cần `Add-Type` (biên dịch vài hàm `user32.dll`). Nếu máy công ty chặn (PowerShell ở chế độ ConstrainedLanguage) thì log có dòng `Add-Type: ...`: mục **Dịch khi bôi chọn chữ** bị mờ, popup quay về lấy con trỏ như cũ, phần còn lại vẫn chạy.

Kiểm trên máy thật, ghi lại kết quả từng ứng dụng để báo về:

1. `test-gia-lap.bat`: phần 7c (thư viện bản dịch) phải đạt.
2. Mở Notepad, gõ hoặc dán `鋁板厚度3mm，氟碳烤漆`, kéo chuột bôi chọn: popup phải bật mà con trỏ vẫn ở Notepad (gõ tiếp được ngay).
3. Lặp lại ở Word, Edge, Chrome, Outlook, trình xem PDF đang dùng. Ứng dụng nào không bật popup khi bôi chọn thì thử `Ctrl+C`.
4. Kéo chọn đối tượng trong AutoCAD: không được bật popup.
5. Có DeepSeek: dịch một câu, đóng popup, bôi chọn lại đúng câu đó: dòng trạng thái phải ghi "Bản dịch lấy từ thư viện" và không tốn token.

### Bước 9 (tùy chọn): đồng bộ thư viện bản dịch qua Google Drive

Chỉ làm khi người dùng muốn và máy cài được Google Drive for desktop.

1. `test-gia-lap.bat`: phần 7d (gộp file nhiều máy) phải đạt.
2. Người dùng cài Google Drive for desktop, đăng nhập, tạo thư mục `TroLyDich`. Kiểm đường dẫn bằng `dir "G:\My Drive\TroLyDich"` (giao diện tiếng Việt có thể là `G:\Drive của tôi`).
3. Thêm `"TmSyncDir": "G:\\My Drive\\TroLyDich"` vào `config.json` (giữ các mục đang có). Thoát rồi mở lại trợ lý.
4. `%TEMP%\cad-dich-app.log` phải có dòng `TM: đồng bộ qua ..., máy này ghi ...translation-memory-<tên máy>.json`.
5. Dịch một câu mới: trong thư mục Drive phải xuất hiện `translation-memory-<tên máy>.json`.
6. Báo về: đường dẫn thật của thư mục Drive và tên file máy này ghi.

### Bước 10: lỗi "bấm từ để thêm nghĩa thì mất luôn biểu tượng" (báo ngày 2026-11-30)

`DC` xong, bấm từ trong bảng để thêm nghĩa thì cả trợ lý tắt, mất biểu tượng 譯. **Trên Mac không chạy được WinForms nên chưa xác nhận bản sửa có hết lỗi.**

Đã sửa:

- Bỏ hộp modal (`ShowDialog`). Nghĩa được nhập trong khung ẩn/hiện ở cuối popup. Ứng dụng không còn vòng lặp sự kiện lồng (`test-app.mjs` kiểm việc này).
- Bấm dòng xám, nút Lưu, Hủy, phím Enter/Esc chỉ ghi yêu cầu; nhịp đồng hồ mới thực hiện. Nhịp chen giữa nhịp khác bị bỏ qua.
- Đang gõ dở thì ghi chú mới, Clipboard, Node.js, AI không làm mất chữ đã gõ. Có `DC` mới thì báo; lưu hoặc hủy xong ghi chú đó tự hiện. Lưu bị lỗi thì khung vẫn mở.
- Lỗi giao diện được ghi nhật ký. Trợ lý chết bất thường thì `run-assistant.ps1` mở lại, tối đa 3 lần trong 10 phút; chọn **Thoát** thì không mở lại.

**Cách thử.** Claude trên máy này không có shell: người dùng bấm đúp các file `.bat`, Claude đọc kết quả trong `tools\cad-assistant\test-results\` (UTF-8, không đưa lên git). Màn hình chỉ in chữ không dấu, chữ Hán thành `?`. Không phải gõ gì; chạy xong bấm phím bất kỳ để đóng. Không ghi được vào thư mục đó thì kết quả nằm ở `%TEMP%`, dòng `Ket qua day du` in đường dẫn.

| Thứ tự | Người dùng bấm đúp | Claude đọc | Phải thấy |
|---|---|---|---|
| 1 | `lay-log.bat` (trước khi thử bản mới) | `lay-log.txt` | Nhật ký và sự kiện Windows của lần lỗi. Chỉ đọc, không lấy API key. Có chữ trong bản vẽ nên không gửi ra ngoài. |
| 2 | `test-them-tu.bat` | `test-them-tu.txt` | `Tất cả phép kiểm đạt.` Cửa sổ dịch tự thao tác khoảng 1 phút trên bản chép tạm, không đụng dữ liệu thật; trong lúc đó không bấm chuột, không gõ phím. Dòng `LỖI giao diện: lỗi cố ý của ca kiểm thử` trong phần nhật ký là ca đối chứng. |
| 3 | `test-gia-lap.bat` | `test-gia-lap.txt` | Không có dòng `TRƯỢT`. Phần 7e kiểm khung thêm từ. |

`test-them-tu.bat` gọi thẳng sự kiện của bảng, không phải cú bấm chuột thật, nên phải **thử tay** thêm:

1. Thoát trợ lý ở khay, bấm đúp `start-assistant.bat`.
2. Trong AutoCAD gõ `DC`, chọn ghi chú có từ chưa có nghĩa. (Nếu `DC` không ghi được file vì lỗi ADODB thì copy ghi chú bằng `Ctrl+C`; lỗi đó xử lý ở lần khác.)
3. Bấm dòng xám: sau khoảng nửa giây khung nhập hiện ở cuối popup. Làm lần lượt: bấm một lần, bấm đúp, **Hủy**, `Esc`, bấm nhiều dòng liên tiếp. Biểu tượng 譯 phải còn.
4. Nghĩa thật do người dùng gõ, Claude không tự đặt. Lưu vài từ liên tiếp.
5. Đang gõ dở thì chạy `DC` ghi chú khác: chữ đã gõ phải còn.

Nếu vẫn chết: bấm đúp `lay-log.bat` và báo phần cuối nhật ký. `TRỢ LÝ CHẾT BẤT THƯỜNG, mã thoát`: `0xC0000005` truy cập bộ nhớ sai, `0xC00000FD` tràn stack, `0xE0434352` lỗi .NET. Dòng `Thêm từ: ...` cuối cùng là bước đang làm. Nghi phần mềm bảo mật thì thử `"WatchSelection": false` trong `config.json`; **không** tắt phần mềm bảo mật, không thêm ngoại lệ, báo người dùng hỏi IT.

Chạy từ bản chép `C:\CadDich` thì chép lại `app` và các file `.bat`, giữ nguyên `data` và `config.json`.

## 4. Khi có lỗi: cần báo lại cho máy Mac

- Toàn bộ cửa sổ đen của `test-gia-lap.bat` (dòng `TRƯỢT`).
- `start-assistant.bat debug`: lỗi PowerShell nếu trợ lý không lên.
- `%TEMP%\cad-dich-app.log`: có dòng `add-terms: {...}` cho mỗi lần cập nhật từ điển.
- Dòng lệnh AutoCAD sau khi gõ `DQ` và nội dung `%TEMP%\cad_scan_new.txt` (mở bằng Notepad).
- Nếu trợ lý báo "Máy chưa có Node.js": kết quả `where node` và nội dung `config.json`.
- Lỗi DeepSeek: dòng `AI (...)` trong `%TEMP%\cad-dich-app.log` (không có khóa trong log) và dòng trạng thái trên popup. Gửi `config.json` thì xóa dòng `DeepSeekApiKey` trước.

## 5. Ghi chú kỹ thuật cho người sửa tiếp

- **Thế nào là "từ mới":** chuỗi chữ Hán không được từ điển phủ. Được phủ nghĩa là khớp một mục dài từ 2 chữ trở lên, hoặc một thuật ngữ CAD. Chữ đơn chỉ khớp bộ thủ vẫn tính là chưa phủ. Các chữ chưa phủ liền nhau gộp thành một cụm. Bản gốc ở `lib/scan.mjs`; `core.ps1` làm y hệt và được so bằng `test-vectors.json`.
- **Nạp nóng:**
  - Từ mới được nạp đè vào từ điển trong RAM (`Add-CadOverlay`) và ghi vào hàng chờ.
  - Sau đó trợ lý chạy `node add-terms.mjs` ở luồng nền. Xong việc, nó nạp lại `dict-tc-offline.json` cùng phần còn lại của hàng chờ.
  - Trong lúc Node đang chạy, từ mới chờ trong bộ nhớ (`App.Pending`) để không ghi chồng lên hàng chờ.
- **Từ người dùng thêm:**
  - Có `"confidence": "user"` và `"added"`. Pinyin lấy tự động thì có thêm `"autoPinyin": true` và `note`, và hiện "(cần kiểm)".
  - Từ trùng thuật ngữ chuẩn bị bỏ qua. Từ người dùng thêm trước đó thì được sửa tại chỗ.
- **Từ điển phồn thể nền** trong `data/sources/` mà yêu cầu nhắc tới: hiện chưa có thư mục này. Từ điển chỉ gồm 64 thuật ngữ CAD và dữ liệu bộ thủ của `/bothu`.
- **DeepSeek:** `core.ps1` dựng thân yêu cầu (`New-CadDeepSeekBody`: `deepseek-flash`, `thinking: {type: "disabled"}`), đọc trả lời (`ConvertFrom-CadDeepSeekReply`: `choices[0].message.content`, `usage.total_tokens`) và phân loại mã lỗi (`Get-CadAiErrorKind`: 401 khóa sai, 402 hết tiền, 429/503 quá tải, 0 mất mạng). Luồng nền trong `cad-dich-app.ps1` chỉ gửi HTTP, bật TLS 1.2, dùng proxy hệ thống, gửi khóa ở header `Authorization: Bearer`. Khóa lấy theo thứ tự: `$env:DEEPSEEK_API_KEY`, biến môi trường người dùng, `config.json`.
- **Bôi chọn:** `Test-Selection` (nhịp 200 ms, `GetAsyncKeyState`, kéo từ 8 điểm ảnh) và `Test-SelJob` (UI Automation `TextPattern.GetSelection` trên phần tử đang focus, đi lên tối đa 6 cấp cha; quá 3 giây thì bỏ luồng). Chữ giống lần trước (`App.LastSel`) không bật lại. **Thư viện bản dịch:** `Get-CadTmKey` (NFKC, gộp khoảng trắng), `Import/Find/Set/Save-CadTm` trong `core.ps1`; file hỏng thì cất bản `.bad-<giờ>` rồi bắt đầu trống.
- **Đồng bộ thư viện:** `Get-CadTmFiles` (máy này ghi `translation-memory-<COMPUTERNAME>.json` trong `TmSyncDir`, đọc mọi `translation-memory-*.json` ở đó cộng `TmPath` cũ; ghép đường dẫn bằng `[IO.Path]::Combine` vì `Join-Path` của PowerShell 5.1 lỗi khi chưa có ổ `G:`), `Merge-CadTmItem` (sửa tay thắng AI, cùng loại thì `at` lớn hơn thắng), `Sync-Tm` trong app (5 giây/lần, so `Get-CadTmStamp`). Ghi vào Drive lỗi thì lưu tạm vào `TmPath`.
- **Bản macOS** ở `mac/` (Swift), không liên quan máy Windows. Nó dùng chung định dạng thư viện bản dịch: file `translation-memory-<tên máy>.json` của Mac trong thư mục Google Drive là bình thường, bản Windows đọc gộp được.
- Sau khi sửa `cad-dich.lsp` phải chạy `test-lsp.mjs`. Sau khi sửa `core.ps1`, `lib/scan.mjs` hoặc từ điển phải chạy `test-app.mjs --write` rồi commit `app/test-vectors.json`.
