# Ghi chú nguồn: Ngữ pháp HSK1–6 và câu ví dụ HSK2

Soạn ngày 2026-11-27 từ các tài liệu người dùng mua để tự học (lưu trong Downloads, không đưa vào repo).

## Ngữ pháp (`src/data/grammar/hsk1.ts` … `hsk6.ts`)

| Cấp | Nguồn | Cách soạn |
|---|---|---|
| HSK1 | "Ngữ pháp HSK1" (2 bản, tuhoctiengtrung.vn) | Lấy theo bản gốc, sửa lỗi pinyin và câu ví dụ |
| HSK2 | "Ngữ pháp HSK2" | Như trên |
| HSK3 | "Ôn tập ngữ pháp HSK3" (Hoa Ngữ Nhất Tâm) | Bản gốc chỉ có chữ Hán; pinyin và nghĩa Việt do người soạn bổ sung |
| HSK4 | "Trọng điểm ngữ pháp HSK4" | Sửa câu ví dụ, khôi phục các cặp câu đúng/sai bị mất khi xuất PDF |
| HSK5 | "Chủ điểm ngữ pháp HSK5" | Bản gốc là dịch máy, nghĩa Việt được viết lại |
| HSK6 | Đề cương ngữ pháp cấp 6 (国际中文教育中文水平等级标准, mục 六01–六67) | Lấy danh mục điểm ngữ pháp; giải thích và câu ví dụ tự viết; gộp các mục gần nhau thành 36 điểm |

### Lỗi trong tài liệu gốc đã sửa
- HSK1: 我这儿有很多书 sách in "hěn duò"; 王老师那儿 sách in nhầm "哪儿"; 几条裤子 sách in "jǐ běn"; 他是我的爸爸 sách in pinyin "nǐ shì…"; 星期四 sách dịch "thứ tư" (đúng là thứ năm); 31岁 sách in "sān shí sì yī suì"; "一个星期有7日" đổi thành 七天 cho tự nhiên.
- HSK2: 您 sách in "nǐn"; 得 trợ từ sách in "dé" (đúng là de); 你别去出来 câu sai, sửa thành 你别出去; 小王向老师感谢 câu không tự nhiên, sửa thành 向老师问好; 喂 khi nghe điện thoại đọc wéi; 一 khi đếm đọc theo biến điệu (yíxià, yìqǐ).
- HSK3: 今天的作业有多有难 → 又多又难; 今天的作业比昨天一样难 → 跟昨天一样难; 你把水果放到冰箱里把 → …里吧; 我就我给你买 → 我就给你买; 我一定就跟你去 → 我就跟你去; 我就回给你买 (câu lỗi) bỏ; 我做了三年 bổ sung tân ngữ.
- HSK4: 一个床 → 一张床; ví dụ bổ ngữ xu hướng kép trong bản gốc không liên quan (他决定明天就回学校), đã thay; 明天有事我去不了 sách dịch "hôm nay", sửa "ngày mai".
- HSK5: 危险 sách in "wéixiǎn"; 突然 sách in "túrán"; 长 trong 历史…长 sách in "zhǎng" (đúng là cháng); 得 = phải đọc děi; 为…所 đọc wéi.

## Câu ví dụ từ vựng HSK2–4 (`scripts/ex-hsk2.json`, `ex-hsk3.json`, `ex-hsk4.json`)
- Nguồn: "1200 từ vựng HSK4" (New HSK Level 4 Vocabulary, Chinese-English), mục 例句. Lấy câu ví dụ đầu tiên của từng từ HSK2.
- Pinyin gõ tay theo quy ước câu ví dụ HSK1 (ghép theo từ, có biến điệu 一/不), đối chiếu bằng `node --no-warnings scripts/check-pinyin.mjs`. Nghĩa Việt do người soạn dịch.
- Chữ số Ả Rập trong câu (300, 20, 2012…) được viết lại bằng chữ Hán để pinyin đọc đúng.
- Câu tự viết vì nguồn OCR hỏng hoặc trùng với từ khác: 零, 虽然, 但是, 因为, 所以, 休息, 找 (khôi phục theo nghĩa câu gốc), 宾馆 (bỏ vế số), 生日 (nguồn trùng câu với 快乐).
- HSK3 (300 câu, 2026-11-27) và HSK4 (600 câu): pinyin nháp sinh bằng pinyin-pro + tách từ theo từ điển HSK, rồi soát tay toàn bộ (thanh nhẹ, 儿 hoá, 得/地/着, tên riêng, chữ số viết lại bằng chữ Hán); nghĩa Việt dịch tay.
  - 38 từ HSK4 và 24 từ HSK3 có câu nguồn bị OCR hỏng: khôi phục từ phần còn đọc được, chỗ không đọc được thì viết câu mới.
  - Sửa lỗi nguồn: 个子尚 → 个子高, 二点半 → 两点半, 这颗树 → 这棵树, 我己经 → 我已经, 很快快 → 很快, 我都很同情他 → 我们都很同情他, 今天是为我们的第一次演出 → 今天是我们的第一次演出, 他邀请周末… thêm 我.
  - Từ có ở 2 cấp (长, 过, 还, 得, 等): câu ở cấp cao hơn chọn nghĩa mới của cấp đó (还 huán = trả, 长 zhǎng = lớn lên, 等 = vân vân...).

## Tài liệu đã đọc nhưng chưa đưa vào app
- "HSK1.pdf" (300 từ HSK1 theo chuẩn HSK 3.0 mới): danh sách khác bộ HSK 2012 mà app đang dùng.
- "600 từ vựng HSK2" (bản scan, bìa ghi "300 từ vựng HSK-2", 303 mục gồm cả từ HSK1): nghĩa Việt app đã có đủ.
- "HSK 3 word list 2022": chỉ là danh sách chữ, app đã có.
- "TU VUNG HSK 1": câu ví dụ cho HSK1, app đã có 150/150 câu.
- Tài liệu bộ thủ (GD1–GD4, 214 bộ thủ qua thơ, 101–120 bộ thủ): đã dùng GD1–GD4 làm dữ liệu cho trang /bothu (`docs/bo-thu-214.md`).
