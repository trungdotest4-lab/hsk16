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

## 4. Khi có lỗi: cần báo lại cho máy Mac

- Toàn bộ cửa sổ đen của `test-gia-lap.bat` (dòng `TRƯỢT`).
- `start-assistant.bat debug`: lỗi PowerShell nếu trợ lý không lên.
- `%TEMP%\cad-dich-app.log`: có dòng `add-terms: {...}` cho mỗi lần cập nhật từ điển.
- Dòng lệnh AutoCAD sau khi gõ `DQ` và nội dung `%TEMP%\cad_scan_new.txt` (mở bằng Notepad).
- Nếu trợ lý báo "Máy chưa có Node.js": kết quả `where node` và nội dung `config.json`.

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
- Sau khi sửa `cad-dich.lsp` phải chạy `test-lsp.mjs`. Sau khi sửa `core.ps1`, `lib/scan.mjs` hoặc từ điển phải chạy `test-app.mjs --write` rồi commit `app/test-vectors.json`.
