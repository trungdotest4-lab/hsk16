// Lõi trợ lý dịch phồn thể cho macOS: từ điển, tách cụm, prompt, DeepSeek, thư viện bản dịch và đồng bộ.
// Không dùng AppKit để chạy kiểm được bằng mac/test.sh. Mọi thuật toán làm y hệt bản Windows
// (app/core.ps1) và lib/lookup.mjs; Tests.swift so kết quả với app/test-vectors.json.
import Foundation

// MARK: - Chữ Hán (giống \p{Script=Han} của lib/lookup.mjs)

enum Han {
  private static let re = try! NSRegularExpression(pattern: "^\\p{Script=Han}$")
  private static var cache: [UInt32: Bool] = [:]
  private static let lock = NSLock()

  static func isHan(_ s: Unicode.Scalar) -> Bool {
    let v = s.value
    if v < 0x2E80 { return false }
    lock.lock(); defer { lock.unlock() }
    if let c = cache[v] { return c }
    let str = String(String.UnicodeScalarView([s]))
    let r = re.firstMatch(in: str, range: NSRange(location: 0, length: (str as NSString).length)) != nil
    cache[v] = r
    return r
  }

  static func hasHan(_ t: String) -> Bool { t.unicodeScalars.contains(where: isHan) }
}

// NFKC: chữ/số toàn khổ (３ｍｍ, ：) và bộ thủ Kangxi về dạng thường, rồi bỏ khoảng trắng đầu cuối
func cadNormalize(_ s: String) -> String {
  s.precomposedStringWithCompatibilityMapping.trimmingCharacters(in: .whitespacesAndNewlines)
}

private func scalarsString(_ a: ArraySlice<Unicode.Scalar>) -> String {
  var v = String.UnicodeScalarView()
  v.append(contentsOf: a)
  return String(v)
}

// MARK: - Giải mã chuỗi lấy từ AutoCAD (\U+XXXX, \M+NXXXX, %%c %%d %%p) như ConvertFrom-CadEscapes

func cadDecodeEscapes(_ text: String) -> String {
  var t = text
  if t.hasPrefix("\u{FEFF}") { t.removeFirst() }
  t = regexReplace(t, "\\\\U\\+([0-9A-Fa-f]{4})") { g in
    guard let v = UInt32(g[1], radix: 16), let u = Unicode.Scalar(v) else { return g[0] }
    return String(String.UnicodeScalarView([u]))
  }
  let codePages: [String: UInt32] = ["1": 932, "2": 950, "3": 949, "4": 1361, "5": 936]
  t = regexReplace(t, "\\\\M\\+([1-5])([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})") { g in
    guard let cp = codePages[g[1]], let hi = UInt8(g[2], radix: 16), let lo = UInt8(g[3], radix: 16) else { return g[0] }
    let cf = CFStringConvertWindowsCodepageToEncoding(cp)
    let enc = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(cf))
    return String(data: Data([hi, lo]), encoding: enc) ?? g[0]
  }
  t = regexReplace(t, "%%[uUoO]") { _ in "" }
  t = regexReplace(t, "%%[cC]") { _ in "\u{00D8}" }
  t = regexReplace(t, "%%[dD]") { _ in "\u{00B0}" }
  t = regexReplace(t, "%%[pP]") { _ in "\u{00B1}" }
  t = t.replacingOccurrences(of: "%%%", with: "%")
  return t.trimmingCharacters(in: .whitespacesAndNewlines)
}

func regexReplace(_ s: String, _ pattern: String, _ f: ([String]) -> String) -> String {
  guard let re = try? NSRegularExpression(pattern: pattern) else { return s }
  let ns = s as NSString
  var out = ""
  var last = 0
  for m in re.matches(in: s, range: NSRange(location: 0, length: ns.length)) {
    out += ns.substring(with: NSRange(location: last, length: m.range.location - last))
    var groups: [String] = []
    for i in 0..<m.numberOfRanges {
      let r = m.range(at: i)
      groups.append(r.location == NSNotFound ? "" : ns.substring(with: r))
    }
    out += f(groups)
    last = m.range.location + m.range.length
  }
  out += ns.substring(from: last)
  return out
}

// MARK: - Từ điển dict-tc-offline.json

