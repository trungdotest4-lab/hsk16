import type { GrammarPoint } from "./types";

// Nguồn: "Ngữ pháp HSK2" (tuhoctiengtrung.vn), đã sửa lỗi pinyin và câu ví dụ.
export const HSK2: GrammarPoint[] = [
  {
    id: "2-01",
    title: "Đại từ mới: 大家, 您, 它, 每",
    note: "大家 mọi người · 您 ngài (lịch sự với người lớn tuổi, cấp trên) · 它/它们 nó, chúng nó (vật, con vật) · 每 mỗi (每 + lượng từ/thời gian, thường đi với 都).",
    ex: [
      { h: "大家好，我是小王。", p: "Dàjiā hǎo, wǒ shì Xiǎo Wáng.", vi: "Chào mọi người, tôi là Tiểu Vương." },
      { h: "您好。", p: "Nín hǎo.", vi: "Chào ngài." },
      { h: "它们都是猫。", p: "Tāmen dōu shì māo.", vi: "Chúng nó đều là mèo." },
      { h: "他每天五点起床。", p: "Tā měi tiān wǔ diǎn qǐ chuáng.", vi: "Mỗi ngày anh ấy dậy lúc 5 giờ." },
    ],
  },
  {
    id: "2-02",
    title: "Số thứ tự 第 và đơn vị cân nặng",
    pattern: "第 + số đếm",
    note: "第一 thứ nhất, 第二 thứ hai... Trọng lượng dùng 公斤 (kg).",
    ex: [
      { h: "他是第一个来的。", p: "Tā shì dì yī ge lái de.", vi: "Anh ấy là người đến đầu tiên." },
      { h: "我买了三公斤苹果。", p: "Wǒ mǎile sān gōngjīn píngguǒ.", vi: "Tôi mua 3 kg táo." },
    ],
  },
  {
    id: "2-03",
    title: "Động lượng từ 一下, 次",
    pattern: "Động từ + 一下 · 每 + 次",
    note: "一下 sau động từ làm hành động nhẹ đi, ngắn lại (\"một chút\"). 次 đếm số lần.",
    ex: [
      { h: "等一下。", p: "Děng yíxià.", vi: "Đợi một chút." },
      { h: "我每次都坐公共汽车。", p: "Wǒ měi cì dōu zuò gōnggòng qìchē.", vi: "Lần nào tôi cũng đi xe buýt." },
    ],
  },
  {
    id: "2-04",
    title: "Phó từ phủ định 别",
    pattern: "别 + động từ",
    note: "别 (bié) là \"đừng\", dùng để khuyên, ngăn cản. Tương đương 不要.",
    ex: [
      { h: "你别出去。", p: "Nǐ bié chūqu.", vi: "Bạn đừng ra ngoài." },
      { h: "别说话了。", p: "Bié shuō huà le.", vi: "Đừng nói chuyện nữa." },
    ],
  },
  {
    id: "2-05",
    title: "Phó từ mức độ 非常, 最",
    note: "非常 vô cùng · 最 nhất (so sánh nhất).",
    ex: [
      { h: "这条裙子非常好看。", p: "Zhè tiáo qúnzi fēicháng hǎokàn.", vi: "Chiếc váy này vô cùng đẹp." },
      { h: "我最喜欢吃饺子。", p: "Wǒ zuì xǐhuan chī jiǎozi.", vi: "Tôi thích ăn sủi cảo nhất." },
    ],
  },
  {
    id: "2-06",
    title: "Phó từ 一起, 正在, 已经, 就",
    note:
      "一起 cùng nhau · 正在 đang (nhấn mạnh quá trình) · 已经…了 đã...rồi · 就 sớm, nhanh hơn dự kiến (\"đã... rồi\", \"là... rồi\").",
    ex: [
      { h: "我和朋友一起学习。", p: "Wǒ hé péngyou yìqǐ xuéxí.", vi: "Tôi và bạn cùng nhau học." },
      { h: "我正在写汉字。", p: "Wǒ zhèngzài xiě Hànzì.", vi: "Tôi đang viết chữ Hán." },
      { h: "他已经回家了。", p: "Tā yǐjīng huí jiā le.", vi: "Anh ấy đã về nhà rồi." },
      { h: "我七点就上学了。", p: "Wǒ qī diǎn jiù shàng xué le.", vi: "Mới 7 giờ tôi đã đi học rồi." },
    ],
  },
  {
    id: "2-07",
    title: "Phó từ 也, 还, 真, 再",
    note: "也 cũng · 还 vẫn, còn · 真 thật là (cảm thán) · 再 lại, nữa (lặp lại trong tương lai).",
    ex: [
      { h: "我也有一本这样的书。", p: "Wǒ yě yǒu yì běn zhèyàng de shū.", vi: "Tôi cũng có một quyển sách như thế này." },
      { h: "他还没吃完。", p: "Tā hái méi chīwán.", vi: "Anh ấy vẫn chưa ăn xong." },
      { h: "小美真漂亮。", p: "Xiǎo Měi zhēn piàoliang.", vi: "Tiểu Mỹ thật xinh đẹp." },
      { h: "我明天再来。", p: "Wǒ míngtiān zài lái.", vi: "Mai tôi lại đến." },
    ],
  },
  {
    id: "2-08",
    title: "Liên từ 因为…所以…, 但是",
    pattern: "因为 + nguyên nhân，所以 + kết quả · …，但是…",
    note: "因为…所以… là \"vì... nên...\". 但是 là \"nhưng\".",
    ex: [
      { h: "因为雨很大，所以我们不能去公园跑步。", p: "Yīnwèi yǔ hěn dà, suǒyǐ wǒmen bù néng qù gōngyuán pǎo bù.", vi: "Vì mưa to nên chúng tôi không thể đi công viên chạy bộ." },
      { h: "他七十岁了，但是身体很好。", p: "Tā qīshí suì le, dànshì shēntǐ hěn hǎo.", vi: "Ông ấy 70 tuổi rồi nhưng sức khỏe rất tốt." },
    ],
  },
  {
    id: "2-09",
    title: "Giới từ 从…到…, 对, 比, 向, 离",
    note:
      "从 A 到 B từ A đến B · 对 đối với · 比 so với (so sánh hơn) · 向 về phía, hướng về · 离 cách (khoảng cách).",
    ex: [
      { h: "从这儿到公园还有两公里。", p: "Cóng zhèr dào gōngyuán hái yǒu liǎng gōnglǐ.", vi: "Từ đây đến công viên còn 2 km." },
      { h: "经常锻炼对身体很好。", p: "Jīngcháng duànliàn duì shēntǐ hěn hǎo.", vi: "Thường xuyên tập luyện rất tốt cho cơ thể." },
      { h: "我比他高。", p: "Wǒ bǐ tā gāo.", vi: "Tôi cao hơn anh ấy." },
      { h: "小王向老师问好。", p: "Xiǎo Wáng xiàng lǎoshī wèn hǎo.", vi: "Tiểu Vương chào thầy giáo." },
      { h: "学校离我家很远。", p: "Xuéxiào lí wǒ jiā hěn yuǎn.", vi: "Trường học cách nhà tôi rất xa." },
    ],
  },
  {
    id: "2-10",
    title: "Trợ động từ 可以, 要, 可能",
    note: "可以 có thể, được phép · 要 phải, muốn, sắp · 可能 có lẽ, có khả năng.",
    ex: [
      { h: "等我做完就可以吃了。", p: "Děng wǒ zuòwán jiù kěyǐ chī le.", vi: "Đợi tôi làm xong là có thể ăn rồi." },
      { h: "我要走了。", p: "Wǒ yào zǒu le.", vi: "Tôi phải đi rồi." },
      { h: "明天可能会下雨。", p: "Míngtiān kěnéng huì xià yǔ.", vi: "Ngày mai có thể sẽ mưa." },
    ],
  },
  {
    id: "2-11",
    title: "Bổ ngữ trạng thái với 得",
    pattern: "Động từ + 得 + (很/非常/不…) + tính từ",
    note: "得 đọc là de (khinh thanh). Dùng để nhận xét, đánh giá một hành động.",
    ex: [
      { h: "你做得很好。", p: "Nǐ zuò de hěn hǎo.", vi: "Bạn làm rất tốt." },
      { h: "他跑得很快。", p: "Tā pǎo de hěn kuài.", vi: "Anh ấy chạy rất nhanh." },
    ],
  },
  {
    id: "2-12",
    title: "Trợ từ 吧, 着, 过",
    note:
      "吧 cuối câu: đề nghị, thúc giục nhẹ nhàng, hoặc hỏi để xác nhận điều đã đoán. 着: hành động, trạng thái đang kéo dài. 过: đã từng trải qua.",
    ex: [
      { h: "快睡觉吧。", p: "Kuài shuì jiào ba.", vi: "Mau đi ngủ đi." },
      { h: "你是越南人吧？", p: "Nǐ shì Yuènánrén ba?", vi: "Bạn là người Việt Nam phải không?" },
      { h: "他在学校门口站着。", p: "Tā zài xuéxiào ménkǒu zhànzhe.", vi: "Anh ấy đang đứng ở cổng trường." },
      { h: "我来过中国。", p: "Wǒ láiguo Zhōngguó.", vi: "Tôi đã từng đến Trung Quốc." },
    ],
  },
  {
    id: "2-13",
    title: "Thán từ 喂",
    note: "喂 (wéi) dùng khi nghe điện thoại, nghĩa là \"a lô\". Khi gọi người khác (\"này\") thường đọc wèi.",
    ex: [{ h: "喂，你好！", p: "Wéi, nǐ hǎo!", vi: "A lô, xin chào!" }],
  },
  {
    id: "2-14",
    title: "Động từ lặp lại",
    pattern: "AA · A一A · ABAB",
    note: "Lặp động từ để diễn tả hành động ngắn, thử làm, hoặc làm câu nói nhẹ nhàng hơn.",
    ex: [
      { h: "你试一试。", p: "Nǐ shì yi shì.", vi: "Bạn thử xem." },
      { h: "我们休息休息吧。", p: "Wǒmen xiūxi xiūxi ba.", vi: "Chúng ta nghỉ một chút đi." },
      { h: "周末我想唱唱歌。", p: "Zhōumò wǒ xiǎng chàngchang gē.", vi: "Cuối tuần tôi muốn hát hò một chút." },
    ],
  },
  {
    id: "2-15",
    title: "Câu hỏi: 为什么, chính phản, 好吗",
    note: "为什么 vì sao · Câu hỏi chính phản: động từ + 不 + động từ · …，好吗？ dùng để hỏi ý kiến (\"được không?\").",
    ex: [
      { h: "他为什么没来？", p: "Tā wèi shénme méi lái?", vi: "Vì sao anh ấy không đến?" },
      { h: "你吃不吃包子？", p: "Nǐ chī bu chī bāozi?", vi: "Bạn có ăn bánh bao không?" },
      { h: "明天八点见，好吗？", p: "Míngtiān bā diǎn jiàn, hǎo ma?", vi: "8 giờ mai gặp nhé, được không?" },
    ],
  },
  {
    id: "2-16",
    title: "Câu cầu khiến 不要, câu cảm thán 真",
    note: "不要 + động từ: khuyên đừng làm. 真 + tính từ: cảm thán.",
    ex: [
      { h: "不要吃太多。", p: "Búyào chī tài duō.", vi: "Đừng ăn nhiều quá." },
      { h: "真好吃！", p: "Zhēn hǎochī!", vi: "Ngon thật!" },
    ],
  },
  {
    id: "2-17",
    title: "Câu so sánh với 比",
    pattern: "A + 比 + B + tính từ",
    note: "Trong câu so sánh 比, không dùng 很/非常 trước tính từ.",
    ex: [
      { h: "他比我大。", p: "Tā bǐ wǒ dà.", vi: "Anh ấy lớn tuổi hơn tôi." },
      { h: "今天比昨天冷。", p: "Jīntiān bǐ zuótiān lěng.", vi: "Hôm nay lạnh hơn hôm qua." },
    ],
  },
  {
    id: "2-18",
    title: "Trạng thái hành động: 正在, 要…了, 着",
    note: "正在 đang diễn ra · 要…了 sắp xảy ra · 着 trạng thái đang tiếp diễn.",
    ex: [
      { h: "他们正在踢足球。", p: "Tāmen zhèngzài tī zúqiú.", vi: "Họ đang đá bóng." },
      { h: "飞机要起飞了。", p: "Fēijī yào qǐfēi le.", vi: "Máy bay sắp cất cánh rồi." },
      { h: "外面下着雨。", p: "Wàimiàn xiàzhe yǔ.", vi: "Bên ngoài đang mưa." },
    ],
  },
];
