import type { GrammarPoint } from "./types";

// Nguồn: "Ôn tập ngữ pháp HSK3" (Hoa Ngữ Nhất Tâm). Tài liệu gốc chỉ có chữ Hán;
// pinyin và nghĩa tiếng Việt do người soạn bổ sung, đã sửa các câu ví dụ sai.
export const HSK3: GrammarPoint[] = [
  {
    id: "3-01",
    title: "Bổ ngữ kết quả",
    pattern: "Động từ + bổ ngữ kết quả (到/好/完/懂/见...) + tân ngữ",
    note: "Nói rõ kết quả của hành động. Phủ định: 没(有) + động từ + bổ ngữ. Hỏi: …了吗？/ …了没有？",
    ex: [
      { h: "我找到你的眼镜了！", p: "Wǒ zhǎodào nǐ de yǎnjìng le!", vi: "Tôi tìm thấy kính của bạn rồi!" },
      { h: "我没做完今天的作业。", p: "Wǒ méi zuòwán jīntiān de zuòyè.", vi: "Tôi chưa làm xong bài tập hôm nay." },
      { h: "妈妈做好今天的晚饭了没有？", p: "Māma zuòhǎo jīntiān de wǎnfàn le méiyǒu?", vi: "Mẹ đã nấu xong cơm tối hôm nay chưa?" },
    ],
  },
  {
    id: "3-02",
    title: "Bổ ngữ trạng thái (trình độ)",
    pattern: "Động từ + 得 + tính từ · (Động từ) + tân ngữ + động từ + 得 + tính từ",
    note: "Đánh giá mức độ của hành động. Có tân ngữ thì phải lặp lại động từ (động từ đầu có thể bỏ). Phủ định: 得 + 不 + tính từ.",
    ex: [
      { h: "他跑得很快。", p: "Tā pǎo de hěn kuài.", vi: "Anh ấy chạy rất nhanh." },
      { h: "我妈妈做中国菜做得特别好吃。", p: "Wǒ māma zuò Zhōngguó cài zuò de tèbié hǎochī.", vi: "Mẹ tôi nấu món Trung Quốc rất ngon." },
      { h: "我跑得不快。", p: "Wǒ pǎo de bú kuài.", vi: "Tôi chạy không nhanh." },
      { h: "你跑得快不快？", p: "Nǐ pǎo de kuài bu kuài?", vi: "Bạn chạy có nhanh không?" },
    ],
  },
  {
    id: "3-03",
    title: "Bổ ngữ khả năng",
    pattern: "Động từ + 得/不 + bổ ngữ",
    note: "Nói hành động có làm được hay không. Hỏi bằng cách ghép khẳng định và phủ định: 找得到找不到？",
    ex: [
      { h: "我看得清楚你写的汉字。", p: "Wǒ kàn de qīngchu nǐ xiě de Hànzì.", vi: "Tôi nhìn rõ được chữ Hán bạn viết." },
      { h: "我找不到我的手机了。", p: "Wǒ zhǎo bu dào wǒ de shǒujī le.", vi: "Tôi không tìm thấy điện thoại của mình." },
      { h: "你找得到找不到我的眼镜？", p: "Nǐ zhǎo de dào zhǎo bu dào wǒ de yǎnjìng?", vi: "Bạn có tìm được kính của tôi không?" },
    ],
  },
  {
    id: "3-04",
    title: "Bổ ngữ xu hướng đơn: 来, 去",
    pattern: "Động từ + 来/去 · Động từ + nơi chốn + 来/去",
    note: "来: hướng về phía người nói. 去: rời xa người nói. Tân ngữ chỉ nơi chốn phải đứng trước 来/去.",
    ex: [
      { h: "我回来了。", p: "Wǒ huílai le.", vi: "Tôi về rồi đây." },
      { h: "我回家去了。", p: "Wǒ huí jiā qu le.", vi: "Tôi về nhà đây." },
      { h: "我带作业来了。", p: "Wǒ dài zuòyè lai le.", vi: "Tôi mang bài tập đến rồi." },
    ],
  },
  {
    id: "3-05",
    title: "Bổ ngữ xu hướng kép",
    pattern: "Động từ + 上/下/进/出/回/过/起 + (nơi chốn) + 来/去",
    note: "Kết hợp hướng chuyển động (lên, xuống, vào, ra, về, qua, dậy) với 来/去. Nơi chốn chen vào giữa: 走回家去.",
    ex: [
      { h: "他们走回来了。", p: "Tāmen zǒu huílai le.", vi: "Họ đi bộ về rồi." },
      { h: "明天你们坐公共汽车回学校来吧。", p: "Míngtiān nǐmen zuò gōnggòng qìchē huí xuéxiào lai ba.", vi: "Ngày mai các bạn đi xe buýt về trường nhé." },
      { h: "我带过来你的衣服了。", p: "Wǒ dài guòlai nǐ de yīfu le.", vi: "Tôi mang quần áo của bạn qua rồi." },
    ],
  },
  {
    id: "3-06",
    title: "Nghĩa mở rộng của 出来, 下来, 起来",
    note: "出来: làm xuất hiện, nhận ra. 下来: chuyển từ động sang tĩnh, nhanh sang chậm. 起来: nhớ lại; 看起来 = trông có vẻ.",
    ex: [
      { h: "我写的汉字你能看出来吗？", p: "Wǒ xiě de Hànzì nǐ néng kàn chūlai ma?", vi: "Chữ Hán tôi viết bạn có đọc ra không?" },
      { h: "那辆车越开越慢，现在停下来了。", p: "Nà liàng chē yuè kāi yuè màn, xiànzài tíng xiàlai le.", vi: "Chiếc xe đó càng chạy càng chậm, giờ đã dừng lại rồi." },
      { h: "你能想起来我是谁吗？", p: "Nǐ néng xiǎng qǐlai wǒ shì shéi ma?", vi: "Bạn có nhớ ra tôi là ai không?" },
      { h: "你穿这条裙子看起来像一个小女孩。", p: "Nǐ chuān zhè tiáo qúnzi kàn qǐlai xiàng yí ge xiǎo nǚhái.", vi: "Bạn mặc chiếc váy này trông như một cô bé." },
    ],
  },
  {
    id: "3-07",
    title: "Bổ ngữ thời lượng",
    pattern: "Động từ + 了 + khoảng thời gian + (tân ngữ) · …+ 了 (vẫn đang tiếp tục)",
    note: "Hành động kéo dài bao lâu. Thêm 了 ở cuối câu khi hành động vẫn còn tiếp tục đến hiện tại.",
    ex: [
      { h: "我学了三年汉语。", p: "Wǒ xuéle sān nián Hànyǔ.", vi: "Tôi đã học tiếng Trung ba năm." },
      { h: "我们唱了两个小时歌。", p: "Wǒmen chàngle liǎng ge xiǎoshí gē.", vi: "Chúng tôi đã hát hai tiếng đồng hồ." },
      { h: "我读了半个小时书了。", p: "Wǒ dúle bàn ge xiǎoshí shū le.", vi: "Tôi đã đọc sách được nửa tiếng rồi (và vẫn đang đọc)." },
    ],
  },
  {
    id: "3-08",
    title: "Giới từ 给, 跟, 对",
    pattern: "给 + người + động từ · A 跟 B (一起) + động từ · A 对 B + nhận xét",
    note: "给: làm gì cho ai. 跟: cùng với ai (giống 和). 对: đối với, đối xử với.",
    ex: [
      { h: "我给爸爸做晚饭。", p: "Wǒ gěi bàba zuò wǎnfàn.", vi: "Tôi nấu cơm tối cho bố." },
      { h: "每天我都跟他们一起吃饭。", p: "Měi tiān wǒ dōu gēn tāmen yìqǐ chī fàn.", vi: "Ngày nào tôi cũng ăn cơm cùng họ." },
      { h: "他对我非常好。", p: "Tā duì wǒ fēicháng hǎo.", vi: "Anh ấy đối xử với tôi rất tốt." },
      { h: "喝啤酒对身体没什么好处。", p: "Hē píjiǔ duì shēntǐ méi shénme hǎochu.", vi: "Uống bia chẳng có lợi gì cho sức khỏe." },
    ],
  },
  {
    id: "3-09",
    title: "Câu bị động với 被",
    pattern: "Chủ ngữ + 被 (让/叫) + người làm + động từ + thành phần khác",
    note: "Diễn tả bị, được. Sau động từ phải có thành phần khác (了, bổ ngữ...).",
    ex: [
      { h: "我被爸爸打了。", p: "Wǒ bèi bàba dǎ le.", vi: "Tôi bị bố đánh." },
      { h: "我的钱被谁拿走了？", p: "Wǒ de qián bèi shéi názǒu le?", vi: "Tiền của tôi bị ai lấy mất rồi?" },
    ],
  },
  {
    id: "3-10",
    title: "Câu chữ 把",
    pattern: "Chủ ngữ + 把 + tân ngữ + động từ + thành phần khác",
    note:
      "Nhấn mạnh việc xử lý một vật xác định. Thành phần khác có thể là: 了, kết quả (洗干净), vị trí (放到冰箱里), người nhận (还给哥哥), xu hướng (拿过来).",
    ex: [
      { h: "我把你的房间打扫了。", p: "Wǒ bǎ nǐ de fángjiān dǎsǎo le.", vi: "Tôi đã dọn phòng của bạn rồi." },
      { h: "你把水果放到冰箱里吧。", p: "Nǐ bǎ shuǐguǒ fàngdào bīngxiāng li ba.", vi: "Bạn để hoa quả vào tủ lạnh đi." },
      { h: "我把钱还给哥哥了。", p: "Wǒ bǎ qián huán gěi gēge le.", vi: "Tôi đã trả tiền cho anh trai rồi." },
      { h: "你把水果洗干净吧。", p: "Nǐ bǎ shuǐguǒ xǐ gānjìng ba.", vi: "Bạn rửa sạch hoa quả đi." },
      { h: "你把水果拿过来。", p: "Nǐ bǎ shuǐguǒ ná guòlai.", vi: "Bạn mang hoa quả lại đây." },
    ],
  },
  {
    id: "3-11",
    title: "Phó từ mức độ và 极了",
    pattern: "很/非常/特别/真/不太/有点儿 + tính từ · tính từ + 极了",
    note: "有点儿 thường mang ý không hài lòng. 极了 đặt sau tính từ, nghĩa là \"cực kỳ\".",
    ex: [
      { h: "我累极了。", p: "Wǒ lèi jí le.", vi: "Tôi mệt cực kỳ." },
      { h: "她漂亮极了。", p: "Tā piàoliang jí le.", vi: "Cô ấy cực kỳ xinh đẹp." },
    ],
  },
  {
    id: "3-12",
    title: "越 A 越 B và 越来越",
    note: "越A越B: B thay đổi theo A (càng... càng...). 越来越 + tính từ: ngày càng...",
    ex: [
      { h: "那辆车越跑越快。", p: "Nà liàng chē yuè pǎo yuè kuài.", vi: "Chiếc xe đó càng chạy càng nhanh." },
      { h: "山太高了，我越爬越累。", p: "Shān tài gāo le, wǒ yuè pá yuè lèi.", vi: "Núi cao quá, tôi càng leo càng mệt." },
      { h: "我越来越喜欢学汉语。", p: "Wǒ yuè lái yuè xǐhuan xué Hànyǔ.", vi: "Tôi ngày càng thích học tiếng Trung." },
      { h: "天气越来越冷。", p: "Tiānqì yuè lái yuè lěng.", vi: "Thời tiết ngày càng lạnh." },
    ],
  },
  {
    id: "3-13",
    title: "又…又… và 一边…一边…",
    note: "又 + tính từ + 又 + tính từ: vừa... vừa... (hai đặc điểm). 一边 + động từ + 一边 + động từ: vừa làm A vừa làm B.",
    ex: [
      { h: "我的妹妹又聪明又可爱。", p: "Wǒ de mèimei yòu cōngming yòu kě'ài.", vi: "Em gái tôi vừa thông minh vừa đáng yêu." },
      { h: "今天的作业又多又难。", p: "Jīntiān de zuòyè yòu duō yòu nán.", vi: "Bài tập hôm nay vừa nhiều vừa khó." },
      { h: "我女朋友一边说一边笑。", p: "Wǒ nǚpéngyou yìbiān shuō yìbiān xiào.", vi: "Bạn gái tôi vừa nói vừa cười." },
    ],
  },
  {
    id: "3-14",
    title: "Hai hành động liên tiếp: V1 了 (O) 就 V2",
    note: "Làm xong việc thứ nhất là làm ngay việc thứ hai.",
    ex: [
      { h: "我回了家就睡觉。", p: "Wǒ huíle jiā jiù shuì jiào.", vi: "Tôi về nhà là đi ngủ." },
      { h: "我妈妈每天晚上吃了饭就看电视。", p: "Wǒ māma měi tiān wǎnshang chīle fàn jiù kàn diànshì.", vi: "Mẹ tôi tối nào ăn cơm xong cũng xem tivi." },
    ],
  },
  {
    id: "3-15",
    title: "着: câu tồn tại và hai hành động đồng thời",
    pattern: "Nơi chốn + động từ + 着 + số lượng + danh từ · V1 + 着 + V2",
    note: "Nơi chốn + V着 + vật: ở đâu có cái gì. V1着 + V2: làm V2 trong trạng thái V1. V + 着: trạng thái kéo dài.",
    ex: [
      { h: "桌子上放着一杯咖啡。", p: "Zhuōzi shang fàngzhe yì bēi kāfēi.", vi: "Trên bàn có đặt một cốc cà phê." },
      { h: "我看着电视做作业。", p: "Wǒ kànzhe diànshì zuò zuòyè.", vi: "Tôi vừa xem tivi vừa làm bài tập." },
      { h: "我站着等她。", p: "Wǒ zhànzhe děng tā.", vi: "Tôi đứng đợi cô ấy." },
      { h: "门开着呢。", p: "Mén kāizhe ne.", vi: "Cửa đang mở." },
    ],
  },
  {
    id: "3-16",
    title: "对…感兴趣",
    pattern: "Chủ ngữ + 对 + sự vật + 感兴趣 / 有兴趣",
    note: "Có hứng thú với cái gì.",
    ex: [
      { h: "我对音乐很感兴趣。", p: "Wǒ duì yīnyuè hěn gǎn xìngqù.", vi: "Tôi rất có hứng thú với âm nhạc." },
      { h: "他对中国历史有兴趣。", p: "Tā duì Zhōngguó lìshǐ yǒu xìngqù.", vi: "Anh ấy có hứng thú với lịch sử Trung Quốc." },
    ],
  },
  {
    id: "3-17",
    title: "又 và 再",
    note: "又 + V: lặp lại, đã xảy ra rồi. 再 + V: lặp lại, chưa xảy ra.",
    ex: [
      { h: "昨天吃面条，今天又吃面条。", p: "Zuótiān chī miàntiáo, jīntiān yòu chī miàntiáo.", vi: "Hôm qua ăn mì, hôm nay lại ăn mì." },
      { h: "今天学汉语，明天再学汉语。", p: "Jīntiān xué Hànyǔ, míngtiān zài xué Hànyǔ.", vi: "Hôm nay học tiếng Trung, mai lại học tiếp." },
    ],
  },
  {
    id: "3-18",
    title: "Câu so sánh",
    pattern: "A 比 B + tính từ (+ 多了/得多/一点儿/số lượng) · A 没有 B (那么) + tính từ · A 跟 B 一样 (+ tính từ)",
    note: "So sánh hơn dùng 比, so sánh kém dùng 没有, so sánh bằng dùng 跟…一样.",
    ex: [
      { h: "她学得比我好一些。", p: "Tā xué de bǐ wǒ hǎo yìxiē.", vi: "Cô ấy học giỏi hơn tôi một chút." },
      { h: "今天的生词比昨天的多得多。", p: "Jīntiān de shēngcí bǐ zuótiān de duō de duō.", vi: "Từ mới hôm nay nhiều hơn hôm qua nhiều." },
      { h: "今天的西瓜比昨天贵两块钱。", p: "Jīntiān de xīguā bǐ zuótiān guì liǎng kuài qián.", vi: "Dưa hấu hôm nay đắt hơn hôm qua 2 đồng." },
      { h: "我没有我妹妹那么漂亮。", p: "Wǒ méiyǒu wǒ mèimei nàme piàoliang.", vi: "Tôi không xinh bằng em gái tôi." },
      { h: "今天的作业跟昨天一样难。", p: "Jīntiān de zuòyè gēn zuótiān yíyàng nán.", vi: "Bài tập hôm nay khó như hôm qua." },
    ],
  },
  {
    id: "3-19",
    title: "才 và 就",
    note: "才 + V: muộn, chậm, khó khăn (mới). 就 + V (了): sớm, nhanh, thuận lợi (đã, là).",
    ex: [
      { h: "我每天八点起床，今天我九点才起床。", p: "Wǒ měi tiān bā diǎn qǐ chuáng, jīntiān wǒ jiǔ diǎn cái qǐ chuáng.", vi: "Mọi ngày tôi dậy lúc 8 giờ, hôm nay 9 giờ mới dậy." },
      { h: "我每天八点起床，今天我七点就起床了。", p: "Wǒ měi tiān bā diǎn qǐ chuáng, jīntiān wǒ qī diǎn jiù qǐ chuáng le.", vi: "Mọi ngày tôi dậy lúc 8 giờ, hôm nay 7 giờ đã dậy rồi." },
    ],
  },
  {
    id: "3-20",
    title: "Thứ tự hành động: 先…再…然后…",
    note: "先 trước tiên, 再 rồi, 然后 sau đó.",
    ex: [
      { h: "你先吃饭，再去商店买点儿水果，然后回家做作业。", p: "Nǐ xiān chī fàn, zài qù shāngdiàn mǎi diǎnr shuǐguǒ, ránhòu huí jiā zuò zuòyè.", vi: "Bạn ăn cơm trước, rồi ra cửa hàng mua ít hoa quả, sau đó về nhà làm bài tập." },
    ],
  },
  {
    id: "3-21",
    title: "除了…(以外)，都/还/也…",
    note: "除了A，都…: trừ A ra, còn lại đều... (loại A ra). 除了A，还/也…: ngoài A ra còn... (tính cả A).",
    ex: [
      { h: "除了游泳以外，什么运动我都会。", p: "Chúle yóuyǒng yǐwài, shénme yùndòng wǒ dōu huì.", vi: "Trừ bơi ra, môn thể thao nào tôi cũng biết." },
      { h: "除了汉语以外，我也会说英语。", p: "Chúle Hànyǔ yǐwài, wǒ yě huì shuō Yīngyǔ.", vi: "Ngoài tiếng Trung, tôi còn nói được tiếng Anh." },
      { h: "除了学习，我还在一个饭馆洗碗。", p: "Chúle xuéxí, wǒ hái zài yí ge fànguǎn xǐ wǎn.", vi: "Ngoài việc học, tôi còn rửa bát ở một quán ăn." },
    ],
  },
  {
    id: "3-22",
    title: "Câu điều kiện 如果…就…, 只要…就…",
    note: "如果…(的话)，就…: nếu... thì... 只要…就…: chỉ cần... thì...",
    ex: [
      { h: "如果有钱的话，我就给你买一个新手机。", p: "Rúguǒ yǒu qián dehuà, wǒ jiù gěi nǐ mǎi yí ge xīn shǒujī.", vi: "Nếu có tiền, tôi sẽ mua cho bạn một chiếc điện thoại mới." },
      { h: "只要有时间，我就跟你去旅游。", p: "Zhǐyào yǒu shíjiān, wǒ jiù gēn nǐ qù lǚyóu.", vi: "Chỉ cần có thời gian, tôi sẽ đi du lịch cùng bạn." },
    ],
  },
  {
    id: "3-23",
    title: "Lặp động từ và lặp tính từ",
    pattern: "Động từ: AA, A一A, ABAB · Tính từ: AA的, AABB",
    note: "Lặp động từ làm nghĩa nhẹ đi (thử, một chút). Lặp tính từ làm nghĩa mạnh lên (rất).",
    ex: [
      { h: "你看看这本书，觉得怎么样？", p: "Nǐ kànkan zhè běn shū, juéde zěnmeyàng?", vi: "Bạn xem thử quyển sách này, thấy thế nào?" },
      { h: "可以介绍我们认识认识吗？", p: "Kěyǐ jièshào wǒmen rènshi rènshi ma?", vi: "Có thể giới thiệu cho chúng tôi làm quen không?" },
      { h: "她头发长长的，眼睛大大的。", p: "Tā tóufa chángcháng de, yǎnjing dàdà de.", vi: "Tóc cô ấy dài dài, mắt to tròn." },
      { h: "他高高兴兴地告诉我，他考上大学了。", p: "Tā gāogāoxìngxìng de gàosu wǒ, tā kǎoshàng dàxué le.", vi: "Anh ấy vui vẻ báo với tôi là đã đỗ đại học." },
    ],
  },
  {
    id: "3-24",
    title: "关于 + danh từ",
    note: "关于: về (vấn đề gì). Dẫn ra đối tượng muốn nói đến.",
    ex: [
      { h: "我很喜欢看关于中国历史的电影。", p: "Wǒ hěn xǐhuan kàn guānyú Zhōngguó lìshǐ de diànyǐng.", vi: "Tôi rất thích xem phim về lịch sử Trung Quốc." },
      { h: "关于出国留学的事，我还没想好呢。", p: "Guānyú chū guó liúxué de shì, wǒ hái méi xiǎnghǎo ne.", vi: "Chuyện đi du học, tôi vẫn chưa nghĩ kỹ." },
    ],
  },
  {
    id: "3-25",
    title: "Sắp xảy ra: 要/快要/就要…了",
    note: "Việc gì đó sắp xảy ra. Trước 就要 có thể có từ chỉ thời gian; 快要 thì không.",
    ex: [
      { h: "快要下雨了，我们快回去吧！", p: "Kuài yào xià yǔ le, wǒmen kuài huíqu ba!", vi: "Sắp mưa rồi, chúng ta mau về thôi!" },
      { h: "你马上就要考大学了，不要一直玩电脑游戏了。", p: "Nǐ mǎshàng jiù yào kǎo dàxué le, búyào yìzhí wán diànnǎo yóuxì le.", vi: "Bạn sắp thi đại học rồi, đừng chơi game máy tính suốt nữa." },
    ],
  },
  {
    id: "3-26",
    title: "都…了",
    note: "Nhấn mạnh (đã đến mức này rồi), thường kèm thái độ không hài lòng.",
    ex: [
      { h: "我都七十岁了。", p: "Wǒ dōu qīshí suì le.", vi: "Tôi đã 70 tuổi rồi đấy." },
      { h: "快点儿，我都等你半个小时了。", p: "Kuài diǎnr, wǒ dōu děng nǐ bàn ge xiǎoshí le.", vi: "Nhanh lên, tôi đợi bạn nửa tiếng rồi đấy." },
    ],
  },
  {
    id: "3-27",
    title: "过: kinh nghiệm đã từng",
    note: "V + 过: đã từng làm. Phủ định: 没 + V + 过.",
    ex: [
      { h: "我看过这个电影。", p: "Wǒ kànguo zhège diànyǐng.", vi: "Tôi đã xem bộ phim này rồi." },
      { h: "你去过中国没有？", p: "Nǐ qùguo Zhōngguó méiyǒu?", vi: "Bạn đã từng đến Trung Quốc chưa?" },
    ],
  },
  {
    id: "3-28",
    title: "不要/别…了",
    note: "Khuyên dừng một việc đang làm: đừng... nữa.",
    ex: [
      { h: "我们别跑了，我累极了。", p: "Wǒmen bié pǎo le, wǒ lèi jí le.", vi: "Chúng ta đừng chạy nữa, tôi mệt lắm rồi." },
      { h: "不要看电视了，好好复习吧！", p: "Búyào kàn diànshì le, hǎohǎo fùxí ba!", vi: "Đừng xem tivi nữa, ôn bài cho tử tế đi!" },
    ],
  },
  {
    id: "3-29",
    title: "Nhấn mạnh với 是…的",
    note: "Nhấn mạnh thời gian, địa điểm, cách thức hoặc chủ sở hữu.",
    ex: [
      { h: "这个礼物，我是在机场买的。", p: "Zhège lǐwù, wǒ shì zài jīchǎng mǎi de.", vi: "Món quà này tôi mua ở sân bay." },
      { h: "我是坐飞机来的。", p: "Wǒ shì zuò fēijī lái de.", vi: "Tôi đến bằng máy bay." },
      { h: "这只狗是我的。", p: "Zhè zhī gǒu shì wǒ de.", vi: "Con chó này là của tôi." },
    ],
  },
  {
    id: "3-30",
    title: "Phủ định hoàn toàn: 一…也/都不(没)…",
    pattern: "一 + lượng từ + danh từ + 也/都 + 不/没 · 一点儿 + 也/都 + 不 + tính từ",
    note: "Nhấn mạnh \"một chút cũng không\", \"không một...nào\".",
    ex: [
      { h: "我一个面包也不想吃。", p: "Wǒ yí ge miànbāo yě bù xiǎng chī.", vi: "Tôi không muốn ăn cái bánh mì nào cả." },
      { h: "他一点儿咖啡都没喝就走了。", p: "Tā yìdiǎnr kāfēi dōu méi hē jiù zǒu le.", vi: "Anh ấy chưa uống chút cà phê nào đã đi rồi." },
      { h: "我一点儿也不累。", p: "Wǒ yìdiǎnr yě bú lèi.", vi: "Tôi chẳng mệt chút nào." },
    ],
  },
  {
    id: "3-31",
    title: "Câu hỏi tu từ 能…吗？",
    note: "能 + phủ định + 吗 → ý khẳng định. 能 + khẳng định + 吗 → ý phủ định.",
    ex: [
      { h: "你每天不运动，能不胖吗？", p: "Nǐ měi tiān bú yùndòng, néng bú pàng ma?", vi: "Ngày nào bạn cũng không vận động, sao mà không béo được?" },
      { h: "你不喜欢学习，能学好吗？", p: "Nǐ bù xǐhuan xuéxí, néng xuéhǎo ma?", vi: "Bạn không thích học thì học giỏi sao được?" },
    ],
  },
  {
    id: "3-32",
    title: "还是 và 或者",
    note: "还是 (hay là): dùng trong câu hỏi. 或者 (hoặc): dùng trong câu trần thuật.",
    ex: [
      { h: "你喜欢茶还是咖啡？", p: "Nǐ xǐhuan chá háishi kāfēi?", vi: "Bạn thích trà hay cà phê?" },
      { h: "茶或者咖啡他都喜欢喝。", p: "Chá huòzhě kāfēi tā dōu xǐhuan hē.", vi: "Trà hay cà phê anh ấy đều thích uống." },
    ],
  },
  {
    id: "3-33",
    title: "Số ước lượng",
    pattern: "Số + lượng từ + 左右 · Hai số liền nhau + lượng từ",
    note: "左右: khoảng, chừng. Hai số liền nhau (三四, 七八) cũng chỉ số ước lượng.",
    ex: [
      { h: "我们学校有一百人左右。", p: "Wǒmen xuéxiào yǒu yìbǎi rén zuǒyòu.", vi: "Trường chúng tôi có khoảng một trăm người." },
      { h: "这个手表三四百块。", p: "Zhège shǒubiǎo sān sì bǎi kuài.", vi: "Chiếc đồng hồ này khoảng ba bốn trăm đồng." },
    ],
  },
  {
    id: "3-34",
    title: "Đại từ nghi vấn dùng linh hoạt",
    note:
      "Hai đại từ nghi vấn giống nhau nối bằng 就: ai/gì/đâu... thì cái đó. 谁/什么/哪儿 + 都: tất cả, bất kỳ. 什么 còn thay cho sự vật không xác định.",
    ex: [
      { h: "你去哪儿我就去哪儿。", p: "Nǐ qù nǎr wǒ jiù qù nǎr.", vi: "Bạn đi đâu tôi đi đó." },
      { h: "想吃什么就吃什么。", p: "Xiǎng chī shénme jiù chī shénme.", vi: "Muốn ăn gì thì ăn nấy." },
      { h: "谁都喜欢小李。", p: "Shéi dōu xǐhuan Xiǎo Lǐ.", vi: "Ai cũng thích Tiểu Lý." },
      { h: "我哪儿都不想去。", p: "Wǒ nǎr dōu bù xiǎng qù.", vi: "Tôi chẳng muốn đi đâu cả." },
      { h: "今天有什么好看的电影吗？", p: "Jīntiān yǒu shénme hǎokàn de diànyǐng ma?", vi: "Hôm nay có phim gì hay không?" },
    ],
  },
];
