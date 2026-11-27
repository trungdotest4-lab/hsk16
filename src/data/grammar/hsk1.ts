import type { GrammarPoint } from "./types";

// Nguồn: "Ngữ pháp HSK1" (tuhoctiengtrung.vn, 2 bản), đã sửa lỗi pinyin và câu ví dụ.
export const HSK1: GrammarPoint[] = [
  {
    id: "1-01",
    title: "Đại từ nhân xưng",
    note:
      "我 tôi · 你 bạn · 您 ngài (kính trọng) · 他 anh ấy · 她 cô ấy · 它 nó (vật, con vật). Thêm 们 để chỉ số nhiều: 我们, 你们, 他们, 她们, 它们. 咱们 là \"chúng ta\" có tính cả người nghe.",
    ex: [
      { h: "我是学生。", p: "Wǒ shì xuésheng.", vi: "Tôi là học sinh." },
      { h: "你是我的朋友。", p: "Nǐ shì wǒ de péngyou.", vi: "Bạn là bạn của tôi." },
      { h: "她是我的姐姐。", p: "Tā shì wǒ de jiějie.", vi: "Cô ấy là chị gái tôi." },
      { h: "他们是越南人。", p: "Tāmen shì Yuènánrén.", vi: "Họ là người Việt Nam." },
    ],
  },
  {
    id: "1-02",
    title: "Đại từ chỉ định 这, 那, 这儿, 那儿",
    pattern: "这/那 + 是 + danh từ · 这/那 + lượng từ + danh từ",
    note:
      "这 (zhè) là \"này, đây\", 那 (nà) là \"kia, đó\". 这儿/那儿 là \"chỗ này/chỗ kia\"; đặt sau người để chỉ chỗ của người đó (我这儿 = chỗ tôi).",
    ex: [
      { h: "这是王老师。", p: "Zhè shì Wáng lǎoshī.", vi: "Đây là thầy Vương." },
      { h: "那本书是我的。", p: "Nà běn shū shì wǒ de.", vi: "Quyển sách kia là của tôi." },
      { h: "我这儿有很多书。", p: "Wǒ zhèr yǒu hěn duō shū.", vi: "Chỗ tôi có rất nhiều sách." },
      { h: "王老师那儿有你的笔记本。", p: "Wáng lǎoshī nàr yǒu nǐ de bǐjìběn.", vi: "Chỗ thầy Vương có vở của bạn." },
    ],
  },
  {
    id: "1-03",
    title: "Đại từ nghi vấn",
    note:
      "谁 ai · 哪 nào (哪 + lượng từ + danh từ) · 哪儿 ở đâu · 几 mấy (số nhỏ, cần lượng từ) · 多少 bao nhiêu · 什么 cái gì · 怎么 sao, làm thế nào (怎么 + động từ hỏi cách làm) · 怎么样 thế nào (hỏi tình hình, xin ý kiến).",
    ex: [
      { h: "那个人是谁？", p: "Nà ge rén shì shéi?", vi: "Người kia là ai?" },
      { h: "哪条裙子是你的？", p: "Nǎ tiáo qúnzi shì nǐ de?", vi: "Chiếc váy nào là của bạn?" },
      { h: "你有几本书？", p: "Nǐ yǒu jǐ běn shū?", vi: "Bạn có mấy quyển sách?" },
      { h: "你有多少钱？", p: "Nǐ yǒu duōshao qián?", vi: "Bạn có bao nhiêu tiền?" },
      { h: "这个字怎么写？", p: "Zhè ge zì zěnme xiě?", vi: "Chữ này viết thế nào?" },
      { h: "明天早上八点见，怎么样？", p: "Míngtiān zǎoshang bā diǎn jiàn, zěnmeyàng?", vi: "8 giờ sáng mai gặp nhé, được không?" },
    ],
  },
  {
    id: "1-04",
    title: "Số đếm: giờ, ngày tháng, tuổi, tiền",
    note:
      "Thời gian nói từ lớn đến nhỏ: năm → tháng → ngày, giờ → phút. Năm đọc từng chữ số. Tiền: 块 đồng, 毛 hào (1 块 = 10 毛). Số điện thoại đọc từng chữ số, số 1 thường đọc là yāo.",
    ex: [
      { h: "现在八点四十分。", p: "Xiànzài bā diǎn sìshí fēn.", vi: "Bây giờ là 8 giờ 40 phút." },
      { h: "今天是2022年1月18日。", p: "Jīntiān shì èr líng èr èr nián yī yuè shíbā rì.", vi: "Hôm nay là ngày 18 tháng 1 năm 2022." },
      { h: "她今年三十岁。", p: "Tā jīnnián sānshí suì.", vi: "Cô ấy năm nay 30 tuổi." },
      { h: "这个十块五毛。", p: "Zhè ge shí kuài wǔ máo.", vi: "Cái này 10 đồng 5 hào." },
      { h: "我的电话是94290001。", p: "Wǒ de diànhuà shì jiǔ sì èr jiǔ líng líng líng yāo.", vi: "Số điện thoại của tôi là 94290001." },
    ],
  },
  {
    id: "1-05",
    title: "Lượng từ",
    pattern: "Số từ / 这 / 那 / 几 + lượng từ + danh từ",
    note:
      "Giữa số đếm (hoặc 这, 那, 几) và danh từ phải có lượng từ: 个 (chung), 本 (sách), 条 (vật dài, mảnh), 碗 (bát)...",
    ex: [
      { h: "一碗面条", p: "yì wǎn miàntiáo", vi: "một bát mì" },
      { h: "三本书", p: "sān běn shū", vi: "ba quyển sách" },
      { h: "这个椅子", p: "zhè ge yǐzi", vi: "cái ghế này" },
      { h: "几条裤子", p: "jǐ tiáo kùzi", vi: "mấy chiếc quần" },
      { h: "那个人是他爸爸。", p: "Nà ge rén shì tā bàba.", vi: "Người kia là bố của anh ấy." },
    ],
  },
  {
    id: "1-06",
    title: "Phó từ phủ định 不 và 没",
    note:
      "不 (bù) phủ định hiện tại, tương lai, thói quen, sự thật. 没/没有 (méi/méiyǒu) phủ định việc đã xảy ra, hoặc phủ định 有. Trước thanh 4, 不 đọc thành bú.",
    ex: [
      { h: "我不是老师。", p: "Wǒ bú shì lǎoshī.", vi: "Tôi không phải là giáo viên." },
      { h: "他没去过北京。", p: "Tā méi qùguo Běijīng.", vi: "Anh ấy chưa từng đến Bắc Kinh." },
      { h: "她没有告诉我。", p: "Tā méiyǒu gàosu wǒ.", vi: "Cô ấy đã không nói với tôi." },
    ],
  },
  {
    id: "1-07",
    title: "Phó từ mức độ 很, 太…了, 非常",
    pattern: "很 / 非常 + tính từ · 太 + tính từ + 了",
    note: "很 là rất, 非常 là vô cùng (mạnh hơn 很), 太…了 là quá..., thường dùng để cảm thán.",
    ex: [
      { h: "她很高兴。", p: "Tā hěn gāoxìng.", vi: "Cô ấy rất vui." },
      { h: "太好了！", p: "Tài hǎo le!", vi: "Tốt quá!" },
      { h: "这个菜非常好吃。", p: "Zhè ge cài fēicháng hǎochī.", vi: "Món này vô cùng ngon." },
    ],
  },
  {
    id: "1-08",
    title: "Phó từ phạm vi 都",
    pattern: "都不 + động từ (phủ định toàn bộ) · 不都 + động từ (phủ định một phần)",
    note: "都 (dōu) là \"đều\", đứng sau chủ ngữ, trước động từ. Vị trí của 不 làm đổi nghĩa.",
    ex: [
      { h: "我们都是越南人。", p: "Wǒmen dōu shì Yuènánrén.", vi: "Chúng tôi đều là người Việt Nam." },
      { h: "我们都不是学生。", p: "Wǒmen dōu bú shì xuésheng.", vi: "Chúng tôi đều không phải học sinh (không ai là học sinh)." },
      { h: "我们不都是学生。", p: "Wǒmen bù dōu shì xuésheng.", vi: "Chúng tôi không phải ai cũng là học sinh (có người là, có người không)." },
    ],
  },
  {
    id: "1-09",
    title: "Liên từ 和",
    note: "和 (hé) là \"và, với\". Chỉ nối danh từ, đại từ hoặc cụm danh từ; không dùng để nối hai vế câu.",
    ex: [
      { h: "我和你", p: "wǒ hé nǐ", vi: "tôi và bạn" },
      { h: "爸爸和妈妈都是医生。", p: "Bàba hé māma dōu shì yīshēng.", vi: "Bố và mẹ đều là bác sĩ." },
    ],
  },
  {
    id: "1-10",
    title: "Giới từ 在: làm gì ở đâu",
    pattern: "Chủ ngữ + 在 + địa điểm + động từ",
    note: "Địa điểm đặt trước động từ, khác tiếng Việt (\"tôi xem phim ở nhà\").",
    ex: [
      { h: "我昨天在家看电影。", p: "Wǒ zuótiān zài jiā kàn diànyǐng.", vi: "Hôm qua tôi xem phim ở nhà." },
      { h: "他在房间里等你。", p: "Tā zài fángjiān li děng nǐ.", vi: "Anh ấy đợi bạn ở trong phòng." },
    ],
  },
  {
    id: "1-11",
    title: "Trợ động từ 会, 能",
    note: "会 (huì): biết làm nhờ học tập, rèn luyện. 能 (néng): có thể, có khả năng hoặc điều kiện. Phủ định: 不会, 不能.",
    ex: [
      { h: "我会做饭。", p: "Wǒ huì zuò fàn.", vi: "Tôi biết nấu cơm." },
      { h: "你现在能过来吗？", p: "Nǐ xiànzài néng guòlai ma?", vi: "Bây giờ bạn qua đây được không?" },
    ],
  },
  {
    id: "1-12",
    title: "Trợ từ kết cấu 的",
    pattern: "Định ngữ + 的 + danh từ",
    note:
      "Định ngữ (phần bổ nghĩa) đứng trước danh từ, nối bằng 的. Bắt buộc có 的 khi biểu thị sở hữu, hoặc khi định ngữ là cụm tính từ, cụm chủ vị.",
    ex: [
      { h: "我的书", p: "wǒ de shū", vi: "sách của tôi" },
      { h: "很漂亮的裙子", p: "hěn piàoliang de qúnzi", vi: "chiếc váy rất đẹp" },
      { h: "我买的东西", p: "wǒ mǎi de dōngxi", vi: "đồ mà tôi mua" },
    ],
  },
  {
    id: "1-13",
    title: "Trợ từ ngữ khí 了, 吗, 呢",
    note:
      "了 cuối câu: việc đã xảy ra hoặc có thay đổi. 吗: biến câu trần thuật thành câu hỏi có/không. 呢: hỏi tỉnh lược (\"còn... thì sao?\") hoặc làm câu hỏi mềm hơn.",
    ex: [
      { h: "他去公园了。", p: "Tā qù gōngyuán le.", vi: "Anh ấy đi công viên rồi." },
      { h: "这是你的书吗？", p: "Zhè shì nǐ de shū ma?", vi: "Đây là sách của bạn à?" },
      { h: "我是老师，你呢？", p: "Wǒ shì lǎoshī, nǐ ne?", vi: "Tôi là giáo viên, còn bạn?" },
      { h: "你在哪儿呢？", p: "Nǐ zài nǎr ne?", vi: "Bạn đang ở đâu thế?" },
    ],
  },
  {
    id: "1-14",
    title: "Câu cầu khiến với 请, câu cảm thán với 太",
    note: "请 + động từ: lời mời, đề nghị lịch sự. 太…了: cảm thán.",
    ex: [
      { h: "请进。", p: "Qǐng jìn.", vi: "Mời vào." },
      { h: "请坐。", p: "Qǐng zuò.", vi: "Mời ngồi." },
      { h: "太漂亮了！", p: "Tài piàoliang le!", vi: "Đẹp quá!" },
    ],
  },
  {
    id: "1-15",
    title: "Câu chữ 是 và câu chữ 有",
    pattern: "A + 是 + B · Nơi chốn/người + 有 + vật",
    note: "是 nối hai danh từ (A là B). 有 diễn tả sở hữu hoặc tồn tại; phủ định của 有 là 没有, không dùng 不有.",
    ex: [
      { h: "他是我的同学。", p: "Tā shì wǒ de tóngxué.", vi: "Anh ấy là bạn học của tôi." },
      { h: "一个星期有七天。", p: "Yí ge xīngqī yǒu qī tiān.", vi: "Một tuần có bảy ngày." },
      { h: "我没有哥哥。", p: "Wǒ méiyǒu gēge.", vi: "Tôi không có anh trai." },
    ],
  },
  {
    id: "1-16",
    title: "Mẫu câu 是……的",
    pattern: "Chủ ngữ + 是 + (thời gian / địa điểm / cách thức) + động từ + 的",
    note: "Nhấn mạnh thời gian, địa điểm hoặc cách thức của một việc đã xảy ra. 是 có thể lược bỏ trong câu khẳng định.",
    ex: [
      { h: "我是昨天回来的。", p: "Wǒ shì zuótiān huílai de.", vi: "Tôi về từ hôm qua." },
      { h: "这是在北京买的。", p: "Zhè shì zài Běijīng mǎi de.", vi: "Cái này mua ở Bắc Kinh." },
      { h: "他是开车来的。", p: "Tā shì kāi chē lái de.", vi: "Anh ấy lái xe đến." },
    ],
  },
  {
    id: "1-17",
    title: "Hành động đang diễn ra: 在……呢",
    pattern: "Chủ ngữ + 在 + động từ + (呢)",
    note: "在 đặt trước động từ (lúc này là phó từ \"đang\"), 呢 cuối câu có thể có hoặc không.",
    ex: [
      { h: "他们在学习呢。", p: "Tāmen zài xuéxí ne.", vi: "Họ đang học bài." },
      { h: "妈妈在做饭。", p: "Māma zài zuò fàn.", vi: "Mẹ đang nấu cơm." },
    ],
  },
];
