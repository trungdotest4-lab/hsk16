// Kiểu dữ liệu cho phần Ngữ pháp HSK1-6.
// Nguồn và các chỗ đã sửa so với tài liệu gốc: scripts/grammar/GHI-CHU.md

export type GrammarExample = {
  h: string; // câu tiếng Trung
  p: string; // pinyin (ghi theo biến điệu thực tế, như câu ví dụ HSK1)
  vi: string; // nghĩa tiếng Việt
};

export type GrammarPoint = {
  id: string; // mã ổn định, vd "1-03"
  title: string;
  pattern?: string; // cấu trúc, vd "Chủ ngữ + 在 + địa điểm + động từ"
  note: string; // giải thích ngắn
  ex: GrammarExample[];
};
