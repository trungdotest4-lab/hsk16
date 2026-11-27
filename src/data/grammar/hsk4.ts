import type { GrammarPoint } from "./types";

// Nguồn: "Trọng điểm ngữ pháp tiếng Trung HSK4". Đã sửa câu ví dụ sai, khôi phục
// các cặp câu đúng/sai bị mất dấu khi xuất PDF.
export const HSK4: GrammarPoint[] = [
  {
    id: "4-01",
    title: "Câu tồn hiện",
    pattern: "Nơi chốn + động từ + 着/了/bổ ngữ xu hướng + tân ngữ",
    note:
      "Diễn tả ở đâu xuất hiện, tồn tại hoặc được sắp đặt cái gì. Chủ ngữ là nơi chốn (thường có 上/里/外...), không thêm 在/从 phía trước. Tân ngữ là vật chưa xác định (一瓶花, 两本书). Không dùng với 正在/在 khi đã có 着.",
    ex: [
      { h: "前面来了一辆汽车。", p: "Qiánmiàn láile yí liàng qìchē.", vi: "Phía trước có một chiếc ô tô đi tới." },
      { h: "床上睡着一个男人。", p: "Chuáng shang shuìzhe yí ge nánrén.", vi: "Trên giường có một người đàn ông đang ngủ." },
      { h: "桌子上摆着一瓶花。", p: "Zhuōzi shang bǎizhe yì píng huā.", vi: "Trên bàn có bày một bình hoa." },
      { h: "书架上放着两本书。", p: "Shūjià shang fàngzhe liǎng běn shū.", vi: "Trên giá sách có đặt hai quyển sách." },
      { h: "房间里只有一张床。", p: "Fángjiān li zhǐ yǒu yì zhāng chuáng.", vi: "Trong phòng chỉ có một chiếc giường." },
    ],
  },
  {
    id: "4-02",
    title: "Câu chữ 把 (nâng cao)",
    pattern: "Chủ ngữ + (没/phó từ/động từ năng nguyện) + 把 + tân ngữ + động từ + thành phần khác",
    note:
      "Tân ngữ là vật xác định bị xử lý. Phó từ, phủ định và động từ năng nguyện đặt trước 把. Không dùng 把 với 有, 在, 是, 像, 觉得, 知道, 喜欢, 来, 去. Khi sau động từ có 到/在/给/成 + tân ngữ thì thường phải dùng 把.",
    ex: [
      { h: "你应该把作业做完。", p: "Nǐ yīnggāi bǎ zuòyè zuòwán.", vi: "Bạn nên làm xong bài tập." },
      { h: "我没把鸡蛋炒好。", p: "Wǒ méi bǎ jīdàn chǎohǎo.", vi: "Tôi chưa xào trứng xong." },
      { h: "请把这句话翻译成中文。", p: "Qǐng bǎ zhè jù huà fānyì chéng Zhōngwén.", vi: "Hãy dịch câu này sang tiếng Trung." },
    ],
  },
  {
    id: "4-03",
    title: "Câu bị động 被 (叫, 让, 给)",
    pattern: "Chủ ngữ + (phó từ/phủ định) + 被 + (người làm) + động từ + thành phần khác",
    note:
      "Chủ ngữ là đối tượng xác định chịu tác động. Sau động từ phải có 了/过 hoặc bổ ngữ (không dùng 着, không dùng bổ ngữ khả năng). Với 被/给 có thể bỏ người làm; với 叫/让 thì không bỏ được.",
    ex: [
      { h: "他的车被偷了。", p: "Tā de chē bèi tōu le.", vi: "Xe của anh ấy bị trộm rồi." },
      { h: "你被录取了。", p: "Nǐ bèi lùqǔ le.", vi: "Bạn được nhận rồi." },
      { h: "我的自行车叫弟弟骑走了。", p: "Wǒ de zìxíngchē jiào dìdi qízǒu le.", vi: "Xe đạp của tôi bị em trai đạp đi mất rồi." },
    ],
  },
  {
    id: "4-04",
    title: "Nghĩa mở rộng của bổ ngữ xu hướng kép",
    note:
      "起来: bắt đầu và tiếp tục; từ phân tán đến tập trung; nhớ ra. 下去: tiếp tục làm. 出来: nhận ra, phân biệt được.",
    ex: [
      { h: "大家都笑起来了。", p: "Dàjiā dōu xiào qǐlai le.", vi: "Mọi người đều bật cười." },
      { h: "你说下去，我在听。", p: "Nǐ shuō xiàqu, wǒ zài tīng.", vi: "Bạn nói tiếp đi, tôi đang nghe." },
      { h: "我听出来了，这是小王的声音。", p: "Wǒ tīng chūlai le, zhè shì Xiǎo Wáng de shēngyīn.", vi: "Tôi nghe ra rồi, đây là giọng của Tiểu Vương." },
    ],
  },
  {
    id: "4-05",
    title: "Bổ ngữ khả năng",
    pattern: "Khẳng định: V + 得 + bổ ngữ · Phủ định: V + 不 + bổ ngữ · Hỏi: V得… V不…？",
    note: "Không dùng 了, 着, 过, 把, 被 trong câu có bổ ngữ khả năng. Phủ định dạng V不… tự nhiên hơn 不能 + V.",
    ex: [
      { h: "我看得懂中文书。", p: "Wǒ kàn de dǒng Zhōngwén shū.", vi: "Tôi đọc hiểu được sách tiếng Trung." },
      { h: "他站得太远了，我看不见。", p: "Tā zhàn de tài yuǎn le, wǒ kàn bu jiàn.", vi: "Anh ấy đứng xa quá, tôi không nhìn thấy." },
      { h: "老师说的话，你听得懂听不懂？", p: "Lǎoshī shuō de huà, nǐ tīng de dǒng tīng bu dǒng?", vi: "Lời thầy giáo nói, bạn có nghe hiểu không?" },
    ],
  },
  {
    id: "4-06",
    title: "Bổ ngữ khả năng thường gặp: 动, 着, 了, 住",
    note:
      "动 (dòng): di chuyển nổi, còn sức làm. 着 (zháo): đạt được mục đích (睡不着 không ngủ được, 找不着 không tìm thấy). 了 (liǎo): làm được, hoặc làm hết. 住 (zhù): giữ chắc, nhớ được.",
    ex: [
      { h: "我们俩抬不动这张桌子。", p: "Wǒmen liǎ tái bu dòng zhè zhāng zhuōzi.", vi: "Hai chúng tôi khiêng không nổi cái bàn này." },
      { h: "走了一整天，我走不动了。", p: "Zǒule yì zhěng tiān, wǒ zǒu bu dòng le.", vi: "Đi cả ngày trời, tôi không đi nổi nữa." },
      { h: "邻居吵架，很闹，我睡不着。", p: "Línjū chǎo jià, hěn nào, wǒ shuì bu zháo.", vi: "Hàng xóm cãi nhau ồn quá, tôi không ngủ được." },
      { h: "明天有事，我去不了。", p: "Míngtiān yǒu shì, wǒ qù bu liǎo.", vi: "Ngày mai có việc, tôi không đi được." },
      { h: "菜太多了，我吃不了。", p: "Cài tài duō le, wǒ chī bu liǎo.", vi: "Thức ăn nhiều quá, tôi ăn không hết." },
      { h: "你记得住三十个人的名字吗？", p: "Nǐ jì de zhù sānshí ge rén de míngzi ma?", vi: "Bạn có nhớ được tên của ba mươi người không?" },
    ],
  },
  {
    id: "4-07",
    title: "除了…以外，都/还…",
    note: "除了A以外，都…: trừ A ra, còn lại đều... 除了A以外，还…: ngoài A ra còn...",
    ex: [
      { h: "除了小李以外，全班同学都参加晚会了。", p: "Chúle Xiǎo Lǐ yǐwài, quán bān tóngxué dōu cānjiā wǎnhuì le.", vi: "Trừ Tiểu Lý ra, cả lớp đều tham gia buổi liên hoan." },
      { h: "除了汉语以外，她还会说英语。", p: "Chúle Hànyǔ yǐwài, tā hái huì shuō Yīngyǔ.", vi: "Ngoài tiếng Trung, cô ấy còn nói được tiếng Anh." },
    ],
  },
  {
    id: "4-08",
    title: "先…再…然后…最后…",
    note: "Liệt kê thứ tự hành động: trước tiên, rồi, sau đó, cuối cùng.",
    ex: [
      { h: "她先去北京，再去福建，然后游览三亚，最后去成都。", p: "Tā xiān qù Běijīng, zài qù Fújiàn, ránhòu yóulǎn Sānyà, zuìhòu qù Chéngdū.", vi: "Cô ấy đi Bắc Kinh trước, rồi đi Phúc Kiến, sau đó du lịch Tam Á, cuối cùng đến Thành Đô." },
    ],
  },
];
