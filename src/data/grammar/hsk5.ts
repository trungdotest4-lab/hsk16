import type { GrammarPoint } from "./types";

// Nguồn: "Chủ điểm ngữ pháp HSK5". Bản gốc dịch máy; nghĩa tiếng Việt và pinyin
// đã được viết lại, phần so sánh 朝/向/往 bị lỗi định dạng đã tóm tắt lại.
export const HSK5: GrammarPoint[] = [
  {
    id: "5-01",
    title: "Hai cách dùng của 所",
    pattern: "所 + động từ + 的 · 所 + danh từ (lượng từ cho trường học, bệnh viện...)",
    note: "所 + động từ + 的: \"cái mà...\" (văn viết). Làm lượng từ cho trường học, bệnh viện, nhà cửa.",
    ex: [
      { h: "别动，你所站的位置很危险！", p: "Bié dòng, nǐ suǒ zhàn de wèizhi hěn wēixiǎn!", vi: "Đừng cử động, chỗ bạn đang đứng rất nguy hiểm!" },
      { h: "这些信息是我以前所不知道的。", p: "Zhèxiē xìnxī shì wǒ yǐqián suǒ bù zhīdào de.", vi: "Những thông tin này là điều trước đây tôi không biết." },
      { h: "这所大学已经有一百多年历史了。", p: "Zhè suǒ dàxué yǐjīng yǒu yìbǎi duō nián lìshǐ le.", vi: "Trường đại học này đã có hơn một trăm năm lịch sử." },
    ],
  },
  {
    id: "5-02",
    title: "Câu kiêm ngữ với 令 và 派",
    pattern: "A + 令 + B + động từ/tính từ · A + 派 + B + động từ",
    note: "令: khiến cho (văn viết), sau thường là từ chỉ cảm xúc. 派: cử, phái ai đi làm gì. Không dùng 着, 了, 过 sau 令/派.",
    ex: [
      { h: "他的行为令我很失望。", p: "Tā de xíngwéi lìng wǒ hěn shīwàng.", vi: "Hành vi của anh ấy khiến tôi rất thất vọng." },
      { h: "这次经历令我难以忘记。", p: "Zhè cì jīnglì lìng wǒ nányǐ wàngjì.", vi: "Trải nghiệm lần này khiến tôi khó quên." },
      { h: "经理派我去机场接客户。", p: "Jīnglǐ pài wǒ qù jīchǎng jiē kèhù.", vi: "Giám đốc cử tôi ra sân bay đón khách hàng." },
      { h: "下飞机后，酒店会派车来接您。", p: "Xià fēijī hòu, jiǔdiàn huì pài chē lái jiē nín.", vi: "Sau khi xuống máy bay, khách sạn sẽ cho xe đến đón ông/bà." },
    ],
  },
  {
    id: "5-03",
    title: "So sánh kém: A 不如/没有 B (那么) + tính từ",
    note: "A không bằng B. 不如 trang trọng hơn 没有.",
    ex: [
      { h: "这个学校不如那个学校那么安静。", p: "Zhège xuéxiào bùrú nàge xuéxiào nàme ānjìng.", vi: "Trường này không yên tĩnh bằng trường kia." },
      { h: "深圳的历史没有西安那么长。", p: "Shēnzhèn de lìshǐ méiyǒu Xī'ān nàme cháng.", vi: "Lịch sử của Thâm Quyến không dài bằng Tây An." },
    ],
  },
  {
    id: "5-04",
    title: "Giới từ 于",
    note:
      "于 (văn viết) có các cách dùng: chỉ thời gian, nơi chốn (= 在); chỉ đối tượng (致力于); chỉ nguồn gốc, nguyên nhân (= 从, 取决于); so sánh (tính từ + 于 = hơn).",
    ex: [
      { h: "中华人民共和国成立于1949年。", p: "Zhōnghuá Rénmín Gònghéguó chénglì yú yī jiǔ sì jiǔ nián.", vi: "Nước Cộng hòa Nhân dân Trung Hoa được thành lập năm 1949." },
      { h: "他于北京工作了两年，后来出国了。", p: "Tā yú Běijīng gōngzuòle liǎng nián, hòulái chū guó le.", vi: "Anh ấy làm việc ở Bắc Kinh hai năm, sau đó ra nước ngoài." },
      { h: "十年来，他一直致力于科学研究。", p: "Shí nián lái, tā yìzhí zhìlì yú kēxué yánjiū.", vi: "Mười năm nay, anh ấy luôn dốc sức cho nghiên cứu khoa học." },
      { h: "能否成功，取决于你平时的努力。", p: "Néng fǒu chénggōng, qǔjué yú nǐ píngshí de nǔlì.", vi: "Thành công hay không phụ thuộc vào nỗ lực hằng ngày của bạn." },
      { h: "这个房间远大于我的房间。", p: "Zhège fángjiān yuǎn dà yú wǒ de fángjiān.", vi: "Căn phòng này lớn hơn phòng tôi nhiều." },
    ],
  },
  {
    id: "5-05",
    title: "朝, 向, 往",
    note:
      "Cả ba đều chỉ hướng. 朝 và 向 đứng trước người/vật mà hành động hướng tới (朝孩子发火, 向老师问好). 往 chỉ hướng di chuyển (往前走). Đứng sau động từ được: 向 (走向), 往 (开往); 朝 thì không.",
    ex: [
      { h: "你朝前走，十分钟后就到那家书店了。", p: "Nǐ cháo qián zǒu, shí fēnzhōng hòu jiù dào nà jiā shūdiàn le.", vi: "Bạn đi thẳng về phía trước, mười phút là tới hiệu sách đó." },
      { h: "不要总是朝孩子发火，要给他讲道理。", p: "Búyào zǒngshì cháo háizi fā huǒ, yào gěi tā jiǎng dàoli.", vi: "Đừng lúc nào cũng nổi nóng với con, hãy giảng giải cho nó hiểu." },
      { h: "这列火车开往上海。", p: "Zhè liè huǒchē kāi wǎng Shànghǎi.", vi: "Chuyến tàu này chạy đi Thượng Hải." },
    ],
  },
  {
    id: "5-06",
    title: "突然 và 忽然",
    note: "Đều là \"đột nhiên\". 突然 còn là tính từ: làm định ngữ (突然的事故), đi sau phó từ mức độ (很突然), làm bổ ngữ (发生得很突然). 忽然 chỉ là phó từ.",
    ex: [
      { h: "这是一起突然的事故。", p: "Zhè shì yì qǐ tūrán de shìgù.", vi: "Đây là một tai nạn bất ngờ." },
      { h: "事情发生得太突然了。", p: "Shìqing fāshēng de tài tūrán le.", vi: "Sự việc xảy ra quá đột ngột." },
      { h: "我忽然明白了。", p: "Wǒ hūrán míngbai le.", vi: "Tôi chợt hiểu ra." },
    ],
  },
  {
    id: "5-07",
    title: "以及 và 和",
    note: "Đều là \"và\". 以及 dùng trong văn viết, thường đứng trước thành phần cuối của một chuỗi, phần đứng trước thường quan trọng hơn. 和 dùng cả văn nói, nối các thành phần ngang hàng.",
    ex: [
      { h: "这篇论文介绍了人工智能的背景、意义、现状以及影响。", p: "Zhè piān lùnwén jièshàole réngōng zhìnéng de bèijǐng, yìyì, xiànzhuàng yǐjí yǐngxiǎng.", vi: "Bài luận này giới thiệu bối cảnh, ý nghĩa, hiện trạng và tác động của trí tuệ nhân tạo." },
      { h: "他常常回大学的城市看望老师和同学们。", p: "Tā chángcháng huí dàxué de chéngshì kànwàng lǎoshī hé tóngxuémen.", vi: "Anh ấy thường về thành phố nơi học đại học để thăm thầy cô và bạn bè." },
    ],
  },
  {
    id: "5-08",
    title: "便 và 就",
    note: "Đều chỉ việc sau xảy ra ngay sau việc trước, hay đi với 如果/只要/因为/既然. 便 chỉ dùng trong văn viết; 就 dùng cả văn nói và còn để nhấn mạnh phạm vi, số lượng.",
    ex: [
      { h: "他一下课便回家了。", p: "Tā yí xià kè biàn huí jiā le.", vi: "Vừa tan học là anh ấy về nhà." },
      { h: "只要你努力，就一定能成功。", p: "Zhǐyào nǐ nǔlì, jiù yídìng néng chénggōng.", vi: "Chỉ cần bạn cố gắng là nhất định sẽ thành công." },
    ],
  },
  {
    id: "5-09",
    title: "一直 và 始终",
    note: "Đều là \"luôn, suốt\". Chỉ 一直 đi được với mốc thời gian (一直到三点) và nói về tương lai.",
    ex: [
      { h: "我们始终坚持正确的做法。", p: "Wǒmen shǐzhōng jiānchí zhèngquè de zuòfǎ.", vi: "Chúng tôi trước sau như một giữ cách làm đúng đắn." },
      { h: "我们一直画到凌晨三点。", p: "Wǒmen yìzhí huàdào língchén sān diǎn.", vi: "Chúng tôi vẽ liền một mạch đến ba giờ sáng." },
      { h: "他不出来见我，我就一直在这里等。", p: "Tā bù chūlai jiàn wǒ, wǒ jiù yìzhí zài zhèlǐ děng.", vi: "Anh ấy không ra gặp thì tôi cứ đợi ở đây mãi." },
    ],
  },
  {
    id: "5-10",
    title: "多亏 và 幸亏",
    note: "Đều là \"may mà, nhờ có\". 多亏 mang ý biết ơn, đi trực tiếp với người/vật và có thể thêm 了 (多亏了你). 幸亏 mang ý may mắn nhờ hoàn cảnh, thường đi với 不然/要不然.",
    ex: [
      { h: "多亏了你的帮助，我才找到工作。", p: "Duōkuīle nǐ de bāngzhù, wǒ cái zhǎodào gōngzuò.", vi: "Nhờ có bạn giúp đỡ, tôi mới tìm được việc." },
      { h: "幸亏车来了，不然我们都得迟到。", p: "Xìngkuī chē lái le, bùrán wǒmen dōu děi chídào.", vi: "May mà xe đến, không thì chúng ta đều phải muộn." },
    ],
  },
  {
    id: "5-11",
    title: "连忙, 急忙, 匆忙",
    note: "连忙: phản ứng ngay lập tức. 急忙: vội vì gấp gáp, lo lắng. 匆忙: tính từ \"vội vã\", đi được với phó từ mức độ (太匆忙).",
    ex: [
      { h: "见到客人进来，他们连忙说“欢迎光临”。", p: "Jiàndào kèrén jìnlai, tāmen liánmáng shuō “huānyíng guānglín”.", vi: "Thấy khách bước vào, họ vội nói “Xin chào quý khách”." },
      { h: "还有五分钟就要开会了，她急忙把资料收拾好。", p: "Hái yǒu wǔ fēnzhōng jiù yào kāi huì le, tā jímáng bǎ zīliào shōushi hǎo.", vi: "Còn năm phút nữa là họp, cô ấy vội vàng thu dọn tài liệu." },
      { h: "昨天走得太匆忙，没来得及跟你说一声。", p: "Zuótiān zǒu de tài cōngmáng, méi láidejí gēn nǐ shuō yì shēng.", vi: "Hôm qua đi vội quá, chưa kịp chào bạn một tiếng." },
    ],
  },
  {
    id: "5-12",
    title: "不但不/没…，反而…",
    note: "Không những không đạt điều mong đợi mà ngược lại còn ra kết quả trái ngược.",
    ex: [
      { h: "吃了这药，感冒不但没好，反而更严重了。", p: "Chīle zhè yào, gǎnmào búdàn méi hǎo, fǎn'ér gèng yánzhòng le.", vi: "Uống thuốc này, cảm không những không khỏi mà còn nặng hơn." },
    ],
  },
  {
    id: "5-13",
    title: "宁可…，也不/也要…",
    note: "Chọn cái thiệt (thà...) để tránh hoặc để đạt được điều khác: 宁可A也不B (thà A chứ không B), 宁可A也要B (thà A cũng phải B).",
    ex: [
      { h: "我宁可走路，也不坐他的车。", p: "Wǒ nìngkě zǒu lù, yě bú zuò tā de chē.", vi: "Tôi thà đi bộ chứ không đi xe của anh ta." },
      { h: "小孩子宁可不吃饭，也要继续玩。", p: "Xiǎo háizi nìngkě bù chī fàn, yě yào jìxù wán.", vi: "Trẻ con thà nhịn ăn cũng muốn chơi tiếp." },
    ],
  },
  {
    id: "5-14",
    title: "与其…，不如…",
    note: "So sánh hai lựa chọn: thay vì A, chi bằng B (B tốt hơn).",
    ex: [
      { h: "与其坐火车，不如坐飞机，更快。", p: "Yǔqí zuò huǒchē, bùrú zuò fēijī, gèng kuài.", vi: "Thay vì đi tàu, chi bằng đi máy bay, nhanh hơn." },
    ],
  },
  {
    id: "5-15",
    title: "万一…，(就)…",
    note: "Lỡ như, nhỡ đâu (điều ít khi xảy ra, thường là chuyện không hay).",
    ex: [
      { h: "你把钥匙拿着，万一他不在家，你就自己开门。", p: "Nǐ bǎ yàoshi názhe, wànyī tā bú zài jiā, nǐ jiù zìjǐ kāi mén.", vi: "Bạn cầm chìa khóa đi, nhỡ anh ấy không có nhà thì tự mở cửa." },
    ],
  },
  {
    id: "5-16",
    title: "除非…，不然…",
    note: "Trừ phi..., nếu không thì... (điều kiện duy nhất).",
    ex: [
      { h: "除非是他邀请我，不然我是不会去的。", p: "Chúfēi shì tā yāoqǐng wǒ, bùrán wǒ shì bú huì qù de.", vi: "Trừ khi anh ấy mời, nếu không tôi sẽ không đi." },
    ],
  },
  {
    id: "5-17",
    title: "哪怕…，也/还…",
    note: "Cho dù..., cũng... (giả thiết điều kiện bất lợi, quyết định vẫn không đổi).",
    ex: [
      { h: "哪怕只有一个观众，她也要演下去。", p: "Nǎpà zhǐ yǒu yí ge guānzhòng, tā yě yào yǎn xiàqu.", vi: "Dù chỉ có một khán giả, cô ấy vẫn diễn tiếp." },
    ],
  },
  {
    id: "5-18",
    title: "为…所…",
    pattern: "为 (wéi) + người/vật + 所 + động từ",
    note: "Câu bị động trong văn viết: bị/được ai đó làm gì. 为 ở đây đọc wéi.",
    ex: [
      { h: "法官为这个孩子的诚实所感动。", p: "Fǎguān wéi zhège háizi de chéngshí suǒ gǎndòng.", vi: "Thẩm phán cảm động trước sự trung thực của đứa trẻ này." },
    ],
  },
];
