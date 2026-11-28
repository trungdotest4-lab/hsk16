// Trợ lý dịch phồn thể cho macOS: ứng dụng nhỏ trên thanh menu (biểu tượng 譯).
// Bôi chọn chữ Hán (kéo chuột hoặc bấm đúp) hay Cmd+C ở ứng dụng bất kỳ là bật popup tra từ điển,
// dịch cả câu bằng Ollama hoặc DeepSeek, lưu bản dịch vào thư viện (đồng bộ được qua Google Drive).
// Dùng chung dữ liệu và config.json với bản Windows. Dựng bằng mac/build.sh.
import AppKit
import ApplicationServices
import Security

// MARK: - Nhật ký và khóa API

let logPath = NSHomeDirectory() + "/Library/Logs/TroLyDich.log"

func writeLog(_ msg: String) {
  let line = "\(cadNow()) \(msg)\n"
  guard let data = line.data(using: .utf8) else { return }
  if let h = FileHandle(forWritingAtPath: logPath) {
    h.seekToEndOfFile(); h.write(data); h.closeFile()
  } else {
    try? data.write(to: URL(fileURLWithPath: logPath))
  }
}

let debugOn = ProcessInfo.processInfo.environment["TROLYDICH_DEBUG"] != nil
func debugLog(_ msg: @autoclosure () -> String) { if debugOn { writeLog("debug: " + msg()) } }

let keychainService = "TroLyDich-DeepSeek"

// Khóa DeepSeek: Keychain trước (ứng dụng mở từ Finder không thấy biến môi trường của Terminal),
// rồi biến môi trường DEEPSEEK_API_KEY, cuối cùng mới tới config.json
func keychainKey() -> String? {
  let q: [String: Any] = [
    kSecClass as String: kSecClassGenericPassword,
    kSecAttrService as String: keychainService,
    kSecReturnData as String: true,
    kSecMatchLimit as String: kSecMatchLimitOne,
  ]
  var out: CFTypeRef?
  guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
  return String(data: d, encoding: .utf8)
}

// MARK: - Đọc chữ đang bôi chọn qua Accessibility

enum Selection {
  static func read(pid: pid_t) -> String? {
    let app = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(app, 1.0)
    // Chrome, Edge và ứng dụng Electron chỉ dựng cây Accessibility khi được yêu cầu
    AXUIElementSetAttributeValue(app, "AXManualAccessibility" as CFString, kCFBooleanTrue)
    var focused: CFTypeRef?
    guard AXUIElementCopyAttributeValue(app, kAXFocusedUIElementAttribute as CFString, &focused) == .success,
          let f = focused, CFGetTypeID(f) == AXUIElementGetTypeID() else { return nil }
    let el = f as! AXUIElement
    var sel: CFTypeRef?
    if AXUIElementCopyAttributeValue(el, kAXSelectedTextAttribute as CFString, &sel) == .success, let s = sel as? String {
      return s
    }
    return nil
  }
}

// MARK: - Cửa sổ popup (không lấy con trỏ của ứng dụng đang dùng)

final class Panel: NSPanel {
  override var canBecomeKey: Bool { true }
  override func cancelOperation(_ sender: Any?) { orderOut(nil) }
}

final class RowTable: NSObject, NSTableViewDataSource, NSTableViewDelegate {
  var rows: [Seg] = []

  func numberOfRows(in tableView: NSTableView) -> Int { rows.count }

