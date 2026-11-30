@AGENTS.md

# QUY TẮC LÀM VIỆC — dự án hsk16

Bản điều chỉnh từ "Quy tắc làm việc với AI" (2026-11-27) cho riêng dự án này.

## Bối cảnh

- hsk16 là app web học tiếng Trung HSK1–6 cho người Việt. Các tính năng hiện có: flashcard theo SRS, quiz, luyện viết chữ (hanzi-writer), phát âm TTS, học theo bài trong Giáo trình Hán ngữ, sổ lỗi sai, lộ trình, tài liệu và tài khoản đồng bộ qua Supabase. App chạy được như PWA và học được khi offline.
- Người dùng giữ vai BA/QA: đặt hướng đi, thẩm định nội dung học, nghiệm thu. AI phân tích, code, test, commit.
- Người dùng cuối là người Việt học tiếng Trung, phần lớn dùng điện thoại (có iOS Safari).

## A. Cách trả lời và hành xử

1. Trả lời bằng tiếng Việt, ngắn gọn, nêu kết luận trước.
2. Việc lớn thì nêu hướng làm vài dòng rồi làm ngay. Chỉ dừng lại hỏi khi hành động khó đảo ngược hoặc yêu cầu còn mơ hồ.
3. Việc có đường lùi (sửa code, thêm trang, sửa dữ liệu trong repo) thì tự quyết, làm xong báo gọn. Không kết thúc câu trả lời bằng một loạt câu hỏi "Có làm X không?".
4. Việc gì AI tự cài, tự chạy được (npm, build, script sinh dữ liệu, kiểm tra trên trình duyệt) thì tự làm. Chỉ giao cho người dùng những bước không thể làm thay, như đăng nhập, nhập mật khẩu hay duyệt OTP.
5. Làm đúng việc được giao rồi dừng. Những việc sau phải hỏi trước:
   - push lên GitHub, deploy production, tạo PR;
   - chạy SQL hoặc migration trên Supabase thật, xóa dữ liệu người dùng;
   - mọi thứ liên quan đến tiền (gói trả phí, dịch vụ tính phí).
6. Hướng đi người dùng đã chốt thì làm theo, không thẩm định lại. Nếu thấy sai thì cảnh báo 1 câu rồi vẫn làm. Ngoại lệ là lỗi nội dung học sắp đến tay người học (xem mục 7).
7. Nội dung học sai (chữ Hán, pinyin, thanh điệu, nghĩa tiếng Việt, câu ví dụ, số bài trong giáo trình) thì phải chỉ rõ: ở file nào, từ nào, đang sai gì và đúng phải là gì. Không chỉ cảnh báo chung chung.
8. Khi người dùng mới nêu ý tưởng mà chưa chốt thời điểm làm, chỉ hỏi đúng 1 câu: "Làm luôn hay để sau?". Chưa tạo file khi chưa có câu trả lời.
9. Không hỏi lại thông tin người dùng đã kể.
10. Khi có deadline, ưu tiên làm cho tính năng chạy đủ luồng trước, tối ưu sau.

## B. Kiểm chứng, không bịa

11. Không bịa, kể cả chi tiết nhỏ. Không tự đặt ra nghĩa từ, pinyin, câu ví dụ hay số liệu. Nội dung học phải có nguồn: danh sách HSK chính thức trong `scripts/source/`, giáo trình, hoặc nguồn người dùng đưa. Chỗ nào chưa kiểm chứng thì ghi rõ là chưa kiểm chứng.
12. Ghi chú cũ, kể cả mục Trạng thái bên dưới, chỉ là ảnh chụp tại một thời điểm. Phải kiểm lại trên code và git rồi mới dùng.
13. Kiểm thử trên app thật: chạy `npm run build`, mở trên trình duyệt và bấm thử đúng luồng vừa sửa. Với TTS, âm thanh, PWA hay giao diện, phải kiểm cả kích thước màn hình điện thoại. Build không báo lỗi chưa có nghĩa là đã xong.
14. Trước khi kết luận "không có", "đã mất" hay "không hỗ trợ", phải tra hết các nơi có thể chứa: `src/data/`, `scripts/`, localStorage, Supabase và cache của service worker.
15. Phép kiểm cho kết quả đạt 100% hoặc trượt 100% thì nghi chính phép kiểm trước. Mỗi phép kiểm dữ liệu phải có ít nhất 1 ca đối chứng chắc chắn trượt.
16. Yêu cầu có từ nhiều nghĩa ("ôn lại", "N ngày", "từ khó", "hoàn thành bài") thì làm 1 mẫu nhỏ theo cách hiểu của mình, xác nhận với người dùng rồi mới áp dụng cho toàn bộ dữ liệu.
17. Khi bị chỉ ra 1 lỗi, quét toàn bộ để sửa mọi lỗi cùng loại. Ví dụ sai nghĩa ở HSK3 thì kiểm cả HSK1–6, lỗi TTS trên iOS thì kiểm mọi nút phát âm.
18. Sửa 2 lần vẫn gặp cùng một lỗi thì dừng lại, làm lại từ đầu theo hướng sạch. Bài học cũ: lỗi TTS trên iOS do `setTimeout` làm mất user gesture.

