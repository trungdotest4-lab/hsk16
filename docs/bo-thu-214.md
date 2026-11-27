# TÍNH NĂNG: HỌC 214 BỘ THỦ PHỒN THỂ (có hình ảnh gợi nhớ)

Hồ sơ đặc tả do người dùng gửi ngày 2026-11-27. Đây là bản gốc, khi đổi yêu cầu thì sửa ở đây.

## Mục tiêu
Người học là người Việt ở Đài Loan, làm cơ khí/CAD. Học và tập viết đủ 214 bộ thủ Khang Hy bằng chữ PHỒN THỂ, từ vựng chuẩn Đài Loan. Giao diện và giải thích bằng tiếng Việt.

## Dữ liệu (1 bản ghi / bộ, lưu JSON hoặc bảng)
- kx: số Khang Hy 1–214 (tự kiểm: NFKC(chr(0x2EFF + n)) == chữ bộ)
- glyph: chữ bộ phồn thể; variant: dạng biến thể nếu có (vd 靑→青)
- strokes: số nét
- han_viet: tên Hán Việt (vd MỊCH)
- meaning: nghĩa gốc ngắn, kèm short_meaning (≤3 từ) cho tiêu đề
- radical_pinyin, radical_zhuyin: đọc theo Đài Loan
- mnemonic: mẹo nhớ 1 câu, gắn với đời sống/xưởng cơ khí
- image: hình minh họa gợi nhớ (xem mục Hình ảnh)
- examples[3]: {word, pinyin, zhuyin, meaning_vi, chiet_tu}
  - word là từ thật, có chứa bộ, ưu tiên từ dùng ở Đài Loan/xưởng/đời sống
  - chiet_tu: chiết tự dạng "X = A + B → ý → nghĩa"; chỗ nào là mẹo nhớ (không phải nghĩa gốc) phải ghi "(mẹo)"
  - pinyin có dấu thanh; zhuyin dấu nhẹ "˙" đặt ở đầu âm tiết
  - dùng thư viện pypinyin sinh pinyin/zhuyin, kèm bảng OVERRIDE cho từ Đài Loan đọc khác (垃圾 lèsè, 卡住, 東西 dōngxi, 鑰匙 yàoshi, 血 đọc xiě trong khẩu ngữ…)

## Hình ảnh (nhẹ, không tốn dữ liệu)
- Mỗi bộ có 1 hình SVG đơn giản (nét đen, 1 màu nhấn) minh họa mẹo nhớ, vd 冖 = tấm bạt phủ lên máy, 血 = cái bát có giọt máu.
- Hình hiển thị cạnh chữ bộ; có thể ẩn để tự thử nhớ.
- Có thể thêm hoạt ảnh thứ tự nét (stroke order) cho chữ bộ.
- Không dùng ảnh bitmap nặng, không dùng hình có bản quyền.

## Màn hình
1. Thẻ học (mặt trước): ô chữ bộ lớn, số Khang Hy, số nét, tên Hán Việt, nghĩa, hình gợi nhớ, mẹo nhớ 5 giây, bảng 3 từ ví dụ (Từ | Pinyin+Zhuyin | Nghĩa Đài | Chiết tự), 4 hàng tập viết.
2. Trang tập viết (mặt sau): lưới 田字格 10 cột. Hàng tiêu đề: số, số nét, [pinyin], "Hán Việt = nghĩa", 6 ô chữ đậm. Hàng thân: cột 1 chữ đậm, các cột sau chữ mờ để tô theo. Bộ có biến thể thì 2 hàng tiêu đề + 10 hàng thân xen kẽ; còn lại 1 hàng tiêu đề + 12 hàng thân.
3. Xuất PDF A4 in 2 mặt (thẻ trước + lưới sau cho từng bộ), lề 9mm. Chữ lưới dùng font Serif CJK TC (đậm/mờ), chữ giải thích dùng font có tiếng Việt.
4. Ôn tập: đố nhanh 30 giây, 3 kiểu: (a) cho chữ → chọn bộ thủ chính; (b) cho nghĩa/hình → chọn bộ; (c) cho bộ → gõ lại 1 từ ví dụ. Sai thì chỉ lỗi, giải thích, bắt làm lại. Lặp ngắt quãng theo chu kỳ 1-3-7-14 ngày.