  func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
    guard let col = tableColumn else { return nil }
    let cell = (tableView.makeView(withIdentifier: col.identifier, owner: nil) as? NSTextField) ?? {
      let f = NSTextField(labelWithString: "")
      f.identifier = col.identifier
      f.lineBreakMode = .byTruncatingTail
      f.cell?.truncatesLastVisibleLine = true
      return f
    }()
    let r = rows[row]
    let h = r.hits?.first
    switch col.identifier.rawValue {
    case "tc":
      cell.stringValue = r.text
      cell.font = NSFont(name: "PingFang TC", size: 16) ?? .systemFont(ofSize: 16)
    case "p": cell.stringValue = h?.p ?? ""; cell.font = .systemFont(ofSize: 13)
    case "z": cell.stringValue = h?.z ?? ""; cell.font = .systemFont(ofSize: 13)
    default:
      if let hits = r.hits {
        var vi = cadMeaning(hits)
        if h?.user == true { vi += " (tự thêm)" }
        if h?.check == true { vi += " (cần kiểm)" }
        cell.stringValue = vi
      } else {
        cell.stringValue = "(chưa có trong từ điển)"
      }
      cell.font = .systemFont(ofSize: 13)
    }
    cell.toolTip = cell.stringValue
    cell.textColor = r.hits == nil ? .secondaryLabelColor : (h?.src == "cad" ? .systemBlue : .labelColor)
    return cell
  }
}

// MARK: - Ứng dụng

final class AppDelegate: NSObject, NSApplicationDelegate {
  var cfg: CadConfig!
  var dict: Dict!
  var tm = TranslationMemory()
  var tmOwn = ""
  var tmRead: [String] = []
  var tmStamp = ""
  var machine = ""

  var statusItem: NSStatusItem!
  var miClip: NSMenuItem!
  var miSel: NSMenuItem!
  var miAuto: NSMenuItem!
  var panel: Panel!
  var srcView: NSTextView!
  var table: NSTableView!
  let tableData = RowTable()
  var aiLabel: NSTextField!
  var aiScroll: NSScrollView!
  var aiView: NSTextView!
  var status: NSTextField!
  var btnAi: NSButton!

  var lastText = ""
  var segs: [Seg] = []
  var aiOffline = false
  var tmHit = false
  var aiTask: URLSessionDataTask?
  var aiText = ""
  var lastChange = NSPasteboard.general.changeCount
  var ownChange = -1
  var lastSel = ""
  var mouseDownAt: NSPoint?
  var selBusy = false
  var timers: [Timer] = []

  func applicationDidFinishLaunching(_ n: Notification) {
    let others = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "")
    if others.contains(where: { $0 != NSRunningApplication.current }) { NSApp.terminate(nil); return }