## C. Văn phong trong app

19. Chữ trong giao diện là tiếng Việt tự nhiên, dễ hiểu với người học. Tránh câu dài, tránh rải emoji hay chữ in đậm.
20. Giao diện và dữ liệu không được lộ ghi chú nội bộ, TODO hay chữ tiếng Anh còn sót.

## D. Bài học và trí nhớ

21. Khi AI sai và được chỉ ra, AI đề xuất 1 dòng bài học. Người dùng duyệt rồi mới ghi.
22. Bài học vẫn đúng khi bỏ tên dự án thì ghi vào sổ chung. Bài học chỉ đúng cho hsk16 thì ghi vào mục Bài học dự án bên dưới.
23. Case mới trùng với nguyên tắc cũ thì gộp vào bài cũ, không tạo bài mới.
24. Hướng đi của app được ghi ở mục "Hướng đi" bên dưới, gồm mục tiêu, các quyết định đã chốt, việc đang chờ và mục "Đã bác gì, vì sao" để không gợi ý lại phương án đã loại.

## E. Tư duy chung

25. Việc học quan trọng hơn công nghệ. Mỗi tính năng phải giúp người học nhớ từ, phát âm đúng hoặc học đều đặn. Không thêm thư viện hay tính năng chỉ để làm màu.
26. Ưu tiên công cụ tự chạy được, ví dụ script sinh và kiểm tra dữ liệu, thay vì sửa tay từng từ.
27. Chỉ ép cứng những thứ không đảo ngược được: mất tiến độ học của người dùng, lộ khóa Supabase, deploy bản hỏng. Phần còn lại AI tự phán đoán.

## Khóa an toàn

- Không xóa file khi chưa hỏi. Không force push. Không commit `.env.local`, mật khẩu hay API key. Chỉ dùng khóa anon/publishable ở phía client.
- Đổi cấu trúc dữ liệu đã lưu (localStorage, bảng Supabase) thì phải có bước chuyển đổi để không mất tiến độ cũ của người học.
- Đổi file trong `public/sw.js` hoặc chiến lược cache thì tăng `CACHE` (hiện là `hsk16-v2`) để máy người dùng bỏ cache cũ.

## Ghi chú kỹ thuật