## Lộ trình 4 giai đoạn (không trùng nhau)
- GĐ1: 50 bộ thông dụng (人 刀 力 口 土 大 女 子 宀 寸 小 山 工 巾 广 心 戈 手 攴 日 月 木 欠 水 火 田 疒 目 石 示 禾 穴 立 竹 米 糸 肉 艸 衣 言 貝 走 足 車 辵 金 門 阜 雨 食)
- GĐ2: 55 bộ; GĐ3: 55 bộ; GĐ4: 54 bộ hiếm còn lại.
- Cho người học mở khóa từng giai đoạn; làm xong GĐ này mới sang GĐ sau.

## Quy tắc nội dung (bắt buộc)
- Tuyệt đối chỉ dùng chữ phồn thể. Từ vựng chuẩn Đài Loan (軟體, 雷射, 螺絲起子…), không dùng từ đại lục.
- Chọn ví dụ theo đời sống Đài Loan và xưởng cơ khí/kim loại/bản vẽ trước.
- Không bịa chiết tự. Chữ nào chưa chắc thì bỏ hoặc ghi "(mẹo)". Bộ rất hiếm (黹 隶 韭 鬯 龠 禸) cho ví dụ mỏng, chỉ cần nhận mặt chữ, phải ghi rõ.
- Mỗi bộ đúng 3 ví dụ. Kiểm: đủ 214 bộ, không trùng, không thiếu, mỗi bộ có đủ trường.

## Kiểm thử trước khi giao
- Xuất PDF thật, mở xem ít nhất: 1 bộ thường, 1 bộ có biến thể (靑/青), 1 bộ hiếm. Kiểm pinyin/zhuyin các từ đọc đặc biệt.
- Mỗi phép kiểm có 1 ca đối chứng cố ý sai để chắc bộ kiểm hoạt động.

## Trạng thái (2026-11-27)
Đã làm (trang `/bothu`):
- Dữ liệu 214 bộ, 642 ví dụ, trích từ GD1–GD4 PDF bằng `scripts/bothu/extract-gd.py`, sửa lỗi qua `scripts/bothu/fixes.json`, sinh bằng `node --no-warnings scripts/bothu/build.mjs` (tự chạy `check.mjs`: đủ 214 bộ, NFKC Khang Hy, đúng 3 ví dụ, không chữ giản thể, đối chiếu pinyin; có ca đối chứng).
- Thẻ học: chữ bộ, biến thể, số Khang Hy, số nét, Hán Việt, pinyin + zhuyin, nghĩa, mẹo nhớ (ẩn được để tự nhớ), hoạt ảnh thứ tự nét, 3 từ ví dụ có chiết tự và nút nghe (ưu tiên giọng zh-TW).
- Ôn tập: đố nhanh 30 giây, 3 kiểu (từ → bộ, nghĩa → bộ, bộ → gõ từ ví dụ), sai thì hiện thẻ giải thích và làm lại, ôn ngắt quãng 1-3-7-14 ngày (khóa `bt:<số Khang Hy>` trong lib/srs.ts, đồng bộ Supabase như từ vựng).
- Mở khóa: giai đoạn N mở khi mọi bộ giai đoạn N-1 đã trả lời đúng ít nhất một lần.

## Việc đang chờ
- Hình SVG gợi nhớ cho từng bộ: chưa làm (file GD PDF không có hình). Thẻ học có nút ẩn mẹo nhớ để tự thử nhớ thay cho ẩn hình.
- Xuất PDF A4 in 2 mặt trong app: chưa làm; người dùng đã có sẵn bộ PDF GD1–GD4.
- Thứ tự nét: dữ liệu hanzi-writer theo chuẩn đại lục, vài chữ Đài Loan viết khác thứ tự; chưa có nguồn dữ liệu nét chuẩn Đài Loan.

## Đã bác gì, vì sao
- Ảnh bitmap nặng và hình có bản quyền: tốn dữ liệu, vướng bản quyền. Dùng SVG tự vẽ.
- Chữ giản thể và từ vựng đại lục: người học sống ở Đài Loan.