    let root = ProcessInfo.processInfo.environment["CAD_ASSISTANT_ROOT"]
      ?? (Bundle.main.object(forInfoDictionaryKey: "CadAssistantRoot") as? String) ?? ""
    let (c, warn) = CadConfig.load(root: root)
    cfg = c
    if let w = warn { writeLog(w) }
    do { dict = try Dict.load(path: cfg.dictPath) } catch {
      let a = NSAlert()
      a.messageText = "Không đọc được từ điển"
      a.informativeText = "\(cfg.dictPath)\n\n\(error.localizedDescription)\n\nDựng lại ứng dụng bằng mac/build.sh từ đúng thư mục repo."
      a.runModal()
      NSApp.terminate(nil)
      return
    }
    machine = cadMachineName(cfg.machineName)
    loadTm()
    buildPanel()
    buildMenu()
    startWatching()
    writeLog("Khởi động, từ điển \(dict.count) mục, thư viện \(tm.count) câu, AI: \(cfg.cloud ? "DeepSeek" : "Ollama"), máy \(machine)")
    probeAi()
    if cfg.watchSelection && !AXIsProcessTrusted() {
      setStatus("Muốn dịch khi bôi chọn chữ: cấp quyền Accessibility (menu 譯 → Cấp quyền Accessibility…). Cmd+C vẫn dùng được ngay.")
    }
  }

  // MARK: Thư viện bản dịch

  func loadTm() {
    let f = cadTmFiles(tmPath: cfg.tmPath, syncDir: cfg.tmSyncDir, machine: machine)
    tmOwn = f.own
    tmRead = f.read
    let (t, errs) = TranslationMemory.load(f.read)
    for (p, m) in errs {
      writeLog("TM: \(p): \(m)")
      if p == tmOwn { try? FileManager.default.copyItem(atPath: p, toPath: p + ".bad-\(Int(Date().timeIntervalSince1970))") }
    }
    tm = t
    tmStamp = cadTmStamp(f.read)
    if !cfg.tmSyncDir.isEmpty { writeLog("TM: đồng bộ qua \(cfg.tmSyncDir), máy này ghi \(tmOwn), \(tm.count) câu") }
  }

  // Máy khác vừa lưu thêm câu (Google Drive đã đồng bộ về): gộp vào thư viện đang dùng
  func syncTm() {
    let f = cadTmFiles(tmPath: cfg.tmPath, syncDir: cfg.tmSyncDir, machine: machine)
    let stamp = cadTmStamp(f.read)
    if stamp == tmStamp { return }
    tmOwn = f.own
    tmRead = f.read
    tmStamp = stamp
    let (other, _) = TranslationMemory.load(f.read)
    var n = 0
    for it in other.items.values where tm.merge(it) { n += 1 }
    if n > 0 { writeLog("TM: gộp \(n) câu từ máy khác") }
  }

  func saveTm(_ text: String, vi: String, model: String, edited: Bool) -> String {
    if !edited, let old = tm.find(text), old.edited { return "Thư viện vẫn giữ bản đã sửa tay (bấm Lưu bản dịch để thay)." }
    guard tm.set(text, vi: vi, model: model, edited: edited) != nil else { return "" }
    do {
      try tm.save(tmOwn)
      tmStamp = cadTmStamp(tmRead)
      return "Đã lưu vào thư viện (\(tm.count) câu)."
    } catch {
      writeLog("TM: \(tmOwn): \(error)")
      if tmOwn == cfg.tmPath { return "Không ghi được thư viện: \(error.localizedDescription)" }
      // Thư mục Google Drive không ghi được: lưu tạm trên máy, lần lưu sau tự chép sang
      do { try tm.save(cfg.tmPath); return "Chưa ghi được vào thư mục đồng bộ, đã lưu tạm trên máy (lần lưu sau tự chép sang)." }
      catch { return "Không ghi được thư viện: \(error.localizedDescription)" }
    }
  }

  // MARK: Giao diện

  func label(_ s: String) -> NSTextField {
    let l = NSTextField(wrappingLabelWithString: s)
    l.textColor = .secondaryLabelColor
    l.font = .systemFont(ofSize: 12)
    return l
  }

  func button(_ title: String, _ action: Selector) -> NSButton {
    let b = NSButton(title: title, target: self, action: action)
    b.bezelStyle = .rounded
    return b
  }

  func buildPanel() {
    panel = Panel(contentRect: NSRect(x: 0, y: 0, width: 620, height: 600),
                  styleMask: [.titled, .closable, .resizable, .utilityWindow, .nonactivatingPanel],
                  backing: .buffered, defer: false)
    panel.title = "Trợ lý dịch phồn thể"
    panel.level = .floating
    panel.isFloatingPanel = true
    panel.hidesOnDeactivate = false
    panel.becomesKeyOnlyIfNeeded = true
    panel.isReleasedWhenClosed = false
    panel.minSize = NSSize(width: 460, height: 440)
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

    let srcScroll = NSTextView.scrollableTextView()
    srcView = (srcScroll.documentView as! NSTextView)
    srcView.isEditable = false
    srcView.font = NSFont(name: "PingFang TC", size: 22) ?? .systemFont(ofSize: 22)

    table = NSTableView()
    for (id, title, w) in [("tc", "Chữ", 110.0), ("p", "Pinyin", 110.0), ("z", "Zhuyin", 120.0), ("vi", "Nghĩa", 240.0)] {
      let c = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(id))
      c.title = title
      c.width = CGFloat(w)
      table.addTableColumn(c)
    }
    table.dataSource = tableData
    table.delegate = tableData
    table.rowHeight = 24
    table.allowsMultipleSelection = true
    table.usesAlternatingRowBackgroundColors = true
    table.columnAutoresizingStyle = .lastColumnOnlyAutoresizingStyle
    let tableScroll = NSScrollView()
    tableScroll.documentView = table
    tableScroll.hasVerticalScroller = true

    aiLabel = label(cfg.cloud ? "Bản dịch cả câu (DeepSeek, đoạn chữ được gửi lên Internet):" : "Bản dịch cả câu (AI):")
    aiScroll = NSTextView.scrollableTextView()
    aiView = (aiScroll.documentView as! NSTextView)
    aiView.isRichText = false
    aiView.font = .systemFont(ofSize: 15)
    aiView.isAutomaticQuoteSubstitutionEnabled = false
    aiView.isAutomaticTextReplacementEnabled = false

    status = label("")
    btnAi = button(cfg.cloud ? "Dịch cả câu (DeepSeek)" : "Dịch cả câu (AI)", #selector(onAi))
    let buttons = NSStackView(views: [
      btnAi, button("Copy bản dịch", #selector(onCopy)), button("Lưu bản dịch", #selector(onSaveTm)),
      button("Lưu để ôn tập", #selector(onSaveWords)), button("Đóng", #selector(onClose)),
    ])
    buttons.orientation = .horizontal
    buttons.spacing = 6

    let stack = NSStackView(views: [srcScroll, tableScroll, aiLabel, aiScroll, status, buttons])
    stack.orientation = .vertical
    stack.alignment = .leading
    stack.spacing = 6
    stack.edgeInsets = NSEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
    stack.translatesAutoresizingMaskIntoConstraints = false
    let content = NSView()
    content.addSubview(stack)
    panel.contentView = content
    for v in [srcScroll, tableScroll, aiScroll!, status!] as [NSView] {
      v.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -16).isActive = true
    }
    NSLayoutConstraint.activate([
      stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
      stack.topAnchor.constraint(equalTo: content.topAnchor),
      stack.bottomAnchor.constraint(equalTo: content.bottomAnchor),
      srcScroll.heightAnchor.constraint(equalToConstant: 84),
      aiScroll.heightAnchor.constraint(equalToConstant: 100),
      tableScroll.heightAnchor.constraint(greaterThanOrEqualToConstant: 140),
    ])
    tableScroll.setContentHuggingPriority(.defaultLow, for: .vertical)
  }

  func buildMenu() {
    statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    statusItem.button?.title = "譯"
    statusItem.button?.toolTip = "Trợ lý dịch phồn thể"
    let m = NSMenu()
    m.addItem(withTitle: "Mở cửa sổ dịch", action: #selector(onOpen), keyEquivalent: "").target = self
    m.addItem(.separator())
    miClip = m.addItem(withTitle: "Theo dõi Clipboard (Cmd+C)", action: #selector(onToggle(_:)), keyEquivalent: "")
    miClip.state = cfg.watchClipboard ? .on : .off
    miSel = m.addItem(withTitle: "Dịch khi bôi chọn chữ", action: #selector(onToggle(_:)), keyEquivalent: "")
    miSel.state = cfg.watchSelection ? .on : .off
    miAuto = m.addItem(withTitle: cfg.cloud ? "Tự gửi mỗi đoạn chữ lên DeepSeek để dịch" : "Tự dịch cả câu bằng AI (Ollama)",
                       action: #selector(onToggle(_:)), keyEquivalent: "")
    miAuto.state = (cfg.cloud ? cfg.cloudAutoAI : cfg.autoAI) ? .on : .off
    for it in [miClip!, miSel!, miAuto!] { it.target = self }
    m.addItem(.separator())
    m.addItem(withTitle: "Cấp quyền Accessibility…", action: #selector(onAccess), keyEquivalent: "").target = self
    m.addItem(withTitle: "Mở thư mục dữ liệu", action: #selector(onData), keyEquivalent: "").target = self
    m.addItem(.separator())
    m.addItem(withTitle: "Thoát", action: #selector(onQuit), keyEquivalent: "q").target = self
    statusItem.menu = m
  }

  func setStatus(_ s: String) { status.stringValue = s }

  func setAiBox(_ show: Bool) {
    aiLabel.isHidden = !show
    aiScroll.isHidden = !show
  }

  func setAiOffline(_ off: Bool) {
    aiOffline = off
    setAiBox(!off || tmHit)
  }

  // Passive: bật do Cmd+C hoặc bôi chọn. Popup nổi lên trên nhưng ứng dụng đang dùng vẫn giữ con trỏ.
  func showPanel(passive: Bool) {
    if !panel.isVisible {
      let mouse = NSEvent.mouseLocation
      let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
      if let vf = screen?.visibleFrame {
        panel.setFrameOrigin(NSPoint(x: vf.maxX - panel.frame.width - 12, y: vf.minY + 12))
      }
    }
    if passive {
      panel.orderFrontRegardless()
    } else {
      NSApp.activate(ignoringOtherApps: true)
      panel.makeKeyAndOrderFront(nil)
    }
    debugLog("popup hiện=\(panel.isVisible) khung=\(NSStringFromRect(panel.frame)) passive=\(passive)")
  }

  // MARK: Tra và dịch

  func updateView(_ text: String) {
    let t0 = Date()
    segs = cadSegment(dict, text)
    srcView.string = text
    tableData.rows = cadRows(segs)
    table.reloadData()
    let found = tableData.rows.filter { $0.hits != nil }.count
    let ms = Int(Date().timeIntervalSince(t0) * 1000)
    setStatus("Tra từ điển: \(found) cụm có nghĩa, \(ms) ms.\(aiOffline ? " Chế độ từ điển Offline." : "")")
  }

  func showNote(_ text: String, passive: Bool) {
    if text == lastText && panel.isVisible {
      if !passive { showPanel(passive: false) }
      return
    }
    lastText = text
    updateView(text)
    if let hit = tm.find(text) {
      tmHit = true
      aiView.string = hit.vi
      setAiBox(true)
      let how = hit.edited ? "bản đã sửa tay" : "AI \(hit.model)"
      setStatus(status.stringValue + "  Bản dịch lấy từ thư viện (\(how), lưu \(hit.at.replacingOccurrences(of: "T", with: " "))), không gọi AI.")
      showPanel(passive: passive)
      return
    }
    tmHit = false
    aiView.string = ""
    setAiBox(!aiOffline)
    showPanel(passive: passive)
    if miAuto.state == .on && !aiOffline { startTranslate() }
  }

  func aiKey() -> String {
    cadSelectKey([keychainKey(), ProcessInfo.processInfo.environment["DEEPSEEK_API_KEY"], cfg.deepSeekApiKey])
  }

  func failText(_ kind: String, _ err: String) -> String {
    switch kind {
    case "offline": return cfg.cloud ? "Không kết nối được DeepSeek (\(err)). Chế độ từ điển Offline." : "Chế độ từ điển Offline."
    case "nomodel": return "Chế độ từ điển Offline (Ollama chưa có model \(cfg.model): ollama pull \(cfg.model))."
    case "nokey": return "Chưa có API key DeepSeek (lưu vào Keychain, xem HUONG-DAN-CAD.md mục Bản macOS). Chế độ từ điển Offline."
    case "badkey": return "API key DeepSeek sai hoặc đã bị thu hồi. Chế độ từ điển Offline."
    case "nobalance": return "Tài khoản DeepSeek hết tiền, nạp thêm ở platform.deepseek.com. Vẫn tra từ điển bình thường."
    case "busy": return "DeepSeek đang quá tải hoặc gửi quá nhanh, thử lại sau ít phút."
    default: return "AI lỗi: \(err)"
    }
  }

  func request(_ url: String, method: String = "GET", body: Data? = nil, key: String? = nil, timeout: Double) -> URLRequest? {
    guard let u = URL(string: url) else { return nil }
    var r = URLRequest(url: u, timeoutInterval: timeout)
    r.httpMethod = method
    if let b = body { r.httpBody = b; r.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type") }
    if let k = key { r.setValue("Bearer \(k)", forHTTPHeaderField: "Authorization") }
    return r
  }

  // Gọi HTTP, trả (dữ liệu, mã HTTP, lỗi) về luồng chính. Mã 0 = không tới được máy chủ.
  @discardableResult
  func call(_ req: URLRequest, _ done: @escaping (Data?, Int, String) -> Void) -> URLSessionDataTask {
    let task = URLSession.shared.dataTask(with: req) { data, resp, err in
      let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
      let msg = err?.localizedDescription ?? cadApiErrorMessage(data) ?? (code == 200 ? "" : "HTTP \(code)")
      DispatchQueue.main.async { done(data, err == nil ? code : 0, msg) }
    }
    task.resume()
    return task
  }

  var deepSeekBase: String { cfg.deepSeekUrl.hasSuffix("/") ? String(cfg.deepSeekUrl.dropLast()) : cfg.deepSeekUrl }

  // Dò lúc mở: DeepSeek chỉ hỏi danh sách model (không gửi đoạn chữ nào); Ollama hỏi model có trên máy
  func probeAi() {
    if cfg.cloud {
      let key = aiKey()
      if key.isEmpty { setAiOffline(true); setStatus(failText("nokey", "")); return }
      guard let r = request(deepSeekBase + "/models", key: key, timeout: 8) else { return }
      call(r) { _, code, err in
        if code == 200 { self.setAiOffline(false); return }
        let kind = cadAiErrorKind(code)
        writeLog("AI dò (\(kind)): \(err)")
        if kind == "offline" || kind == "badkey" { self.setAiOffline(true) }
        if self.lastText.isEmpty { self.setStatus(self.failText(kind, err)) }
      }
    } else {
      guard let r = request(cfg.ollamaUrl + "/api/tags", timeout: 1.5) else { return }
      call(r) { data, code, _ in
        if code != 200 { self.setAiOffline(true); if self.lastText.isEmpty { self.setStatus("Chế độ từ điển Offline.") }; return }
        if self.ollamaModel(data) == nil { self.setAiOffline(true); if self.lastText.isEmpty { self.setStatus(self.failText("nomodel", "")) } }
        else { self.setAiOffline(false) }
      }
    }
  }

  func ollamaModel(_ data: Data?) -> String? {
    guard let d = data, let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return nil }
    let names = (o["models"] as? [[String: Any]] ?? []).compactMap { $0["name"] as? String }
    return names.first { $0 == cfg.model || $0.hasPrefix(cfg.model + ":") || $0.hasPrefix(cfg.model) }
  }

  func startTranslate() {
    guard !lastText.isEmpty else { return }
    aiTask?.cancel()
    let text = lastText
    let prompt = cadPrompt(text, segs)
    aiText = text
    aiView.string = ""
    setStatus(status.stringValue + "  Đang dịch cả câu bằng \(cfg.cloud ? "DeepSeek (qua Internet)" : "AI")...")
    if cfg.cloud {
      let key = aiKey()
      if key.isEmpty { setAiOffline(true); setStatus(failText("nokey", "")); return }
      guard let r = request(deepSeekBase + "/chat/completions", method: "POST",
                            body: cadDeepSeekBody(model: cfg.deepSeekModel, prompt: prompt), key: key, timeout: 60) else { return }
      aiTask = call(r) { data, code, err in
        if code == 200, let d = data {
          do { let rep = try cadDeepSeekReply(d); self.aiDone(text, rep.text, rep.model.isEmpty ? self.cfg.deepSeekModel : rep.model, rep.tokens) }
          catch { self.aiFail(text, "error", "đọc trả lời DeepSeek: \(error)") }
        } else if err != "cancelled" {
          self.aiFail(text, cadAiErrorKind(code), err)
        }
      }
    } else {
      guard let tags = request(cfg.ollamaUrl + "/api/tags", timeout: 1.5) else { return }
      aiTask = call(tags) { data, code, err in
        if code != 200 { self.aiFail(text, "offline", err); return }
        guard let model = self.ollamaModel(data) else { self.aiFail(text, "nomodel", ""); return }
        let body = try! JSONSerialization.data(withJSONObject: ["model": model, "prompt": prompt, "stream": false, "options": ["temperature": 0.2]] as [String: Any])
        guard let r = self.request(self.cfg.ollamaUrl + "/api/generate", method: "POST", body: body, timeout: 180) else { return }
        self.aiTask = self.call(r) { d, c, e in
          let resp = (d.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any])?["response"] as? String
          if c == 200, let t = resp?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty { self.aiDone(text, t, model, 0) }
          else if e != "cancelled" { self.aiFail(text, "error", e) }
        }
      }
    }
  }

  func aiDone(_ text: String, _ vi: String, _ model: String, _ tokens: Int) {
    setAiOffline(false)
    // Lưu vào thư viện cả khi popup đã chuyển sang câu khác (đã tốn token thì giữ lại)
    let note = saveTm(text, vi: vi, model: model, edited: false)
    guard text == lastText else { return }
    tmHit = false
    aiView.string = vi
    setStatus("Đã dịch bằng AI (\(model)\(tokens > 0 ? ", \(tokens) token" : "")). \(note) Bản dịch AI cần đối chiếu với bảng thuật ngữ.")
  }

  func aiFail(_ text: String, _ kind: String, _ err: String) {
    writeLog("AI (\(kind)): \(err)")
    if ["offline", "nomodel", "nokey", "badkey"].contains(kind) { setAiOffline(true) }
    if text == lastText { setStatus(failText(kind, err)) }
  }

  // MARK: Theo dõi Cmd+C và bôi chọn

  func startWatching() {
    timers.append(Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in self?.checkClipboard() })
    if !cfg.tmSyncDir.isEmpty {
      timers.append(Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in self?.syncTm() })
    }
    NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp]) { [weak self] e in self?.onMouse(e) }
  }

  func checkClipboard() {
    let pb = NSPasteboard.general
    guard pb.changeCount != lastChange else { return }
    lastChange = pb.changeCount
    debugLog("clipboard đổi (\(pb.changeCount)), theo dõi=\(miClip.state == .on), popup đang nhận phím=\(panel.isKeyWindow)")
    // Bỏ qua chữ do trợ lý tự copy, và khi người dùng đang copy trong cửa sổ trợ lý
    guard miClip.state == .on, pb.changeCount != ownChange, !panel.isKeyWindow else { return }
    guard let s = pb.string(forType: .string), s.count <= 4000 else { return }
    let text = cadDecodeEscapes(s)
    debugLog("clipboard: '\(text.prefix(40))', có chữ Hán=\(Han.hasHan(text))")
    if !text.isEmpty && Han.hasHan(text) {
      lastSel = text
      showNote(text, passive: true)
    }
  }

  func onMouse(_ e: NSEvent) {
    if e.type == .leftMouseDown { mouseDownAt = NSEvent.mouseLocation; return }
    let up = NSEvent.mouseLocation
    let start = mouseDownAt
    mouseDownAt = nil
    guard miSel.state == .on, !selBusy, AXIsProcessTrusted() else { return }
    let dragged = start.map { abs($0.x - up.x) + abs($0.y - up.y) >= 8 } ?? false
    guard dragged || e.clickCount >= 2 else { return }   // kéo chọn, hoặc bấm đúp chọn 1 từ
    guard let app = NSWorkspace.shared.frontmostApplication, app.processIdentifier != getpid() else { return }
    let ignore = cfg.selectionIgnore
    if ignore.contains(app.bundleIdentifier ?? "") || ignore.contains(app.localizedName ?? "") { return }
    selBusy = true
    let pid = app.processIdentifier
    DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 0.12) {
      let s = Selection.read(pid: pid)
      DispatchQueue.main.async {
        self.selBusy = false
        guard let t = s?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty, t.count <= 4000, t != self.lastSel else { return }
        self.lastSel = t
        if Han.hasHan(t) { self.showNote(t, passive: true) }
      }
    }
  }

  // MARK: Nút và menu

  @objc func onAi() { startTranslate() }

  @objc func onCopy() {
    var t = aiScroll.isHidden ? "" : aiView.string.trimmingCharacters(in: .whitespacesAndNewlines)
    if t.isEmpty { t = cadGloss(segs) }
    if t.isEmpty { setStatus("Chưa có gì để copy."); return }
    let pb = NSPasteboard.general
    pb.clearContents()
    pb.setString(t, forType: .string)
    ownChange = pb.changeCount
    setStatus("Đã copy bản dịch, dán bằng Cmd+V.")
  }

  // Lưu (hoặc sửa) bản dịch của câu đang xem. Máy không có AI: bấm lần đầu để mở ô gõ bản dịch.
  @objc func onSaveTm() {
    if lastText.isEmpty { setStatus("Chưa có câu nào để lưu bản dịch."); return }
    if aiScroll.isHidden {
      setAiBox(true)
      panel.makeKeyAndOrderFront(nil)
      panel.makeFirstResponder(aiView)
      setStatus("Gõ bản dịch vào ô trên rồi bấm Lưu bản dịch lần nữa.")
      return
    }
    let vi = aiView.string.trimmingCharacters(in: .whitespacesAndNewlines)
    if vi.isEmpty { panel.makeFirstResponder(aiView); setStatus("Gõ bản dịch vào ô trên rồi bấm Lưu bản dịch."); return }
    let old = tm.find(lastText)
    if old?.vi == vi { setStatus("Bản dịch này đã có trong thư viện."); return }
    let edited = !(old != nil && old?.edited == false && old?.vi == vi)
    let msg = saveTm(lastText, vi: vi, model: "sửa tay", edited: edited)
    tmHit = true
    setStatus(msg)
  }

  @objc func onSaveWords() {
    let picked = table.selectedRowIndexes.compactMap { $0 < tableData.rows.count ? tableData.rows[$0] : nil }.filter { $0.hits != nil }
    if picked.isEmpty { setStatus("Chọn một hoặc vài dòng có nghĩa trong bảng (giữ Cmd để chọn nhiều) rồi bấm Lưu để ôn tập."); return }
    do {
      let r = try cadSaveWords(path: cfg.savedPath, rows: picked, context: lastText)
      setStatus("Đã lưu \(r.added) từ để ôn tập\(r.skipped > 0 ? ", \(r.skipped) từ đã có sẵn" : ""). Sổ có \(r.total) từ.")
    } catch { setStatus("Không lưu được: \(error)") }
  }

  @objc func onClose() { panel.orderOut(nil) }

  @objc func onOpen() { showPanel(passive: false) }

  @objc func onToggle(_ item: NSMenuItem) {
    item.state = item.state == .on ? .off : .on
    if item === miSel && item.state == .on && !AXIsProcessTrusted() { onAccess() }
  }

  @objc func onAccess() {
    let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
    if !AXIsProcessTrustedWithOptions(opts) {
      NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
  }

  @objc func onData() { NSWorkspace.shared.open(URL(fileURLWithPath: (cfg.tmPath as NSString).deletingLastPathComponent)) }

  @objc func onQuit() { NSApp.terminate(nil) }
}

@main
enum Main {
  static let delegate = AppDelegate()

  static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    app.delegate = delegate
    app.run()
  }
}
