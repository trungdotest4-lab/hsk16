// Kiểm lõi bản macOS (Sources/Core.swift). Chạy bằng mac/test.sh.
// Đáp án tách cụm và giải mã lấy từ app/test-vectors.json (sinh từ lib/lookup.mjs), giống bộ ca của bản Windows.
import Foundation

var fails = 0
func check(_ cond: Bool, _ msg: String) {
  print(cond ? "ĐẠT    \(msg)" : "TRƯỢT  \(msg)")
  if !cond { fails += 1 }
}

func fmt(_ segs: [Seg]) -> String {
  segs.map { s in s.hits.map { "\(s.text)=\($0[0].vi)" } ?? "[\(s.text)]" }.joined(separator: " | ")
}

@main
enum Tests {
  static func main() throws {
    let root = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : FileManager.default.currentDirectoryPath
    let vData = try Data(contentsOf: URL(fileURLWithPath: root + "/app/test-vectors.json"))
    let v = try JSONSerialization.jsonObject(with: vData) as! [String: Any]

    // 1. Từ điển thật và từ điển thu nhỏ của bộ ca
    let real = try Dict.load(path: root + "/data/dict-tc-offline.json")
    check(real.count >= (v["dictCount"] as! Int) && real.map["鋁板"] != nil, "nạp từ điển thật: \(real.count) mục, maxLen \(real.maxLen)")
    let miniRaw = v["miniDict"] as! [String: Any]
    let miniJson = try JSONSerialization.data(withJSONObject: miniRaw)
    let mini = Dict(map: try JSONDecoder().decode([String: [DictEntry]].self, from: miniJson), maxLen: v["maxLen"] as! Int)

    // 2. Giải mã chuỗi AutoCAD
    for c in v["decode"] as! [[String: String]] {
      let got = cadDecodeEscapes(c["input"]!)
      check(got == c["expect"]!, "giải mã \(c["label"]!): '\(got)'")
    }

    // 3. Tách cụm: phải giống hệt lib/lookup.mjs
    for c in v["segment"] as! [[String: String]] {
      check(fmt(cadSegment(mini, c["input"]!)) == c["expect"]!, "tách '\(c["input"]!)'")
    }
    let first = (v["segment"] as! [[String: String]])[0]
    check(fmt(cadSegment(real, first["input"]!)) == first["expect"]!, "từ điển thật tách giống bộ ca")
    var shrunk = mini.map
    shrunk.removeValue(forKey: "鋁板")
    check(fmt(cadSegment(Dict(map: shrunk, maxLen: mini.maxLen), first["input"]!)) != first["expect"]!, "đối chứng: bỏ 鋁板 khỏi từ điển thì kết quả phải khác")
    check(Han.isHan("𠀋") && Han.isHan("々") && !Han.isHan("A") && !Han.isHan("ㄅ"), "nhận chữ Hán: cả chữ ngoài BMP (𠀋), không nhận chữ Latin và zhuyin")

    // 4. Bảng tra: gộp chữ chưa có nghĩa liền nhau (ca trong ảnh chụp: 牆底部高程+536.5)
    let ov = v["overlay"] as! [String: Any]
    let rows = cadRows(cadSegment(mini, ov["note"] as! String))
    check(rows.map { $0.hits == nil ? "[\($0.text)]" : $0.text }.joined(separator: " ") == "[牆底部] 高 [程]", "bảng tra '\(ov["note"]!)': \(rows.map { $0.text })")

    // 5. Prompt và DeepSeek
    let segs = cadSegment(mini, first["input"]!)
    let prompt = cadPrompt(first["input"]!, segs)
    check(prompt.contains("鋁板 = Tấm nhôm, nhôm tấm") && prompt.hasSuffix("Đoạn cần dịch:\n" + first["input"]!), "prompt có bảng thuật ngữ và đoạn cần dịch")
    check(cadPrompt("x", []).contains("Thuật ngữ phải dùng đúng:\n(không có)"), "prompt không có thuật ngữ thì ghi (không có)")
    let body = try JSONSerialization.jsonObject(with: cadDeepSeekBody(model: "deepseek-flash", prompt: prompt)) as! [String: Any]
    let msgs = body["messages"] as! [[String: String]]
    check(msgs.count == 1 && msgs[0]["role"] == "user" && msgs[0]["content"] == prompt, "yêu cầu DeepSeek: messages là mảng, giữ nguyên chữ phồn thể")
    check(body["model"] as? String == "deepseek-flash" && (body["thinking"] as? [String: String])?["type"] == "disabled" && body["stream"] as? Bool == false, "yêu cầu DeepSeek: đúng model, tắt chế độ suy nghĩ, không stream")
    let reply = try cadDeepSeekReply(#"{"model":"deepseek-flash","choices":[{"index":0,"message":{"role":"assistant","content":"  Cao độ đáy tường +536.5 \n"}}],"usage":{"total_tokens":57}}"#.data(using: .utf8)!)
    check(reply.text == "Cao độ đáy tường +536.5" && reply.tokens == 57, "đọc trả lời DeepSeek: '\(reply.text)', \(reply.tokens) token")
    check((try? cadDeepSeekReply(#"{"choices":[{"message":{"content":""}}]}"#.data(using: .utf8)!)) == nil, "đối chứng: trả lời rỗng bị coi là lỗi")
    let kinds = [0, 401, 402, 429, 503, 500].map(cadAiErrorKind).joined(separator: ",")
    check(kinds == "offline,badkey,nobalance,busy,busy,error", "phân loại lỗi HTTP: \(kinds)")
    check(cadApiErrorMessage(#"{"error":{"message":"Authentication Fails"}}"#.data(using: .utf8)) == "Authentication Fails", "đọc thông báo lỗi của API")
    check(cadSelectKey([nil, "  ", " sk-b ", "sk-c"]) == "sk-b" && cadSelectKey([nil, ""]) == "", "chọn API key: lấy khóa đầu tiên không trống")

    // 6. Thư viện bản dịch
    let segIn = (v["segment"] as! [[String: String]]).map { $0["input"]! }
    let tmp = NSTemporaryDirectory() + "trolydich-test-\(getpid())"
    try? FileManager.default.removeItem(atPath: tmp)
    let tmPath = tmp + "/translation-memory.json"
    let tm = TranslationMemory.load([tmPath]).0
    check(tm.count == 0, "thư viện chưa có file: bắt đầu trống")
    tm.set(segIn[0], vi: "Tấm nhôm dày 3mm (ca kiểm thử)", model: "deepseek-flash", edited: false)
    try tm.save(tmPath)
    let tm2 = TranslationMemory.load([tmPath]).0
    check(tm2.find("  \(segIn[0])\r\n")?.vi == "Tấm nhôm dày 3mm (ca kiểm thử)", "lưu rồi nạp lại: tìm được câu (bỏ khoảng trắng đầu cuối)")
    check(tm2.find(segIn[1]) != nil, "chữ/số toàn khổ (\(segIn[1])) khớp cùng câu")
    check(tm2.find(segIn[2]) == nil, "đối chứng: câu khác không lấy nhầm bản dịch")
    check(tm2.set(segIn[0], vi: "   ", model: "x", edited: false) == nil && tm2.find(segIn[0])?.vi == "Tấm nhôm dày 3mm (ca kiểm thử)", "đối chứng: bản dịch rỗng không ghi đè")

    // File do bản Windows (PowerShell 5.1) ghi: thụt 4 dấu cách, edited là true/false
    let psFile = tmp + "/translation-memory-PC-CONGTY.json"
    try """
    {
        "format":  "hsk16-translation-memory",
        "version":  1,
        "items":  [
                      {
                          "src":  "\(segIn[2])",
                          "vi":  "Inox xước, hàn kín rồi mài bóng",
                          "model":  "deepseek-flash",
                          "edited":  false,
                          "at":  "2026-01-01T08:00:00"
                      }
                  ]
    }
    """.write(toFile: psFile, atomically: true, encoding: .utf8)
    check(TranslationMemory.load([psFile]).0.find(segIn[2])?.vi == "Inox xước, hàn kín rồi mài bóng", "đọc được file thư viện do bản Windows ghi")

    // 7. Đồng bộ nhiều máy qua thư mục chung (giống phần 7d của test-gia-lap.ps1)
    let sync = tmp + "/GoogleDrive/TroLyDich"
    try FileManager.default.createDirectory(atPath: sync, withIntermediateDirectories: true)
    func writeTm(_ name: String, _ items: [TmItem]) throws {
      let t = TranslationMemory()
      for it in items { t.merge(it) }
      try t.save(sync + "/" + name)
    }
    let (sX, sY, sZ, sW) = (segIn[0], segIn[2], segIn[3], segIn[4])
    try writeTm("translation-memory-PCA.json", [
      TmItem(src: sX, vi: "X bản AI, lưu sau", model: "m", edited: false, at: "2026-01-02T08:00:00"),
      TmItem(src: sY, vi: "Y bản cũ", model: "m", edited: false, at: "2026-01-01T08:00:00"),
      TmItem(src: sZ, vi: "Z chỉ có ở máy A", model: "m", edited: false, at: "2026-01-01T09:00:00"),
    ])
    try writeTm("translation-memory-MACB.json", [
      TmItem(src: sX, vi: "X bản sửa tay, lưu trước", model: "m", edited: true, at: "2026-01-01T07:00:00"),
      TmItem(src: sY, vi: "Y bản mới", model: "m", edited: false, at: "2026-01-03T08:00:00"),
    ])
    try "{ \"items\": [ hỏng".write(toFile: sync + "/translation-memory-HONG.json", atomically: true, encoding: .utf8)
    let local = tmp + "/local/translation-memory.json"
    let lt = TranslationMemory()
    lt.merge(TmItem(src: sW, vi: "W lưu trên máy trước khi bật đồng bộ", model: "m", edited: false, at: "2025-12-31T08:00:00"))
    try lt.save(local)
    let files = cadTmFiles(tmPath: local, syncDir: sync, machine: "MacBook-Test")
    check(files.own == sync + "/translation-memory-MacBook-Test.json" && files.read.count == 5, "đồng bộ: máy này ghi translation-memory-MacBook-Test.json, đọc \(files.read.count) file")
    let (m, errs) = TranslationMemory.load(files.read)
    check(m.find(sX)?.vi == "X bản sửa tay, lưu trước", "cùng câu: bản sửa tay thắng bản AI dù lưu trước")
    check(m.find(sY)?.vi == "Y bản mới", "cùng câu, cùng loại: bản lưu sau thắng")
    check(m.find(sZ) != nil && m.find(sW) != nil && m.count == 4, "gộp đủ câu của mọi máy và thư viện cũ: \(m.count) câu")
    check(errs.count == 1 && errs[0].0.hasSuffix("HONG.json"), "đối chứng: file hỏng bị bỏ qua, các file khác vẫn đọc được")
    let rev = TranslationMemory.load(files.read.reversed()).0
    check(rev.items.mapValues { $0.vi } == m.items.mapValues { $0.vi }, "đối chứng: đọc theo thứ tự ngược cho cùng kết quả")
    let stamp1 = cadTmStamp(files.read)
    try m.save(files.own)
    check(cadTmStamp(cadTmFiles(tmPath: local, syncDir: sync, machine: "MacBook-Test").read) != stamp1 && TranslationMemory.load([files.own]).0.count == 4, "lưu: file của máy này có đủ 4 câu, dấu thay đổi đổi theo")
    check(!m.merge(TmItem(src: sX, vi: "X bản AI mới hơn", model: "m", edited: false, at: "2026-02-01T08:00:00")) && m.find(sX)?.edited == true, "bản AI mới hơn không đè bản sửa tay")
    check(cadMachineName("Máy Nam (2)") == "M_y_Nam__2", "tên máy chỉ còn chữ, số, _ và -: \(cadMachineName("Máy Nam (2)"))")

    // 8. Sổ ôn tập (định dạng trang /bothu nhập)
    let saved = tmp + "/saved-cad-words.json"
    let r1 = try cadSaveWords(path: saved, rows: cadRows(segs), context: first["input"]!)
    let r2 = try cadSaveWords(path: saved, rows: cadRows(segs), context: first["input"]!)
    let sObj = try JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: saved))) as! [String: Any]
    let w0 = (sObj["words"] as! [[String: Any]])[0]
    check(r1.added == 3 && r2.added == 0 && r2.skipped == 3 && sObj["format"] as? String == "hsk16-cad-words", "lưu để ôn tập: thêm \(r1.added) từ, lưu lại thì bỏ qua \(r2.skipped) từ trùng")
    check(w0["tc"] as? String == "鋁板" && (w0["zhuyin"] as? String ?? "").contains("ㄌㄩˇ"), "file ôn tập có chữ, zhuyin đúng định dạng")

    try? FileManager.default.removeItem(atPath: tmp)
    print(fails == 0 ? "\nTất cả phép kiểm đạt." : "\n\(fails) phép kiểm TRƯỢT")
    exit(fails == 0 ? 0 : 1)
  }
}