struct DictEntry: Codable {
  var p: String?
  var z: String?
  var vi: String
  var cat: String?
  var src: String?
  var check: Bool?
  var user: Bool?
}

final class Dict {
  var map: [String: [DictEntry]]
  var maxLen: Int
  var count: Int { map.count }

  init(map: [String: [DictEntry]], maxLen: Int) {
    self.map = map
    self.maxLen = max(1, maxLen)
  }

  static func load(path: String) throws -> Dict {
    struct File: Codable { var maxLen: Int?; var entries: [String: [DictEntry]] }
    let f = try JSONDecoder().decode(File.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
    let ml = f.maxLen ?? f.entries.keys.map { $0.unicodeScalars.count }.max() ?? 1
    return Dict(map: f.entries, maxLen: ml)
  }
}

struct Seg {
  let text: String
  let hits: [DictEntry]?
}

// Khớp dài nhất từ trái sang phải (giống lib/lookup.mjs segment)
func cadSegment(_ d: Dict, _ text: String) -> [Seg] {
  let chars = Array(cadNormalize(text).unicodeScalars)
  var out: [Seg] = []
  var i = 0
  while i < chars.count {
    if !Han.isHan(chars[i]) {
      var j = i
      while j < chars.count && !Han.isHan(chars[j]) { j += 1 }
      out.append(Seg(text: scalarsString(chars[i..<j]), hits: nil))
      i = j
      continue
    }
    var len = min(d.maxLen, chars.count - i)
    while len > 0 {
      let w = scalarsString(chars[i..<(i + len)])
      if let h = d.map[w] { out.append(Seg(text: w, hits: h)); break }
      len -= 1
    }
    if len == 0 { out.append(Seg(text: scalarsString(chars[i..<(i + 1)]), hits: nil)); len = 1 }
    i += len
  }
  return out
}

func cadMeaning(_ hits: [DictEntry]) -> String {
  var seen: [String] = []
  for h in hits where !seen.contains(h.vi) { seen.append(h.vi) }
  return seen.joined(separator: " / ")
}

// Dòng của bảng tra: gộp chữ Hán chưa có nghĩa đứng liền nhau, bỏ đoạn không phải chữ Hán, bỏ dòng trùng
func cadRows(_ segs: [Seg]) -> [Seg] {
  var rows: [Seg] = []
  var unknown = ""
  for s in segs {
    if s.hits != nil {
      if !unknown.isEmpty { rows.append(Seg(text: unknown, hits: nil)); unknown = "" }
      rows.append(s)
    } else if Han.hasHan(s.text) {
      unknown += s.text
    } else if !unknown.isEmpty {
      rows.append(Seg(text: unknown, hits: nil)); unknown = ""
    }
  }
  if !unknown.isEmpty { rows.append(Seg(text: unknown, hits: nil)) }
  var seen = Set<String>()
  return rows.filter { seen.insert($0.text).inserted }
}

// Bản tra từ để copy khi chưa có bản dịch AI: mỗi cụm 1 dòng
func cadGloss(_ segs: [Seg]) -> String {
  var seen = Set<String>()
  var lines: [String] = []
  for s in segs {
    if let h = s.hits, seen.insert(s.text).inserted {
      lines.append("\(s.text) (\(h[0].p ?? "")): \(cadMeaning(h))")
    }
  }
  return lines.joined(separator: "\n")
}

// Giống Get-CadPrompt trong app/core.ps1
func cadPrompt(_ text: String, _ segs: [Seg]) -> String {
  var terms: [String] = []
  for s in segs {
    if let h = s.hits {
      let line = "\(s.text) = \(cadMeaning(h))"
      if !terms.contains(line) { terms.append(line) }
    }
  }
  let glossary = terms.isEmpty ? "(không có)" : terms.joined(separator: "\n")
  return """
  Bạn là phiên dịch tiếng Trung phồn thể (Đài Loan) sang tiếng Việt, làm việc trong ngành thi công nhôm kính, mặt dựng, khung inox.
  Dịch đoạn chữ dưới đây sang tiếng Việt tự nhiên, ngắn gọn. Đoạn chữ có thể là ghi chú bản vẽ, email, tài liệu hay tin nhắn;
  nếu là ghi chú kỹ thuật thì dùng văn phong kỹ thuật. Giữ nguyên số, đơn vị, ký hiệu và mã vật liệu. Chỉ trả lời bản dịch, không giải thích.

  Thuật ngữ phải dùng đúng:
  \(glossary)

  Đoạn cần dịch:
  \(text)
  """
}

// MARK: - Cấu hình (config.json cạnh start-assistant.bat, cùng tên mục với bản Windows)

struct CadConfig {
  var root: String
  var dictPath: String
  var savedPath: String
  var tmPath: String
  var tmSyncDir = ""
  var machineName = ""
  var watchClipboard = true
  var watchSelection = true
  var selectionIgnore: [String] = []
  var aiProvider = "ollama"
  var ollamaUrl = "http://localhost:11434"
  var model = "qwen2.5"
  var autoAI = true
  var deepSeekUrl = "https://api.deepseek.com"
  var deepSeekModel = "deepseek-flash"
  var deepSeekApiKey = ""
  var cloudAutoAI = false