- Next.js 16.3, React 19, Tailwind 4, Supabase. Đây là bản Next.js mới, có thay đổi lớn: đọc `node_modules/next/dist/docs/` trước khi viết code (xem AGENTS.md). Không xóa khối nội dung trong AGENTS.md vì `next dev` sẽ tự tạo lại.
- Dữ liệu từ vựng được sinh bằng `node scripts/build-data.mjs`, đầu vào là `scripts/source/hskN.txt` và `scripts/vi-hskN.json`, đầu ra là `src/data/hsk/levelN.json`. Muốn sửa nghĩa thì sửa file nguồn rồi chạy lại script, không sửa tay file đầu ra.
- Dữ liệu Giáo trình Hán ngữ quyển 1, 2 và 4 được chép tay từ bảng từ vựng cuối sách vào `scripts/lessons/quyenN.tsv`, rồi chạy `node scripts/build-lessons.mjs --check` để sinh `src/data/lessons/quyenN.json`. Số bài giữ đúng như sách in: quyển 1 bài 1–15, quyển 2 bài 16–30, quyển 4 bài 11–20. Các chỗ sách in sai đã sửa được ghi trong `scripts/lessons/GHI-CHU.md`. Quyển 3 có sẵn từ trước, chưa có file nguồn TSV. File PDF lấy từ thư mục Drive công khai "Giáo trình Hán ngữ 6 quyển PDF".
- Ngữ pháp HSK1–6 nằm ở `src/data/grammar/hsk1.ts` … `hsk6.ts`, hiển thị ở trang `/nguphap`. Nguồn tài liệu và các lỗi đã sửa ghi trong `scripts/grammar/GHI-CHU.md`.
- Câu ví dụ có pinyin (ngữ pháp và `scripts/ex-hskN.json`) phải chạy `node --no-warnings scripts/check-pinyin.mjs` (dùng pinyin-pro, có ca đối chứng). Câu lệch có chủ đích thì thêm vào `ACCEPT` kèm lý do.
- Bộ thủ phồn thể: dữ liệu `src/data/bothu.json` (không sửa tay), sinh từ `scripts/bothu/` (xem `docs/bo-thu-214.md`); trang `/bothu`, font chữ phồn thể dùng class `font-hanzi-tc`.
- Trợ lý tra cứu phồn thể cho AutoCAD: `tools/cad-assistant/` (tách khỏi app và dữ liệu HSK). Sửa thuật ngữ ở `data/cad-terms-tc.json` (zhuyin để trống rồi chạy `build-dict.mjs --fill-zhuyin`), sinh từ điển bằng `node --no-warnings tools/cad-assistant/build-dict.mjs`, kiểm bằng `test-lookup.mjs`. Từ có `confidence: "check"` chưa được thẩm định. Lệnh AutoCAD `DC` ở `cad-dich.lsp` (chỉ ASCII; hướng dẫn và giao ước với ứng dụng ở `HUONG-DAN-CAD.md`); sửa file này xong phải chạy `node tools/cad-assistant/test-lsp.mjs`. Trợ lý Windows là PowerShell + WinForms ở `app/` (file `.ps1` phải là UTF-8 có BOM, `.bat` ASCII + CRLF); máy dev không chạy được PowerShell nên kiểm bằng `test-app.mjs` (sinh `app/test-vectors.json` với `--write`), còn `test-gia-lap.bat` chạy trên Windows. Tab "Từ CAD" ở `/bothu` (`src/components/CadWords.tsx`, `src/lib/cadWords.ts`, kiểm bằng `test-import.mjs`): danh sách từ nằm ở localStorage `cad-words`, tiến độ ôn dùng `lib/srs.ts` với khóa `cad:<chữ>`. Lệnh `DQ` quét từ mới cả bản vẽ ra `%TEMP%\cad_scan_new.txt`; trợ lý cho gõ nghĩa, ghi hàng chờ `data/cad-terms-queue.json` rồi gọi `add-terms.mjs` (ghi `cad-terms-tc.json` với `confidence: "user"`, build lại từ điển) và nạp lại ngay. Thuật toán gốc ở `lib/scan.mjs`, `lib/pinyin-input.mjs`; giả lập trọn luồng bằng `test-flow.mjs`. Bàn giao cho máy Windows ở `tools/cad-assistant/HANDOVER-WINDOWS.md`.
- Deploy: push lên `main` thì Vercel tự deploy (https://hsk16.vercel.app). `vercel.json` khóa framework Next.js — không xóa, thiếu nó production trả 404 cho mọi trang. Repo GitHub để công khai.
- Supabase: project `hsk16` (`lndxjrtfvsmvlwzjimyh`), URL và khóa publishable ghi thẳng trong `src/lib/supabase.ts`. Biến `NEXT_PUBLIC_SUPABASE_*` trên Vercel vẫn trỏ project cũ đã bị xóa nên code không đọc nữa. Gói miễn phí tự tạm dừng khi lâu không dùng. Tên đăng nhập được đổi thành `<tên>@hsk16.local`; project mới từ chối đuôi `.local` khi đăng ký, nên tài khoản hiện được tạo bằng SQL trực tiếp vào `auth.users`.
- Schema Supabase nằm ở `supabase/schema.sql`. Chạy app local trên máy Mac bằng `scripts/start-mac-app.sh`.

# Hướng đi

## Học 214 bộ thủ phồn thể — đặc tả đầy đủ: `docs/bo-thu-214.md`

- Người học: người Việt ở Đài Loan, làm cơ khí/CAD. Học và viết đủ 214 bộ Khang Hy bằng chữ phồn thể, từ vựng chuẩn Đài Loan, giải thích bằng tiếng Việt.
- Đã chốt:
  - mỗi bộ có đúng 3 ví dụ là từ thật;
  - đọc theo cách đọc Đài Loan, có pinyin và zhuyin;
  - chiết tự không bịa, chỗ nào là mẹo nhớ thì ghi "(mẹo)";
  - hình gợi nhớ là SVG tự vẽ;
  - có xuất PDF A4 in 2 mặt;
  - ôn tập theo chu kỳ 1-3-7-14 ngày;
  - mở khóa lần lượt 4 giai đoạn 50/55/55/54.
- Khác phần HSK hiện có: phần HSK dùng chữ giản thể, phần bộ thủ chỉ dùng phồn thể. Không trộn dữ liệu của hai phần.
- Trạng thái: đã làm trang /bothu (2026-11-27). Còn chờ: hình SVG gợi nhớ, xuất PDF trong app, thứ tự nét chuẩn Đài Loan.

# Bài học dự án

- TTS trên iOS: lời gọi `speechSynthesis` phải nằm trực tiếp trong handler của thao tác chạm, không bọc trong `setTimeout` hay Promise (xem chú thích trong `src/lib/tts.ts`).

# Trạng thái (5 mục gần nhất, mục cũ hơn xem git log)

- 2026-11-28: Trợ lý CAD: lệnh `DQ` quét từ mới cả bản vẽ, tab "Từ mới từ bản vẽ", hộp Thêm từ, nạp nóng từ điển qua `add-terms.mjs`, máy không có Ollama chỉ báo "Chế độ từ điển Offline"; `build-dict.mjs` chạy được trên Windows. Đã kiểm bằng script Node (có giả lập AutoLISP và trọn luồng). Thêm dịch cả câu qua API DeepSeek (mặc định tắt, khóa ở biến môi trường `DEEPSEEK_API_KEY`; đã gọi thử API thật từ Mac). Trợ lý dùng ở mọi ứng dụng: bôi chọn (UI Automation) hoặc Ctrl+C là dịch, popup không lấy con trỏ, thư viện bản dịch `data/translation-memory.json` (không commit). Đồng bộ thư viện qua thư mục Google Drive (`TmSyncDir`, mỗi máy 1 file, đọc gộp). Bản macOS `tools/cad-assistant/mac/` (Swift, thanh menu; `mac/test.sh`, `mac/build.sh`) đã chạy thật trên MacBook: Clipboard (thử bằng `pbcopy`, chưa thử Cmd+C thật), DeepSeek, thư viện + gộp với file của bản Windows; bôi chọn chờ cấp quyền Accessibility. 2026-11-30: người dùng báo bấm từ để thêm nghĩa thì cả trợ lý Windows tắt; chưa rõ nguyên nhân, đã thêm nhật ký từng bước và `app/run-assistant.ps1` tự mở lại (bước 10 của HANDOVER); đã bỏ hộp modal, nhập nghĩa trong khung ẩn/hiện của popup, chờ chạy `test-them-tu.bat` trên Windows. Còn chờ: chạy theo `HANDOVER-WINDOWS.md` trên máy công ty (PowerShell, AutoCAD thật, MULTILEADER/block chưa kiểm).
- 2026-11-28: Trợ lý CAD phồn thể bước 1–4: 64 thuật ngữ nhôm kính (8 cần kiểm), từ điển offline, lệnh `DC`, trợ lý khay hệ thống (popup tra từ, Ollama, lưu từ ôn tập), tab "Từ CAD" trên /bothu (nhập file, nghe zh-TW, flashcard; đã kiểm bằng Chrome headless cỡ 390px và 1280px). Còn chờ: chạy `test-gia-lap.bat` và lệnh `DC` trên Windows/AutoCAD thật; sửa từ ví dụ hỏng của bộ #71 无 trong `scripts/bothu/radicals.json`.
- 2026-11-27: Chuyển app sang project Supabase `hsk16` (project cũ đã bị xóa, đăng nhập hỏng); tạo tài khoản hoainam, kimngan, phuongngan. Còn chờ: nút Đăng ký trong app bị từ chối vì đuôi `.local`; thông báo lỗi đăng nhập còn tiếng Anh.
- 2026-11-27: Thêm câu ví dụ cho toàn bộ từ HSK3 (300) và HSK4 (600); phép kiểm pinyin chấp nhận chữ đa âm theo bảng POLY.
- 2026-11-27: Thêm trang 214 bộ thủ phồn thể (/bothu): thẻ học, đố nhanh 30 giây, ôn 1-3-7-14 ngày, mở khóa 4 giai đoạn. Còn chờ: hình SVG gợi nhớ, xuất PDF.
