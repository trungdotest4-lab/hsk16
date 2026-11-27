import type { GrammarPoint } from "./types";

// Danh mục điểm ngữ pháp theo "Tiêu chuẩn trình độ tiếng Trung quốc tế" (国际中文教育中文水平等级标准),
// cấp 6, mục 六01–六67. Tài liệu gốc ghi cấm sao chép, nên giải thích và câu ví dụ ở đây
// đều tự viết; các mục gần nhau được gộp lại.
export const HSK6: GrammarPoint[] = [
  {
    id: "6-01",
    title: "Tiền tố và hậu tố tạo từ",
    note:
      "Tiền tố: 超- (siêu), 多- (đa), 反- (phản), 无- (không), 亚- (á, gần), 准- (sắp, chuẩn). Hậu tố: -化 (hoá), -式 (kiểu), -型 (loại), -性 (tính).",
    ex: [
      { h: "这个城市越来越现代化了。", p: "Zhège chéngshì yuè lái yuè xiàndàihuà le.", vi: "Thành phố này ngày càng hiện đại hoá." },
      { h: "这里是无烟餐厅。", p: "Zhèlǐ shì wú yān cāntīng.", vi: "Đây là nhà hàng không khói thuốc." },
      { h: "我们公司买了一台小型机器。", p: "Wǒmen gōngsī mǎile yì tái xiǎoxíng jīqì.", vi: "Công ty chúng tôi đã mua một chiếc máy cỡ nhỏ." },
    ],
  },
  {
    id: "6-02",
    title: "Đại từ chỉ định 本, 此",
    note: "Văn viết: 本 = của chính mình, nơi này (本市, 本人, 本公司). 此 = này (此事, 此处, 因此).",
    ex: [
      { h: "本人对此事不负责任。", p: "Běnrén duì cǐ shì bú fù zérèn.", vi: "Bản thân tôi không chịu trách nhiệm về việc này." },
      { h: "此处禁止停车。", p: "Cǐ chù jìnzhǐ tíng chē.", vi: "Nơi này cấm đỗ xe." },
    ],
  },
  {
    id: "6-03",
    title: "Lượng từ mới",
    note:
      "Danh lượng từ: 餐 (bữa), 串 (chùm, xâu), 滴 (giọt), 副 (đôi, cặp: găng tay, kính), 股 (luồng, sức), 集 (tập phim), 枝 (cành). Động lượng từ: 番 (một phen), 声 (một tiếng), 趟 (chuyến, lượt đi lại).",
    ex: [
      { h: "这部电视剧一共有四十集。", p: "Zhè bù diànshìjù yígòng yǒu sìshí jí.", vi: "Bộ phim truyền hình này có tất cả bốn mươi tập." },
      { h: "我今天去了两趟工厂。", p: "Wǒ jīntiān qùle liǎng tàng gōngchǎng.", vi: "Hôm nay tôi đã đi xưởng hai chuyến." },
      { h: "走之前跟我说一声。", p: "Zǒu zhīqián gēn wǒ shuō yì shēng.", vi: "Trước khi đi thì báo tôi một tiếng." },
    ],
  },
  {
    id: "6-04",
    title: "Phó từ mức độ, phạm vi: 特, 异常, 尽, 净, 一齐, 一同",
    note: "特 = rất, đặc biệt · 异常 = khác thường, cực kỳ · 尽/净 = toàn là · 一齐 = cùng lúc · 一同 = cùng nhau.",
    ex: [
      { h: "今天天气异常炎热。", p: "Jīntiān tiānqì yìcháng yánrè.", vi: "Hôm nay trời nóng khác thường." },
      { h: "桌子上净是灰。", p: "Zhuōzi shang jìng shì huī.", vi: "Trên bàn toàn là bụi." },
      { h: "大家一齐动手，很快就做完了。", p: "Dàjiā yìqí dòng shǒu, hěn kuài jiù zuòwán le.", vi: "Mọi người cùng bắt tay vào làm, rất nhanh đã xong." },
    ],
  },
  {
    id: "6-05",
    title: "Phó từ thời gian: 时时, 一时, 早晚; liên kết 便",
    note: "时时 = luôn luôn · 一时 = nhất thời, chốc lát · 早晚 = sớm muộn gì cũng · 便 = liền (văn viết của 就).",
    ex: [
      { h: "我一时想不起来他的名字。", p: "Wǒ yìshí xiǎng bu qǐlái tā de míngzi.", vi: "Nhất thời tôi không nhớ ra tên anh ấy." },
      { h: "这件事他早晚会知道的。", p: "Zhè jiàn shì tā zǎowǎn huì zhīdào de.", vi: "Chuyện này sớm muộn gì anh ấy cũng biết." },
      { h: "他一毕业便回国工作了。", p: "Tā yí bì yè biàn huí guó gōngzuò le.", vi: "Vừa tốt nghiệp anh ấy liền về nước làm việc." },
    ],
  },
  {
    id: "6-06",
    title: "Phó từ cách thức: 不禁, 赶忙, 亲眼, 特地, 特意",
    note: "不禁 = không kìm được · 赶忙 = vội vàng · 亲眼 = tận mắt · 特地/特意 = cố ý, đặc biệt vì việc đó.",
    ex: [
      { h: "听到这个消息，她不禁哭了起来。", p: "Tīngdào zhège xiāoxi, tā bùjīn kūle qǐlai.", vi: "Nghe tin này, cô ấy không kìm được bật khóc." },
      { h: "这是我亲眼看见的。", p: "Zhè shì wǒ qīnyǎn kànjiàn de.", vi: "Đây là điều tôi tận mắt nhìn thấy." },
      { h: "他特地从台北来看我。", p: "Tā tèdì cóng Táiběi lái kàn wǒ.", vi: "Anh ấy đặc biệt từ Đài Bắc đến thăm tôi." },
    ],
  },
  {
    id: "6-07",
    title: "Phó từ tình thái, ngữ khí: 仿佛, 才, 刚好, 偏, 恰好",
    note: "仿佛 = dường như · 才 (nhấn mạnh) = mới là, thì có · 刚好/恰好 = vừa đúng lúc · 偏 = cứ nhất định (trái ý người khác).",
    ex: [
      { h: "他仿佛什么都没听见。", p: "Tā fǎngfú shénme dōu méi tīngjiàn.", vi: "Anh ấy dường như chẳng nghe thấy gì." },
      { h: "我正要找他，他刚好来了。", p: "Wǒ zhèng yào zhǎo tā, tā gānghǎo lái le.", vi: "Tôi đang định tìm anh ấy thì anh ấy vừa hay đến." },
      { h: "大家都让他休息，他偏要加班。", p: "Dàjiā dōu ràng tā xiūxi, tā piān yào jiā bān.", vi: "Mọi người bảo anh ấy nghỉ, anh ấy cứ nhất định tăng ca." },
    ],
  },
  {
    id: "6-08",
    title: "Giới từ 于, 沿(着)",
    note: "于 = vào, ở (thời gian, nơi chốn, văn viết). 沿(着) = dọc theo.",
    ex: [
      { h: "他出生于1995年。", p: "Tā chūshēng yú yī jiǔ jiǔ wǔ nián.", vi: "Anh ấy sinh năm 1995." },
      { h: "你沿着这条路一直走就到了。", p: "Nǐ yánzhe zhè tiáo lù yìzhí zǒu jiù dào le.", vi: "Bạn cứ đi thẳng dọc con đường này là tới." },
    ],
  },
  {
    id: "6-09",
    title: "Giới từ 同, 与, 至于",
    note: "同/与 = cùng với, với (văn viết của 跟). 至于 = còn về (chuyển sang vấn đề khác).",
    ex: [
      { h: "你要与同事搞好关系。", p: "Nǐ yào yǔ tóngshì gǎohǎo guānxi.", vi: "Bạn phải giữ quan hệ tốt với đồng nghiệp." },
      { h: "出发时间已经定了，至于费用，还要再讨论。", p: "Chūfā shíjiān yǐjīng dìng le, zhìyú fèiyòng, hái yào zài tǎolùn.", vi: "Giờ xuất phát đã chốt, còn chi phí thì phải bàn thêm." },
    ],
  },
  {
    id: "6-10",
    title: "Giới từ 因, 除, 据",
    note: "因 = vì (văn viết). 除…(以)外 = ngoài, trừ. 据 = theo, căn cứ vào (据说, 据统计).",
    ex: [
      { h: "昨天她因病请假了。", p: "Zuótiān tā yīn bìng qǐng jià le.", vi: "Hôm qua cô ấy xin nghỉ vì ốm." },
      { h: "除他以外，所有人都来了。", p: "Chú tā yǐwài, suǒyǒu rén dōu lái le.", vi: "Trừ anh ấy ra, mọi người đều đến." },
      { h: "据说明天会下大雨。", p: "Jùshuō míngtiān huì xià dà yǔ.", vi: "Nghe nói ngày mai sẽ mưa to." },
    ],
  },
  {
    id: "6-11",
    title: "Liên từ 而, 同, 与; 不料, 可, 若",
    note: "而 = mà, và (nối tính từ, văn viết) · 同/与 = và · 不料 = không ngờ · 可 = nhưng · 若 = nếu (văn viết).",
    ex: [
      { h: "她善良而乐观。", p: "Tā shànliáng ér lèguān.", vi: "Cô ấy lương thiện và lạc quan." },
      { h: "我本想早点下班，不料老板又来了新任务。", p: "Wǒ běn xiǎng zǎo diǎn xià bān, búliào lǎobǎn yòu láile xīn rènwu.", vi: "Tôi định tan làm sớm, không ngờ sếp lại giao việc mới." },
      { h: "若你明天没空，我们就改天吧。", p: "Ruò nǐ míngtiān méi kòng, wǒmen jiù gǎitiān ba.", vi: "Nếu mai bạn không rảnh thì ta để hôm khác." },
    ],
  },
  {
    id: "6-12",
    title: "Trợ từ 所 và ngữ khí 罢了, 啦, 嘛",
    note: "所 + động từ (văn viết): 据我所知 = theo những gì tôi biết. 罢了 = chỉ... mà thôi · 啦 = 了 + 啊 · 嘛 = hiển nhiên mà, nói đi mà.",
    ex: [
      { h: "据我所知，他已经辞职了。", p: "Jù wǒ suǒ zhī, tā yǐjīng cí zhí le.", vi: "Theo tôi được biết, anh ấy đã nghỉ việc rồi." },
      { h: "别生气，我只是开个玩笑罢了。", p: "Bié shēng qì, wǒ zhǐshì kāi ge wánxiào bàle.", vi: "Đừng giận, tôi chỉ đùa thôi mà." },
      { h: "有什么事，你快说嘛！", p: "Yǒu shénme shì, nǐ kuài shuō ma!", vi: "Có chuyện gì thì nói nhanh đi mà!" },
    ],
  },
  {
    id: "6-13",
    title: "Số từ + tính từ + lượng từ",
    pattern: "一 + 大/小/长… + lượng từ + danh từ",
    note: "Chen tính từ đơn âm tiết vào giữa số và lượng từ để miêu tả.",
    ex: [
      { h: "他喝了一大杯水。", p: "Tā hēle yí dà bēi shuǐ.", vi: "Anh ấy uống một cốc nước to." },
      { h: "我只要一小碗米饭。", p: "Wǒ zhǐ yào yì xiǎo wǎn mǐfàn.", vi: "Tôi chỉ cần một bát cơm nhỏ." },
    ],
  },
  {
    id: "6-14",
    title: "Thành ngữ bốn chữ: 或A或B, 无A无B, A这A那, 左A右B",
    note:
      "或大或小 = hoặc lớn hoặc nhỏ · 无时无刻 = lúc nào cũng · 说这说那 = nói đủ thứ · 左思右想 = nghĩ đi nghĩ lại, 左看右看 = nhìn ngang nhìn dọc.",
    ex: [
      { h: "每个人都有或大或小的问题。", p: "Měi ge rén dōu yǒu huò dà huò xiǎo de wèntí.", vi: "Ai cũng có vấn đề, lớn hoặc nhỏ." },
      { h: "他总是嫌这嫌那的。", p: "Tā zǒngshì xián zhè xián nà de.", vi: "Anh ta lúc nào cũng chê cái này chê cái kia." },
      { h: "我左思右想，还是决定辞职。", p: "Wǒ zuǒ sī yòu xiǎng, háishi juédìng cí zhí.", vi: "Tôi nghĩ đi nghĩ lại, vẫn quyết định nghỉ việc." },
    ],
  },
  {
    id: "6-15",
    title: "Cụm cố định: 不怎么, 不怎么样, 好(不)容易",
    note: "不怎么 + V/Adj = không... lắm · 不怎么样 = không ra sao, bình thường · 好容易/好不容易 = đều nghĩa là \"khó khăn lắm mới\".",
    ex: [
      { h: "这件衣服不怎么好看。", p: "Zhè jiàn yīfu bù zěnme hǎokàn.", vi: "Chiếc áo này không đẹp lắm." },
      { h: "他的中文说得不怎么样。", p: "Tā de Zhōngwén shuō de bù zěnmeyàng.", vi: "Tiếng Trung của anh ấy nói không ra sao." },
      { h: "我好不容易才找到这份工作。", p: "Wǒ hǎo bù róngyì cái zhǎodào zhè fèn gōngzuò.", vi: "Tôi khó khăn lắm mới tìm được công việc này." },
    ],
  },
  {
    id: "6-16",
    title: "Cụm cố định: 那倒(也)是, 就是说, 算了",
    note: "那倒(也)是 = cái đó thì cũng đúng · (这)就是说 = nghĩa là · 算了 = thôi bỏ đi.",
    ex: [
      { h: "甲：坐地铁比较快。乙：那倒也是。", p: "Jiǎ: Zuò dìtiě bǐjiào kuài. Yǐ: Nà dào yě shì.", vi: "A: Đi tàu điện ngầm nhanh hơn. B: Cái đó thì cũng đúng." },
      { h: "这就是说，问题不在你。", p: "Zhè jiù shì shuō, wèntí bú zài nǐ.", vi: "Nghĩa là vấn đề không nằm ở bạn." },
      { h: "算了，别跟他吵了。", p: "Suàn le, bié gēn tā chǎo le.", vi: "Thôi bỏ đi, đừng cãi với anh ta nữa." },
    ],
  },
  {
    id: "6-17",
    title: "Cấu trúc A一 + lượng từ，B一 + lượng từ; 东一A，西一A",
    note: "Diễn tả lộn xộn, không đều, rải rác: 你一句我一句 = người một câu ta một câu; 东一句西一句 = nói linh tinh không trọng tâm.",
    ex: [
      { h: "大家你一句，我一句，讨论得很热闹。", p: "Dàjiā nǐ yí jù, wǒ yí jù, tǎolùn de hěn rènao.", vi: "Mọi người mỗi người một câu, bàn luận rất sôi nổi." },
      { h: "他说话东一句，西一句，没有重点。", p: "Tā shuō huà dōng yí jù, xī yí jù, méiyǒu zhòngdiǎn.", vi: "Anh ta nói chuyện linh tinh, chẳng có trọng tâm." },
    ],
  },
  {
    id: "6-18",
    title: "为了…而…",
    note: "Vì mục đích... mà làm... (而 nối mục đích với hành động).",
    ex: [
      { h: "为了这么一件小事而生气，不值得。", p: "Wèile zhème yí jiàn xiǎo shì ér shēng qì, bù zhíde.", vi: "Vì chuyện nhỏ như vậy mà nổi giận thì không đáng." },
      { h: "他为了这次考试而努力了很久。", p: "Tā wèile zhè cì kǎoshì ér nǔlìle hěn jiǔ.", vi: "Anh ấy đã nỗ lực rất lâu vì kỳ thi này." },
    ],
  },
  {
    id: "6-19",
    title: "Tân ngữ nơi chốn và tân ngữ kết quả",
    note: "Tân ngữ nơi chốn đứng ngay sau động từ (进教室, 放桌子上). Tân ngữ kết quả là thứ được tạo ra nhờ hành động (盖房子, 建食堂).",
    ex: [
      { h: "听见铃声，他马上进教室了。", p: "Tīngjiàn língshēng, tā mǎshàng jìn jiàoshì le.", vi: "Nghe tiếng chuông, anh ấy lập tức vào lớp." },
      { h: "学校正在建新食堂。", p: "Xuéxiào zhèngzài jiàn xīn shítáng.", vi: "Trường đang xây nhà ăn mới." },
    ],
  },
  {
    id: "6-20",
    title: "Bổ ngữ xu hướng nghĩa trạng thái: 下来, 下去, 起来, 过来",
    note: "下来: chuyển sang tĩnh, giảm dần · 下去: tiếp tục, giảm tiếp · 起来: cất đi, gom lại · 过来: trở lại trạng thái bình thường (tỉnh lại).",
    ex: [
      { h: "老师一进来，教室就安静下来了。", p: "Lǎoshī yí jìnlai, jiàoshì jiù ānjìng xiàlai le.", vi: "Thầy giáo vừa bước vào, lớp học liền yên lặng." },
      { h: "我们先把礼物藏起来。", p: "Wǒmen xiān bǎ lǐwù cáng qǐlai.", vi: "Chúng ta giấu quà đi trước đã." },
      { h: "他终于醒过来了。", p: "Tā zhōngyú xǐng guòlai le.", vi: "Cuối cùng anh ấy cũng tỉnh lại." },
    ],
  },
  {
    id: "6-21",
    title: "Câu 把 mang nghĩa khiến cho",
    pattern: "Chủ ngữ (nguyên nhân) + 把 + người/vật + động từ + bổ ngữ",
    note: "Chủ ngữ là nguyên nhân (có thể là vật), 把 + người bị ảnh hưởng: \"làm cho ai đó thành ra...\".",
    ex: [
      { h: "外面的声音把我吵醒了。", p: "Wàimiàn de shēngyīn bǎ wǒ chǎoxǐng le.", vi: "Tiếng ồn bên ngoài làm tôi thức giấc." },
      { h: "这双鞋把我的脚磨破了。", p: "Zhè shuāng xié bǎ wǒ de jiǎo mópò le.", vi: "Đôi giày này làm chân tôi bị phồng rộp." },
      { h: "他把大家逗得哈哈大笑。", p: "Tā bǎ dàjiā dòu de hāhā dà xiào.", vi: "Anh ấy chọc mọi người cười ha hả." },
    ],
  },
  {
    id: "6-22",
    title: "Câu bị động có 给",
    pattern: "Chủ ngữ + 被/叫/让 + người làm + 给 + động từ + thành phần khác",
    note: "给 thêm vào trước động từ, nhấn mạnh việc bị tác động, thường gặp trong khẩu ngữ.",
    ex: [
      { h: "杯子被她不小心给摔碎了。", p: "Bēizi bèi tā bù xiǎoxīn gěi shuāisuì le.", vi: "Cái cốc bị cô ấy vô ý làm vỡ rồi." },
      { h: "这件事差点儿让我给忘了。", p: "Zhè jiàn shì chàdiǎnr ràng wǒ gěi wàng le.", vi: "Chuyện này suýt nữa thì tôi quên mất." },
    ],
  },
  {
    id: "6-23",
    title: "时而…时而…, 一时…一时…",
    note: "Lúc thì... lúc thì... (thay đổi qua lại). 时而 thiên văn viết.",
    ex: [
      { h: "这儿的天气时而晴天，时而下雨。", p: "Zhèr de tiānqì shí'ér qíngtiān, shí'ér xià yǔ.", vi: "Thời tiết ở đây lúc nắng lúc mưa." },
      { h: "他的心情一时好一时坏。", p: "Tā de xīnqíng yìshí hǎo yìshí huài.", vi: "Tâm trạng anh ấy lúc tốt lúc xấu." },
    ],
  },
  {
    id: "6-24",
    title: "…便… nối tiếp hành động",
    note: "Hành động sau tiếp ngay hành động trước, văn viết của 就.",
    ex: [
      { h: "她放下电话便往医院赶。", p: "Tā fàngxià diànhuà biàn wǎng yīyuàn gǎn.", vi: "Cô ấy đặt điện thoại xuống liền vội tới bệnh viện." },
    ],
  },
  {
    id: "6-25",
    title: "Câu tăng tiến: 不但不…反而…; 不是…还…; 连…也…更…",
    note: "不但不/没…反而…: không những không... ngược lại còn... · 不是…就…，还… · 连A也…，B更…: ngay cả A còn..., B càng...",
    ex: [
      { h: "他不但不帮我，反而给我添麻烦。", p: "Tā búdàn bù bāng wǒ, fǎn'ér gěi wǒ tiān máfan.", vi: "Anh ta chẳng những không giúp, còn gây thêm phiền cho tôi." },
      { h: "不是读完就可以了，还应该写一篇总结。", p: "Bú shì dúwán jiù kěyǐ le, hái yīnggāi xiě yì piān zǒngjié.", vi: "Không phải đọc xong là được, còn phải viết một bản tổng kết." },
      { h: "连师傅也修不好，我更修不好了。", p: "Lián shīfu yě xiū bu hǎo, wǒ gèng xiū bu hǎo le.", vi: "Ngay cả sư phụ còn sửa không được, tôi càng không sửa được." },
    ],
  },
  {
    id: "6-26",
    title: "要么…，要么…",
    note: "Hoặc là... hoặc là... (chọn một trong hai).",
    ex: [
      { h: "你要么今天做完，要么明天早点来。", p: "Nǐ yàome jīntiān zuòwán, yàome míngtiān zǎo diǎn lái.", vi: "Hoặc là hôm nay làm xong, hoặc là mai đến sớm." },
    ],
  },
  {
    id: "6-27",
    title: "虽…，但/可/却/也…",
    note: "Tuy... nhưng... 虽 là dạng văn viết ngắn gọn của 虽然, đứng sau chủ ngữ.",
    ex: [
      { h: "他年纪虽小，但经验不少。", p: "Tā niánjì suī xiǎo, dàn jīngyàn bù shǎo.", vi: "Tuy còn trẻ nhưng anh ấy có nhiều kinh nghiệm." },
      { h: "她虽病了，也坚持来上班。", p: "Tā suī bìng le, yě jiānchí lái shàng bān.", vi: "Tuy bị ốm, cô ấy vẫn cố đến làm." },
    ],
  },
  {
    id: "6-28",
    title: "…，要不然/不然…",
    note: "Nếu không thì... (nêu hậu quả hoặc đưa ra phương án khác).",
    ex: [
      { h: "你要戴好安全帽，要不然会有危险。", p: "Nǐ yào dàihǎo ānquánmào, yàobùrán huì yǒu wēixiǎn.", vi: "Bạn phải đội mũ bảo hộ cẩn thận, nếu không sẽ nguy hiểm." },
      { h: "外面下雨了，不然我们明天再去吧。", p: "Wàimiàn xià yǔ le, bùrán wǒmen míngtiān zài qù ba.", vi: "Ngoài trời mưa rồi, hay là mai chúng ta hẵng đi." },
    ],
  },
  {
    id: "6-29",
    title: "凡是…，都…",
    note: "Hễ là..., đều... (không có ngoại lệ).",
    ex: [
      { h: "凡是新来的员工，都要参加安全培训。", p: "Fánshì xīn lái de yuángōng, dōu yào cānjiā ānquán péixùn.", vi: "Hễ là nhân viên mới đều phải tham gia huấn luyện an toàn." },
    ],
  },
  {
    id: "6-30",
    title: "就算/就是…，也…",
    note: "Cho dù..., cũng... (giả thiết nhượng bộ, khẩu ngữ).",
    ex: [
      { h: "就算你再忙，也要按时吃饭。", p: "Jiùsuàn nǐ zài máng, yě yào ànshí chī fàn.", vi: "Cho dù bận đến đâu, bạn cũng phải ăn đúng giờ." },
      { h: "就是明天下雨，我们也要出发。", p: "Jiùshì míngtiān xià yǔ, wǒmen yě yào chūfā.", vi: "Dù mai trời mưa, chúng ta vẫn phải xuất phát." },
    ],
  },
  {
    id: "6-31",
    title: "Câu rút gọn 不…不…",
    note: "Không A thì không B (điều kiện rút gọn): 不见不散 = không gặp không về.",
    ex: [
      { h: "明天八点，不见不散。", p: "Míngtiān bā diǎn, bú jiàn bú sàn.", vi: "8 giờ mai nhé, không gặp không về." },
      { h: "他们俩真是不打不相识。", p: "Tāmen liǎ zhēn shì bù dǎ bù xiāngshí.", vi: "Hai người họ đúng là không đánh nhau thì không quen nhau." },
    ],
  },
  {
    id: "6-32",
    title: "Nhấn mạnh với 非…不可",
    note: "Nhất định phải..., không thể không...",
    ex: [
      { h: "这件事我非问清楚不可。", p: "Zhè jiàn shì wǒ fēi wèn qīngchu bùkě.", vi: "Chuyện này tôi nhất định phải hỏi cho rõ." },
      { h: "你非要现在走不可吗？", p: "Nǐ fēi yào xiànzài zǒu bùkě ma?", vi: "Bạn nhất định phải đi ngay bây giờ sao?" },
    ],
  },
  {
    id: "6-33",
    title: "Khẩu ngữ: X到Y头上来了, X就X吧, X是X",
    note:
      "X到Y头上来了 = (việc gì đó) dồn tới tận đầu Y · X就X吧 = X thì X thôi (chấp nhận) · X是X，但… = X thì có X đấy, nhưng...",
    ex: [
      { h: "他都欺负到你头上来了，你还不说话？", p: "Tā dōu qīfu dào nǐ tóu shang lái le, nǐ hái bù shuō huà?", vi: "Anh ta bắt nạt đến tận đầu bạn rồi, bạn vẫn im sao?" },
      { h: "贵就贵吧，质量好就行。", p: "Guì jiù guì ba, zhìliàng hǎo jiù xíng.", vi: "Đắt thì đắt, chất lượng tốt là được." },
      { h: "这件衣服漂亮是漂亮，但是太贵了。", p: "Zhè jiàn yīfu piàoliang shì piàoliang, dànshì tài guì le.", vi: "Chiếc áo này đẹp thì có đẹp, nhưng đắt quá." },
    ],
  },
  {
    id: "6-34",
    title: "Khẩu ngữ: 不X不…，一X…; 好你个X; 早不X，晚不X",
    note:
      "不看不知道，一看吓一跳 = không xem thì không biết, xem rồi mới giật mình · 好你个X = (trách) giỏi cho cậu X · 早不来晚不来 = không đến sớm không đến muộn, lại đến đúng lúc này.",
    ex: [
      { h: "不看不知道，一看吓一跳。", p: "Bú kàn bù zhīdào, yí kàn xià yí tiào.", vi: "Không xem thì không biết, xem rồi mới giật mình." },
      { h: "好你个小王，一点儿忙都不帮！", p: "Hǎo nǐ ge Xiǎo Wáng, yìdiǎnr máng dōu bù bāng!", vi: "Giỏi cho cậu Tiểu Vương, chẳng giúp chút nào!" },
      { h: "早不下雨，晚不下雨，偏偏这时候下雨。", p: "Zǎo bú xià yǔ, wǎn bú xià yǔ, piānpiān zhè shíhou xià yǔ.", vi: "Không mưa sớm không mưa muộn, lại mưa đúng lúc này." },
    ],
  },
  {
    id: "6-35",
    title: "Khẩu ngữ: 看把…X得; 放着X不Y; X来X去",
    note:
      "看把他乐得 = xem cậu ta vui chưa kìa · 放着X不Y = có X mà không Y (lại đi làm việc khác) · X来X去 = làm đi làm lại (mà vẫn không được).",
    ex: [
      { h: "看把他高兴得！", p: "Kàn bǎ tā gāoxìng de!", vi: "Xem cậu ấy vui chưa kìa!" },
      { h: "他放着好好的工作不做，非要去外面闯。", p: "Tā fàngzhe hǎohāo de gōngzuò bú zuò, fēi yào qù wàimiàn chuǎng.", vi: "Có việc tốt mà không làm, anh ta cứ nhất định ra ngoài lăn lộn." },
      { h: "说来说去，还是没有结果。", p: "Shuō lái shuō qù, háishi méiyǒu jiéguǒ.", vi: "Nói đi nói lại, vẫn chẳng có kết quả." },
    ],
  },
  {
    id: "6-36",
    title: "Khẩu ngữ: X了就X了; 这也不X，那也不Y; V什么是什么",
    note: "X了就X了 = X rồi thì thôi, có gì to tát · 这也不…那也不… = cái này cũng không, cái kia cũng không · 你说什么是什么 = bạn nói sao thì vậy.",
    ex: [
      { h: "坏了就坏了，再买一个吧。", p: "Huài le jiù huài le, zài mǎi yí ge ba.", vi: "Hỏng thì thôi, mua cái khác đi." },
      { h: "这也不吃，那也不喝，身体怎么会好？", p: "Zhè yě bù chī, nà yě bù hē, shēntǐ zěnme huì hǎo?", vi: "Cái này không ăn, cái kia không uống, sức khỏe sao mà tốt được?" },
      { h: "行啊，你说什么是什么。", p: "Xíng a, nǐ shuō shénme shì shénme.", vi: "Được thôi, bạn nói sao thì vậy." },
    ],
  },
];