  var cloud: Bool { aiProvider.trimmingCharacters(in: .whitespaces).lowercased() == "deepseek" }

  static func load(root: String) -> (CadConfig, String?) {
    let r = URL(fileURLWithPath: root)
    var c = CadConfig(
      root: root,
      dictPath: r.appendingPathComponent("data/dict-tc-offline.json").path,
      savedPath: r.appendingPathComponent("data/saved-cad-words.json").path,
      tmPath: r.appendingPathComponent("data/translation-memory.json").path)
    let file = r.appendingPathComponent("config.json")
    guard let data = try? Data(contentsOf: file) else { return (c, nil) }
    guard let obj = (try? JSONSerialization.jsonObject(with: stripBom(data))) as? [String: Any] else {
      return (c, "config.json không đọc được (sai cú pháp JSON), dùng cấu hình mặc định")
    }
    func str(_ k: String) -> String? { obj[k] as? String }
    func bool(_ k: String) -> Bool? { obj[k] as? Bool }
    if let v = str("DictPath") { c.dictPath = expandPath(v) }
    if let v = str("SavedPath") { c.savedPath = expandPath(v) }
    if let v = str("TmPath") { c.tmPath = expandPath(v) }
    if let v = str("TmSyncDir") { c.tmSyncDir = v.isEmpty ? "" : expandPath(v) }
    if let v = str("MachineName") { c.machineName = v }
    if let v = bool("WatchClipboard") { c.watchClipboard = v }
    if let v = bool("WatchSelection") { c.watchSelection = v }
    if let v = obj["SelectionIgnore"] as? [String] { c.selectionIgnore = v }
    if let v = str("AiProvider") { c.aiProvider = v }
    if let v = str("OllamaUrl") { c.ollamaUrl = v }
    if let v = str("Model") { c.model = v }
    if let v = bool("AutoAI") { c.autoAI = v }
    if let v = str("DeepSeekUrl") { c.deepSeekUrl = v }
    if let v = str("DeepSeekModel") { c.deepSeekModel = v }
    if let v = str("DeepSeekApiKey") { c.deepSeekApiKey = v }
    if let v = bool("CloudAutoAI") { c.cloudAutoAI = v }
    return (c, nil)
  }
}

func stripBom(_ d: Data) -> Data {
  d.starts(with: [0xEF, 0xBB, 0xBF]) ? d.dropFirst(3) : d
}

func expandPath(_ p: String) -> String { (p as NSString).expandingTildeInPath }

// MARK: - DeepSeek (định dạng OpenAI), giống New-CadDeepSeekBody / ConvertFrom-CadDeepSeekReply / Get-CadAiErrorKind

func cadSelectKey(_ candidates: [String?]) -> String {
  for k in candidates {
    if let t = k?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty { return t }
  }
  return ""
}

func cadDeepSeekBody(model: String, prompt: String) -> Data {
  let body: [String: Any] = [
    "model": model,
    "messages": [["role": "user", "content": prompt]],
    "thinking": ["type": "disabled"],
    "temperature": 0.2,
    "max_tokens": 1024,
    "stream": false,
  ]
  return try! JSONSerialization.data(withJSONObject: body)
}

struct AiReply {
  let text: String
  let tokens: Int
  let model: String
}

enum CadError: Error, CustomStringConvertible {
  case message(String)
  var description: String { if case .message(let m) = self { return m }; return "" }
}

func cadDeepSeekReply(_ data: Data) throws -> AiReply {
  guard let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { throw CadError.message("DeepSeek trả lời không phải JSON") }
  let choices = o["choices"] as? [[String: Any]] ?? []
  let msg = choices.first?["message"] as? [String: Any]
  let text = (msg?["content"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
  if text.isEmpty { throw CadError.message("DeepSeek trả lời rỗng") }
  let tokens = (o["usage"] as? [String: Any])?["total_tokens"] as? Int ?? 0
  return AiReply(text: text, tokens: tokens, model: o["model"] as? String ?? "")
}

// Thông báo lỗi trong thân trả lời của API: {"error": {"message": "..."}}
func cadApiErrorMessage(_ data: Data?) -> String? {
  guard let d = data, let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return nil }
  return (o["error"] as? [String: Any])?["message"] as? String
}

// 0 = không tới được máy chủ (mất mạng, tường lửa, hết thời gian chờ)
func cadAiErrorKind(_ status: Int) -> String {
  switch status {
  case 0: return "offline"
  case 401: return "badkey"
  case 402: return "nobalance"
  case 429, 503: return "busy"
  default: return "error"
  }
}

// MARK: - Thư viện bản dịch cả câu (cùng định dạng file với bản Windows)

struct TmItem {
  var src: String
  var vi: String
  var model: String
  var edited: Bool
  var at: String

  init(src: String, vi: String, model: String, edited: Bool, at: String) {
    self.src = src; self.vi = vi; self.model = model; self.edited = edited; self.at = at
  }

  init?(_ o: [String: Any]) {
    guard let s = o["src"] as? String, let v = o["vi"] as? String, !s.isEmpty, !v.isEmpty else { return nil }
    src = s
    vi = v
    model = o["model"] as? String ?? ""
    edited = o["edited"] as? Bool ?? false
    at = o["at"] as? String ?? ""
  }

  var json: [String: Any] { ["src": src, "vi": vi, "model": model, "edited": edited, "at": at] }
}

// Khóa so khớp: NFKC, gộp khoảng trắng, bỏ đầu cuối (giống Get-CadTmKey)
func cadTmKey(_ text: String) -> String {
  let t = text.precomposedStringWithCompatibilityMapping
  return regexReplace(t, "\\s+") { _ in " " }.trimmingCharacters(in: .whitespacesAndNewlines)
}

func cadNow() -> String {
  let f = DateFormatter()
  f.locale = Locale(identifier: "en_US_POSIX")
  f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
  return f.string(from: Date())
}

final class TranslationMemory {
  private(set) var items: [String: TmItem] = [:]
  var count: Int { items.count }

  func find(_ text: String) -> TmItem? {
    let k = cadTmKey(text)
    return k.isEmpty ? nil : items[k]
  }

  // Bản sửa tay thắng bản AI; cùng loại thì bản lưu sau thắng. Trả true nếu thư viện đổi.
  @discardableResult
  func merge(_ item: TmItem) -> Bool {
    let key = cadTmKey(item.src)
    if key.isEmpty || item.vi.isEmpty { return false }
    if let old = items[key] {
      if old.edited && !item.edited { return false }
      if old.edited == item.edited && item.at <= old.at { return false }
    }
    var it = item
    it.src = key
    items[key] = it
    return true
  }

  // Thêm hoặc thay bản dịch của 1 câu (giống Set-CadTm)
  @discardableResult
  func set(_ text: String, vi: String, model: String, edited: Bool, at: String = cadNow()) -> TmItem? {
    let key = cadTmKey(text)
    let v = vi.trimmingCharacters(in: .whitespacesAndNewlines)
    if key.isEmpty || v.isEmpty || key.unicodeScalars.count > 4000 { return nil }
    let it = TmItem(src: key, vi: v, model: model, edited: edited, at: at)
    items[key] = it
    return it
  }

  static func readItems(_ path: String) throws -> [TmItem] {
    let data = try Data(contentsOf: URL(fileURLWithPath: path))
    guard let o = (try? JSONSerialization.jsonObject(with: stripBom(data))) as? [String: Any] else {
      throw CadError.message("không phải JSON hợp lệ")
    }
    return (o["items"] as? [[String: Any]] ?? []).compactMap(TmItem.init)
  }

  // Đọc gộp nhiều file; file hỏng thì bỏ qua và báo lại, file khác vẫn đọc
  static func load(_ paths: [String]) -> (TranslationMemory, [(String, String)]) {
    let tm = TranslationMemory()
    var errors: [(String, String)] = []
    for p in paths where FileManager.default.fileExists(atPath: p) {
      do { for it in try readItems(p) { tm.merge(it) } } catch { errors.append((p, "\(error)")) }
    }
    return (tm, errors)
  }

  func save(_ path: String) throws {
    let list = items.values.sorted { $0.at < $1.at }.map { $0.json }
    let obj: [String: Any] = ["format": "hsk16-translation-memory", "version": 1, "items": list]
    let data = try JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys])
    let dir = (path as NSString).deletingLastPathComponent
    try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    try data.write(to: URL(fileURLWithPath: path), options: .atomic)
  }
}

func cadMachineName(_ override: String = "") -> String {
  var n = override
  if n.isEmpty { n = ProcessInfo.processInfo.hostName.components(separatedBy: ".").first ?? "" }
  if n.isEmpty || n == "localhost" { n = Host.current().localizedName ?? "Mac" }
  return regexReplace(n, "[^A-Za-z0-9_-]") { _ in "_" }.trimmingCharacters(in: CharacterSet(charactersIn: "_"))
}

// Own: file máy này ghi; read: mọi file đọc gộp (giống Get-CadTmFiles)
func cadTmFiles(tmPath: String, syncDir: String, machine: String) -> (own: String, read: [String]) {
  var read: [String] = []
  var own = tmPath
  if !syncDir.isEmpty {
    own = (syncDir as NSString).appendingPathComponent("translation-memory-\(machine).json")
    if let names = try? FileManager.default.contentsOfDirectory(atPath: syncDir) {
      for n in names.sorted() where n.hasPrefix("translation-memory-") && n.hasSuffix(".json") {
        read.append((syncDir as NSString).appendingPathComponent(n))
      }
    }
    if FileManager.default.fileExists(atPath: tmPath) { read.append(tmPath) }
  }
  if !read.contains(own) { read.append(own) }
  return (own, read)
}

// Dấu thay đổi của các file (đường dẫn, cỡ, giờ ghi)
func cadTmStamp(_ paths: [String]) -> String {
  paths.compactMap { p -> String? in
    guard let a = try? FileManager.default.attributesOfItem(atPath: p) else { return nil }
    let size = (a[.size] as? NSNumber)?.int64Value ?? 0
    let mod = (a[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
    return "\(p)|\(size)|\(mod)"
  }.joined(separator: ";")
}

// MARK: - Sổ ôn tập saved-cad-words.json (giống Save-CadWords; trang /bothu nhập file này)

func cadSaveWords(path: String, rows: [Seg], context: String) throws -> (added: Int, skipped: Int, total: Int) {
  var words: [[String: Any]] = []
  if let d = try? Data(contentsOf: URL(fileURLWithPath: path)) {
    guard let o = (try? JSONSerialization.jsonObject(with: stripBom(d))) as? [String: Any] else {
      throw CadError.message("\(path) không phải JSON hợp lệ, không ghi đè")
    }
    words = o["words"] as? [[String: Any]] ?? []
  }
  var have = Set(words.compactMap { $0["tc"] as? String })
  let ctx = String(context.prefix(120))
  let iso = ISO8601DateFormatter()
  var added = 0
  var skipped = 0
  for r in rows {
    guard let h = r.hits, let first = h.first else { continue }
    if !have.insert(r.text).inserted { skipped += 1; continue }
    words.append([
      "tc": r.text, "pinyin": first.p ?? "", "zhuyin": first.z ?? "", "vi": cadMeaning(h),
      "category": first.cat ?? "", "source": first.src ?? "", "check": first.check ?? false,
      "context": ctx, "savedAt": iso.string(from: Date()),
    ])
    added += 1
  }
  let obj: [String: Any] = ["format": "hsk16-cad-words", "version": 1, "words": words]
  let data = try JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted])
  try FileManager.default.createDirectory(atPath: (path as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
  try data.write(to: URL(fileURLWithPath: path), options: .atomic)
  return (added, skipped, words.count)
}
