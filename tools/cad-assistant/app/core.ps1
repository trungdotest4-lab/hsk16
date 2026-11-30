# Lõi trợ lý dịch CAD: nạp từ điển, giải mã chuỗi từ AutoCAD, tách cụm từ, lưu từ để ôn,
# tìm từ mới trong file quét bản vẽ (lệnh DQ), thêm từ mới vào từ điển (hàng chờ + add-terms.mjs).
# Không dùng WinForms để chạy kiểm được bằng test-gia-lap.ps1. Lưu file này dạng UTF-8 có BOM
# (Windows PowerShell 5.1 đọc file không BOM theo bảng mã ANSI, làm hỏng chữ tiếng Việt).

$script:CadCodePages = @{ '1' = 932; '2' = 950; '3' = 949; '4' = 1361; '5' = 936 }
try { [Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance) } catch { }

function Get-CadConfig([string]$Root) {
  $cfg = [ordered]@{
    InputPath      = 'C:\Temp\cad_dich_input.txt'
    PidPath        = 'C:\Temp\cad_dich_app.pid'
    ScanPath       = Join-Path $env:TEMP 'cad_scan_new.txt'   # lệnh DQ ghi vào %TEMP% (getenv "TEMP" trong AutoCAD)
    DictPath       = Join-Path $Root 'data\dict-tc-offline.json'
    TermsPath      = Join-Path $Root 'data\cad-terms-tc.json'
    QueuePath      = Join-Path $Root 'data\cad-terms-queue.json'
    IgnorePath     = Join-Path $Root 'data\scan-ignore.txt'
    SavedPath      = Join-Path $Root 'data\saved-cad-words.json'
    TmPath         = Join-Path $Root 'data\translation-memory.json'   # thư viện bản dịch cả câu, không đưa lên git
    TmSyncDir      = ''   # thư mục đồng bộ (Google Drive...): mỗi máy ghi 1 file riêng ở đây, đọc gộp file của mọi máy
    WatchSelection = $true      # bôi chọn chữ bằng chuột (kéo) ở ứng dụng bất kỳ là dịch, không cần Ctrl+C
    SelectionIgnore = @('acad') # tên tiến trình bỏ qua khi bôi chọn (AutoCAD đã có lệnh DC)
    NodePath       = ''   # để trống: tự tìm node.exe
    OllamaUrl      = 'http://localhost:11434'
    Model          = 'qwen2.5'
    WatchClipboard = $true
    AutoAI         = $true
    # 'deepseek': dịch cả câu qua API DeepSeek. Ghi chú đang dịch (và bảng thuật ngữ đã tra) được gửi lên Internet.
    AiProvider     = 'ollama'
    DeepSeekUrl    = 'https://api.deepseek.com'
    DeepSeekModel  = 'deepseek-flash'
    DeepSeekApiKey = ''       # nên đặt biến môi trường DEEPSEEK_API_KEY thay vì ghi khóa vào file
    CloudAutoAI    = $false   # tự gửi mỗi ghi chú lên DeepSeek; mặc định tắt, chỉ gửi khi bấm nút
  }
  $file = Join-Path $Root 'config.json'
  if (Test-Path -LiteralPath $file) {
    $user = [IO.File]::ReadAllText($file, [Text.Encoding]::UTF8).TrimStart([char]0xFEFF) | ConvertFrom-Json
    foreach ($p in $user.PSObject.Properties) { if ($cfg.Contains($p.Name)) { $cfg[$p.Name] = $p.Value } }
  }
  [pscustomobject]$cfg
}

# Nạp từ điển. QueuePath (không bắt buộc): từ trong hàng chờ chưa build được vẫn được nạp đè lên.
function Import-CadDict([string]$Path, [string]$QueuePath) {
  $obj = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8).TrimStart([char]0xFEFF) | ConvertFrom-Json
  $map = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
  $max = 1
  foreach ($p in $obj.entries.PSObject.Properties) {
    $map[$p.Name] = @($p.Value)
    if ($p.Name.Length -gt $max) { $max = $p.Name.Length }
  }
  $result = [pscustomobject]@{ Map = $map; MaxLen = $max; Count = $map.Count }
  if ($QueuePath) {
    $queued = Read-CadQueue $QueuePath
    [void](Add-CadOverlay $result $queued)
  }
  return $result
}

# Chữ Hán (tương đương \p{Script=Han} cho các khối hay gặp; nửa surrogate coi là chữ Hán mở rộng)
function Test-CadHanChar([char]$c) {
  $n = [int]$c
  return (($n -ge 0x4E00 -and $n -le 0x9FFF) -or ($n -ge 0x3400 -and $n -le 0x4DBF) -or
          ($n -ge 0xF900 -and $n -le 0xFAFF) -or ($n -ge 0x2E80 -and $n -le 0x2FDF) -or
          ($n -ge 0xD800 -and $n -le 0xDFFF) -or $n -eq 0x3005 -or $n -eq 0x3007)
}

function Test-CadHasHan([string]$Text) {
  foreach ($c in $Text.ToCharArray()) { if (Test-CadHanChar $c) { return $true } }
  return $false
}

function Test-CadAllHan([string]$Text) {
  if (-not $Text) { return $false }
  foreach ($c in $Text.ToCharArray()) { if (-not (Test-CadHanChar $c)) { return $false } }
  return $true
}

# Bỏ khoảng trắng và mọi ký tự không phải chữ Hán (dùng khi người dùng bôi đen cả "高程+536")
function Get-CadHanText([string]$Text) {
  if (-not $Text) { return '' }
  $sb = New-Object System.Text.StringBuilder
  foreach ($c in $Text.Normalize([Text.NormalizationForm]::FormKC).ToCharArray()) { if (Test-CadHanChar $c) { [void]$sb.Append($c) } }
  return $sb.ToString()
}

# Giải các dạng mà cad-dich.lsp để lại khi AutoLISP chạy chế độ cũ: \U+XXXX, \M+NXXXX (Big5...), %%c %%d %%p
function ConvertFrom-CadEscapes([string]$Text) {
  if (-not $Text) { return '' }
  $t = $Text.TrimStart([char]0xFEFF)
  $t = [regex]::Replace($t, '\\U\+([0-9A-Fa-f]{4})', {
      param($m) [string][char][Convert]::ToInt32($m.Groups[1].Value, 16) })
  $t = [regex]::Replace($t, '\\M\+([1-5])([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})', {
      param($m)
      $enc = [Text.Encoding]::GetEncoding($script:CadCodePages[$m.Groups[1].Value])
      $enc.GetString([byte[]]@([Convert]::ToByte($m.Groups[2].Value, 16), [Convert]::ToByte($m.Groups[3].Value, 16))) })
  $t = $t -replace '%%[uUoO]', ''
  $t = $t -replace '%%[cC]', [string][char]0x00D8 -replace '%%[dD]', [string][char]0x00B0 -replace '%%[pP]', [string][char]0x00B1
  $t = $t -replace '%%%', '%'
  return $t.Trim()
}

# Tách 1 đoạn chữ theo khớp dài nhất (giống lib/lookup.mjs: thuật ngữ CAD dài được ưu tiên trước từ đơn).
# Trả mảng @{ Text; Hits }: Hits = mảng nghĩa, hoặc $null với chữ không có trong từ điển / đoạn không phải chữ Hán.
function Split-CadText($Dict, [string]$Text) {
  $t = $Text.Normalize([Text.NormalizationForm]::FormKC).Trim()
  $out = New-Object System.Collections.Generic.List[object]
  $i = 0
  $n = $t.Length
  while ($i -lt $n) {
    if (-not (Test-CadHanChar $t[$i])) {
      $j = $i
      while ($j -lt $n -and -not (Test-CadHanChar $t[$j])) { $j++ }
      $out.Add([pscustomobject]@{ Text = $t.Substring($i, $j - $i); Hits = $null })
      $i = $j
      continue
    }
    $len = [Math]::Min($Dict.MaxLen, $n - $i)
    $hit = $null
    $w = $null
    while ($len -gt 0) {
      $w = $t.Substring($i, $len)
      if ($Dict.Map.TryGetValue($w, [ref]$hit)) { break }
      $len--
    }
    if ($len -eq 0) {
      $out.Add([pscustomobject]@{ Text = [string]$t[$i]; Hits = $null })
      $i++
    } else {
      $out.Add([pscustomobject]@{ Text = $w; Hits = $hit })
      $i += $len
    }
  }
  return , $out.ToArray()
}

# Nghĩa gộp của 1 cụm: các nghĩa khác nhau nối bằng " / " (nghĩa CAD đứng trước)
function Get-CadMeaning($Hits) {
  $seen = New-Object System.Collections.Generic.List[string]
  foreach ($h in $Hits) { if (-not $seen.Contains($h.vi)) { $seen.Add($h.vi) } }
  return ($seen -join ' / ')
}

# Bản tra từ để copy khi chưa có bản dịch AI: mỗi cụm 1 dòng
function Get-CadGloss($Segs) {
  $lines = New-Object System.Collections.Generic.List[string]
  $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
  foreach ($seg in $Segs) {
    if ($seg.Hits -and $seen.Add([string]$seg.Text)) {
      $lines.Add("$($seg.Text) ($($seg.Hits[0].p)): $(Get-CadMeaning $seg.Hits)")
    }
  }
  return ($lines -join "`r`n")
}

function Get-CadPrompt([string]$Text, $Segs) {
  $terms = New-Object System.Collections.Generic.List[string]
  foreach ($seg in $Segs) {
    if ($seg.Hits) {
      $line = "$($seg.Text) = $(Get-CadMeaning $seg.Hits)"
      if (-not $terms.Contains($line)) { $terms.Add($line) }
    }
  }
  $glossary = if ($terms.Count) { $terms -join "`n" } else { '(không có)' }
  return @"
Bạn là phiên dịch tiếng Trung phồn thể (Đài Loan) sang tiếng Việt, làm việc trong ngành thi công nhôm kính, mặt dựng, khung inox.
Dịch đoạn chữ dưới đây sang tiếng Việt tự nhiên, ngắn gọn. Đoạn chữ có thể là ghi chú bản vẽ, email, tài liệu hay tin nhắn;
nếu là ghi chú kỹ thuật thì dùng văn phong kỹ thuật. Giữ nguyên số, đơn vị, ký hiệu và mã vật liệu. Chỉ trả lời bản dịch, không giải thích.

Thuật ngữ phải dùng đúng:
$glossary

Đoạn cần dịch:
$Text
"@
}

# ---------- Kết quả kiểm thử ----------
# Cửa sổ PowerShell có thể hiện tiếng Việt lỗi font: in ra màn hình bản ASCII không dấu (chữ Hán thành ?),
# bản đầy đủ ghi vào file UTF-8 trong test-results.
function ConvertTo-CadAscii([string]$Text) {
  $t = $Text.Replace([string][char]0x0111, 'd').Replace([string][char]0x0110, 'D').Normalize([Text.NormalizationForm]::FormD)
  $sb = New-Object System.Text.StringBuilder
  foreach ($c in $t.ToCharArray()) {
    if ([Globalization.CharUnicodeInfo]::GetUnicodeCategory($c) -eq [Globalization.UnicodeCategory]::NonSpacingMark) { continue }
    if ([int]$c -eq 0x2192) { [void]$sb.Append('->') }
    elseif ([int]$c -lt 128) { [void]$sb.Append($c) }
    else { [void]$sb.Append('?') }
  }
  return $sb.ToString()
}

# Tạo file kết quả (UTF-8 có BOM để Notepad đọc đúng); không ghi được vào thư mục trợ lý thì dùng %TEMP%
function New-CadResultFile([string]$Root, [string]$Name) {
  foreach ($dir in @((Join-Path $Root 'test-results'), $env:TEMP)) {
    try {
      if (-not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Path $dir -ErrorAction Stop) }
      $file = Join-Path $dir $Name
      [IO.File]::WriteAllText($file, "$Name $((Get-Date).ToString('s'))`r`n", (New-Object Text.UTF8Encoding $true))
      return $file
    } catch { }
  }
  return ''
}

function Write-CadResult([string]$File, [string]$Text, [string]$Color = 'Gray') {
  Write-Host (ConvertTo-CadAscii $Text) -ForegroundColor $Color
  if ($File) { [IO.File]::AppendAllText($File, "$Text`r`n", (New-Object Text.UTF8Encoding $false)) }
}

# ---------- Trông chừng trợ lý (run-assistant.ps1) ----------
# Mã thoát 0: thoát bằng menu hoặc đã có bản khác chạy. 2: không đọc được từ điển. 0x40010004: Windows đang tắt.
# Các mã khác là chết bất thường: mở lại, nhưng quá Max lần trong Minutes phút thì dừng hẳn.
# Không mở lại vô tận: nếu phần mềm bảo mật đang chặn trợ lý thì phải để người dùng và IT quyết định.
function Get-CadRestart([int]$Code, [datetime[]]$Crashes, [datetime]$Now, [int]$Max = 3, [int]$Minutes = 10) {
  if (@(0, 2, 1073807364) -contains $Code) { return 'stop' }
  $recent = @($Crashes | Where-Object { $_ -gt $Now.AddMinutes(-$Minutes) }).Count
  if ($recent -ge $Max) { return 'giveup' }
  return 'restart'
}

# ---------- Thư viện bản dịch cả câu ----------
# Câu đã dịch (bằng AI, hoặc người dùng sửa tay) được lưu lại; gặp lại đúng câu đó thì lấy ngay, không gọi AI.
# Khóa so khớp: chuẩn hóa NFKC (chữ/số toàn khổ thành nửa khổ), gộp khoảng trắng, bỏ đầu cuối.
function Get-CadTmKey([string]$Text) {
  if (-not $Text) { return '' }
  return (($Text.Normalize([Text.NormalizationForm]::FormKC) -replace '\s+', ' ').Trim())
}

# Thời điểm lưu dạng yyyy-MM-ddTHH:mm:ss (PowerShell 7 tự đổi chuỗi ngày trong JSON thành DateTime)
function Get-CadTmTime($Item) {
  $at = $Item.at
  if ($at -is [datetime]) { return $at.ToString('yyyy-MM-ddTHH:mm:ss') }
  return [string]$at
}

function Read-CadTmItems([string]$Path) {
  $obj = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8).TrimStart([char]0xFEFF) | ConvertFrom-Json
  return @($obj.items | Where-Object { $_ })
}

# Gộp 1 câu vào thư viện: bản sửa tay thắng bản AI; cùng loại thì bản lưu sau thắng. Trả $true nếu thư viện đổi.
function Merge-CadTmItem($Tm, $Item) {
  if (-not $Item -or -not $Item.src -or -not $Item.vi) { return $false }
  $key = Get-CadTmKey ([string]$Item.src)
  if (-not $key) { return $false }
  $old = $null
  if ($Tm.TryGetValue($key, [ref]$old)) {
    $oldEdited = [bool]$old.edited
    $newEdited = [bool]$Item.edited
    if ($oldEdited -and -not $newEdited) { return $false }
    if ($oldEdited -eq $newEdited -and [string]::CompareOrdinal((Get-CadTmTime $Item), (Get-CadTmTime $old)) -le 0) { return $false }
  }
  $Tm[$key] = $Item
  return $true
}

function New-CadTm { return ,(New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)) }

# Đọc 1 file thư viện (file hỏng thì báo lỗi)
function Import-CadTm([string]$Path) {
  $map = New-CadTm
  if ($Path -and (Test-Path -LiteralPath $Path)) {
    foreach ($it in (Read-CadTmItems $Path)) { [void](Merge-CadTmItem $map $it) }
  }
  return ,$map
}

# Đọc và gộp nhiều file. File hỏng thì bỏ qua và ghi vào Errors, các file khác vẫn được đọc.
function Import-CadTmFiles([string[]]$Paths) {
  $map = New-CadTm
  $errors = New-Object System.Collections.Generic.List[object]
  foreach ($p in $Paths) {
    if (-not $p -or -not (Test-Path -LiteralPath $p)) { continue }
    try { foreach ($it in (Read-CadTmItems $p)) { [void](Merge-CadTmItem $map $it) } }
    catch { $errors.Add([pscustomobject]@{ Path = $p; Message = $_.Exception.Message }) }
  }
  return [pscustomobject]@{ Map = $map; Errors = $errors.ToArray() }
}

function Get-CadMachineName {
  $n = $env:COMPUTERNAME
  if (-not $n) { $n = [Environment]::MachineName }
  return (($n -replace '[^A-Za-z0-9_-]', '_').Trim('_'))
}

# Own: file máy này ghi. Read: mọi file cần đọc gộp.
# Có TmSyncDir: ghi translation-memory-<tên máy>.json trong thư mục đó, đọc mọi translation-memory-*.json ở đó,
# cộng thư viện cũ trên máy (TmPath) để câu đã lưu trước khi bật đồng bộ được chép sang ở lần lưu sau.
function Get-CadTmFiles($Cfg) {
  $read = New-Object System.Collections.Generic.List[string]
  $own = [string]$Cfg.TmPath
  $dir = [string]$Cfg.TmSyncDir
  if ($dir) {
    # Không dùng Join-Path: Windows PowerShell 5.1 báo lỗi khi ổ chưa có (Google Drive chưa chạy, chưa có ổ G:)
    $own = [IO.Path]::Combine($dir, ('translation-memory-{0}.json' -f (Get-CadMachineName)))
    if (Test-Path -LiteralPath $dir) {
      foreach ($f in @(Get-ChildItem -LiteralPath $dir -Filter 'translation-memory-*.json' -File -ErrorAction SilentlyContinue)) { $read.Add($f.FullName) }
    }
    if ($Cfg.TmPath -and (Test-Path -LiteralPath $Cfg.TmPath)) { $read.Add([string]$Cfg.TmPath) }
  }
  if (-not ($read | Where-Object { $_ -eq $own })) { $read.Add($own) }
  return [pscustomobject]@{ Own = $own; Read = $read.ToArray() }
}

# Dấu thay đổi của các file (đường dẫn, cỡ, giờ ghi): đổi thì đọc gộp lại
function Get-CadTmStamp([string[]]$Paths) {
  $parts = foreach ($p in $Paths) {
    $fi = New-Object IO.FileInfo $p
    if ($fi.Exists) { '{0}|{1}|{2}' -f $fi.FullName, $fi.Length, $fi.LastWriteTimeUtc.Ticks }
  }
  return (@($parts) -join ';')
}

function Find-CadTm($Tm, [string]$Text) {
  $key = Get-CadTmKey $Text
  if ($key -and $Tm.ContainsKey($key)) { return $Tm[$key] }
  return $null
}

# Thêm hoặc thay bản dịch của 1 câu. Edited = người dùng sửa tay (được ưu tiên giữ, AI không tự ghi đè).
function Set-CadTm($Tm, [string]$Text, [string]$Vi, [string]$Model, [bool]$Edited) {
  $key = Get-CadTmKey $Text
  $vi = ([string]$Vi).Trim()
  if (-not $key -or -not $vi -or $key.Length -gt 4000) { return $null }
  $item = [pscustomobject]@{
    src = $key; vi = $vi; model = [string]$Model; edited = $Edited
    at = (Get-Date).ToString('yyyy-MM-ddTHH:mm:ss')
  }
  $Tm[$key] = $item
  return $item
}

function Save-CadTm([string]$Path, $Tm) {
  $items = @($Tm.Values | Sort-Object { Get-CadTmTime $_ })
  Write-CadJson $Path ([ordered]@{ format = 'hsk16-translation-memory'; version = 1; items = $items })
}

# ---------- Dịch cả câu qua API DeepSeek (định dạng OpenAI) ----------
# Phần gọi mạng nằm trong luồng nền của cad-dich-app.ps1; các hàm dưới đây không gọi mạng để kiểm được.
function Test-CadCloudAi($Cfg) { return ([string]$Cfg.AiProvider).Trim().ToLowerInvariant() -eq 'deepseek' }

# Khóa đầu tiên không trống trong danh sách
function Select-CadAiKey([string[]]$Candidates) {
  foreach ($k in $Candidates) { if ($k -and $k.Trim()) { return $k.Trim() } }
  return ''
}

# Ưu tiên biến môi trường DEEPSEEK_API_KEY (của tiến trình, rồi của người dùng), sau đó mới tới config.json
function Get-CadAiKey($Cfg) {
  return Select-CadAiKey @($env:DEEPSEEK_API_KEY, [Environment]::GetEnvironmentVariable('DEEPSEEK_API_KEY', 'User'), [string]$Cfg.DeepSeekApiKey)
}

# Thân yêu cầu POST /chat/completions. Tắt chế độ suy nghĩ (mặc định của API là bật) cho nhanh và rẻ.
function New-CadDeepSeekBody($Cfg, [string]$Prompt) {
  $body = [ordered]@{
    model       = [string]$Cfg.DeepSeekModel
    messages    = @(@{ role = 'user'; content = $Prompt })
    thinking    = @{ type = 'disabled' }
    temperature = 0.2
    max_tokens  = 1024
    stream      = $false
  }
  return ($body | ConvertTo-Json -Compress -Depth 5)
}

# Trả lời của API: choices[0].message.content, số token ở usage.total_tokens
function ConvertFrom-CadDeepSeekReply([string]$Json) {
  $o = $Json | ConvertFrom-Json
  $text = if ($o.choices) { [string]$o.choices[0].message.content } else { '' }
  if (-not $text.Trim()) { throw 'DeepSeek trả lời rỗng' }
  $tokens = if ($o.usage) { [int]$o.usage.total_tokens } else { 0 }
  return [pscustomobject]@{ Text = $text.Trim(); Tokens = $tokens; Model = [string]$o.model }
}

# Mã HTTP lỗi theo tài liệu DeepSeek; 0 = không tới được máy chủ (mất mạng, tường lửa, hết thời gian chờ)
function Get-CadAiErrorKind([int]$Status) {
  if ($Status -eq 0) { return 'offline' }
  if ($Status -eq 401) { return 'badkey' }
  if ($Status -eq 402) { return 'nobalance' }
  if ($Status -eq 429 -or $Status -eq 503) { return 'busy' }
  return 'error'
}

# Lưu các cụm đã chọn vào file ôn tập, bỏ qua cụm đã có (so theo chữ phồn thể).
# Items: mảng @{ Text; Hits } lấy từ Split-CadText.
function Save-CadWords([string]$Path, $Items, [string]$Context) {
  $words = New-Object System.Collections.Generic.List[object]
  if (Test-Path -LiteralPath $Path) {
    $old = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8).TrimStart([char]0xFEFF) | ConvertFrom-Json
    foreach ($w in @($old.words)) { if ($w) { $words.Add($w) } }
  }
  $have = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
  foreach ($w in $words) { [void]$have.Add([string]$w.tc) }
  if ($Context.Length -gt 120) { $Context = $Context.Substring(0, 120) }
  $added = 0
  $skipped = 0
  foreach ($it in $Items) {
    if (-not $it.Hits) { continue }
    if (-not $have.Add([string]$it.Text)) { $skipped++; continue }
    $h = $it.Hits[0]
    $words.Add([pscustomobject][ordered]@{
        tc       = $it.Text
        pinyin   = $h.p
        zhuyin   = $h.z
        vi       = (Get-CadMeaning $it.Hits)
        category = $h.cat
        source   = $h.src
        check    = [bool]$h.check
        context  = $Context
        savedAt  = (Get-Date).ToString('o')
      })
    $added++
  }
  $data = [ordered]@{ format = 'hsk16-cad-words'; version = 1; words = $words.ToArray() }
  Write-CadJson $Path $data
  [pscustomobject]@{ Added = $added; Skipped = $skipped; Total = $words.Count }
}

# Ghi JSON UTF-8 không BOM qua file tạm (bên đọc không bao giờ gặp file ghi dở)
function Write-CadJson([string]$Path, $Data) {
  $json = ConvertTo-Json -InputObject $Data -Depth 6
  $dir = Split-Path -Parent $Path
  if ($dir -and -not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Path $dir) }
  $tmp = "$Path.tmp"
  [IO.File]::WriteAllText($tmp, $json, (New-Object Text.UTF8Encoding $false))
  Move-Item -LiteralPath $tmp -Destination $Path -Force
}

# Đọc file AutoCAD ghi ra (cho phép AutoCAD đang ghi dở: mở chia sẻ đọc/ghi). Tự bỏ BOM UTF-8.
function Read-CadText([string]$Path) {
  $fs = New-Object IO.FileStream($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]'ReadWrite, Delete')
  try {
    $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8, $true)
    return $sr.ReadToEnd()
  } finally { $fs.Dispose() }
}

function Read-CadInput([string]$Path) { return (ConvertFrom-CadEscapes (Read-CadText $Path)) }

# ---------- Từ mới từ bản vẽ (lệnh DQ) ----------
# Giống lib/scan.mjs (bản gốc đã kiểm); test-gia-lap.ps1 so kết quả với app/test-vectors.json.

# File quét: dòng "#CADSCAN<TAB>1<TAB>tên bản vẽ<TAB>số đối tượng", rồi các dòng "số lần<TAB>chuỗi chữ Hán"
function Read-CadScan([string]$Path) {
  return (ConvertFrom-CadScan (Read-CadText $Path))
}

function ConvertFrom-CadScan([string]$Content) {
  $lines = New-Object System.Collections.Generic.List[object]
  $info = [pscustomobject]@{ Drawing = ''; Objects = 0; Lines = $null }
  foreach ($ln in ($Content.TrimStart([char]0xFEFF) -split "\r?\n")) {
    if ($ln.StartsWith("#CADSCAN`t")) {
      $f = $ln.Split("`t")
      if ($f.Count -gt 2) { $info.Drawing = $f[2] }
      if ($f.Count -gt 3) { $n = $f[3] -as [int]; if ($n) { $info.Objects = $n } }
      continue
    }
    $m = [regex]::Match($ln, '^(\d+)\t(.*)$')
    if (-not $m.Success) { continue }
    $text = ConvertFrom-CadEscapes $m.Groups[2].Value
    if (Test-CadHasHan $text) { $lines.Add([pscustomobject]@{ Times = [int]$m.Groups[1].Value; Text = $text }) }
  }
  $info.Lines = $lines.ToArray()
  return $info
}

# Đoạn chữ Hán chưa được từ điển phủ trong 1 chuỗi. Được phủ = khớp mục dài từ 2 chữ, hoặc 1 thuật ngữ CAD.
# Chữ đơn chỉ khớp bộ thủ (高 trong 牆底部高程) vẫn tính là chưa phủ. Chữ chưa phủ liền nhau gộp thành 1 cụm.
function Get-CadScanRuns($Dict, [string]$Text) {
  $segs = Split-CadText $Dict $Text
  $runs = New-Object System.Collections.Generic.List[string]
  $cur = ''
  foreach ($seg in $segs) {
    $han = Test-CadHanChar ([string]$seg.Text)[0]
    $covered = $false
    if ($han -and $seg.Hits) {
      if ($seg.Text.Length -ge 2) { $covered = $true }
      else { foreach ($h in $seg.Hits) { if ($h.src -eq 'cad') { $covered = $true } } }
    }
    if ($han -and -not $covered) { $cur += $seg.Text; continue }
    if ($cur) { $runs.Add($cur); $cur = '' }
  }
  if ($cur) { $runs.Add($cur) }
  return , $runs.ToArray()
}

# Gom cụm chưa có nghĩa của cả bản vẽ: @{ Text; Times; Context }, nhiều lần trước, cùng số lần thì cụm dài trước
function Get-CadScanCandidates($Dict, $Lines, $Ignore) {
  $map = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
  $found = New-Object System.Collections.Generic.List[object]
  foreach ($ln in $Lines) {
    $runs = Get-CadScanRuns $Dict $ln.Text
    foreach ($r in $runs) {
      if ($Ignore -and $Ignore.Contains($r)) { continue }
      $c = $null
      if ($map.TryGetValue($r, [ref]$c)) { $c.Times += [int]$ln.Times; continue }
      $ctx = [string]$ln.Text
      if ($ctx.Length -gt 40) { $ctx = $ctx.Substring(0, 40) }
      $c = [pscustomobject]@{ Text = $r; Times = [int]$ln.Times; Context = $ctx }
      $map[$r] = $c
      $found.Add($c)
    }
  }
  $found.Sort([Comparison[object]] {
      param($x, $y)
      if ($x.Times -ne $y.Times) { return $y.Times.CompareTo($x.Times) }
      if ($x.Text.Length -ne $y.Text.Length) { return $y.Text.Length.CompareTo($x.Text.Length) }
      return [string]::CompareOrdinal($x.Text, $y.Text)
    })
  return , $found.ToArray()
}

# Danh sách cụm người dùng bấm "Bỏ qua" (mỗi dòng 1 cụm), để lần quét sau không hiện lại
function Read-CadIgnore([string]$Path) {
  $set = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
  if ($Path -and (Test-Path -LiteralPath $Path)) {
    foreach ($ln in [IO.File]::ReadAllLines($Path, [Text.Encoding]::UTF8)) { $w = $ln.Trim([char[]]@([char]0xFEFF, [char]32, [char]9)); if ($w) { [void]$set.Add($w) } }
  }
  return , $set
}

function Add-CadIgnore([string]$Path, $Words) {
  $text = (@($Words) -join "`r`n") + "`r`n"
  [IO.File]::AppendAllText($Path, $text, (New-Object Text.UTF8Encoding $false))
}

# ---------- Thêm từ mới vào từ điển ----------
# Hàng chờ data/cad-terms-queue.json: trợ lý ghi vào, add-terms.mjs (Node.js) chuyển sang cad-terms-tc.json
# rồi build lại dict-tc-offline.json. Từ trong hàng chờ được nạp đè vào bộ nhớ ngay, không cần chờ Node.

function Read-CadQueue([string]$Path) {
  if (-not $Path -or -not (Test-Path -LiteralPath $Path)) { return , @() }
  try { $q = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8).TrimStart([char]0xFEFF) | ConvertFrom-Json }
  catch { return , @() }
  return , @($q.terms | Where-Object { $_ -and $_.tc })
}

# Items: @{ tc; pinyin; zhuyin; vi; category; context }. Cùng chữ thì mục mới thay mục cũ. Trả số mục trong hàng chờ.
function Add-CadQueue([string]$Path, $Items) {
  $all = New-Object System.Collections.Generic.List[object]
  $old = Read-CadQueue $Path
  foreach ($q in $old) { $all.Add($q) }
  foreach ($it in $Items) {
    $tc = [string]$it.tc
    for ($k = $all.Count - 1; $k -ge 0; $k--) { if ([string]$all[$k].tc -ceq $tc) { $all.RemoveAt($k) } }
    $all.Add([pscustomobject][ordered]@{
        tc       = $tc
        pinyin   = [string]$it.pinyin
        zhuyin   = [string]$it.zhuyin
        vi       = [string]$it.vi
        category = [string]$it.category
        context  = [string]$it.context
        at       = (Get-Date).ToString('s')
      })
  }
  Write-CadJson $Path ([ordered]@{ format = 'hsk16-cad-queue'; version = 1; terms = $all.ToArray() })
  return $all.Count
}

# Nạp đè từ người dùng thêm vào từ điển trong bộ nhớ (tra được ngay). Thuật ngữ chuẩn có sẵn thì giữ nguyên.
function Add-CadOverlay($Dict, $Items) {
  $n = 0
  foreach ($it in $Items) {
    if (-not $it) { continue }
    $tc = Get-CadHanText ([string]$it.tc)
    if (-not $tc -or -not $it.vi) { continue }
    $cur = $null
    $rest = @()
    if ($Dict.Map.TryGetValue($tc, [ref]$cur)) {
      if (@($cur | Where-Object { $_.src -eq 'cad' -and -not $_.user }).Count) { continue }
      $rest = @($cur | Where-Object { -not $_.user })
    }
    $e = [pscustomobject]@{ p = [string]$it.pinyin; z = [string]$it.zhuyin; vi = [string]$it.vi; cat = [string]$it.category; src = 'cad'; user = $true }
    $Dict.Map[$tc] = @(@($e) + $rest)
    if ($tc.Length -gt $Dict.MaxLen) { $Dict.MaxLen = $tc.Length }
    $n++
  }
  $Dict.Count = $Dict.Map.Count
  return $n
}

function Find-CadNode($Cfg) {
  if ($Cfg.NodePath -and (Test-Path -LiteralPath $Cfg.NodePath)) { return [string]$Cfg.NodePath }
  $cmd = Get-Command node.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($cmd) { return $cmd.Path }
  foreach ($p in @("$env:ProgramFiles\nodejs\node.exe", "${env:ProgramFiles(x86)}\nodejs\node.exe", "$env:LOCALAPPDATA\Programs\nodejs\node.exe")) {
    if ($p -and (Test-Path -LiteralPath $p)) { return $p }
  }
  return $null
}

# Chạy add-terms.mjs. Dùng được cả trong luồng nền ([PowerShell]::Create) nên không gọi hàm nào khác trong file này.
$CadNodeScript = {
  param($Node, $Script, $QueuePath, $TermsPath, $DictPath)
  try {
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $Node
    $psi.Arguments = ('--no-warnings "{0}" --queue "{1}" --terms "{2}" --dict "{3}"' -f $Script, $QueuePath, $TermsPath, $DictPath)
    $psi.WorkingDirectory = Split-Path -Parent $Script
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [Text.Encoding]::UTF8
    $proc = [Diagnostics.Process]::Start($psi)
    $errTask = $proc.StandardError.ReadToEndAsync()
    $out = $proc.StandardOutput.ReadToEnd()
    if (-not $proc.WaitForExit(60000)) {
      try { $proc.Kill() } catch { }
      return @{ Ok = $false; Error = 'Node.js chạy quá 60 giây' }
    }
    return @{ Ok = $true; Code = $proc.ExitCode; Out = $out; Err = $errTask.Result }
  } catch { return @{ Ok = $false; Error = $_.Exception.Message } }
}

function Invoke-CadAddTerms($Cfg, [string]$Root, [string]$Node) {
  $res = & $CadNodeScript $Node (Join-Path $Root 'add-terms.mjs') $Cfg.QueuePath $Cfg.TermsPath $Cfg.DictPath
  return (ConvertFrom-CadNodeResult $res)
}

# Kết quả add-terms.mjs (1 dòng JSON ở stdout) -> đối tượng có ok, added, updated, skipped, rejected, dictCount...
function ConvertFrom-CadNodeResult($Res) {
  if (-not $Res) { return [pscustomobject]@{ ok = $false; error = 'không có kết quả' } }
  if (-not $Res.Ok) { return [pscustomobject]@{ ok = $false; error = [string]$Res.Error } }
  $line = @([string]$Res.Out -split "\r?\n" | Where-Object { $_.Trim().StartsWith('{') }) | Select-Object -Last 1
  if (-not $line) { return [pscustomobject]@{ ok = $false; error = "Node.js không trả kết quả (mã $($Res.Code)). $([string]$Res.Err)".Trim() } }
  try { return ($line | ConvertFrom-Json) } catch { return [pscustomobject]@{ ok = $false; error = "kết quả Node.js lạ: $line" } }
}

function Format-CadNodeResult($R) {
  if (-not $R.ok) { return "Chưa ghi được vào file từ điển ($($R.error)). Từ mới vẫn tra được ngay, đang nằm ở hàng chờ." }
  $parts = New-Object System.Collections.Generic.List[string]
  $added = @($R.added); $updated = @($R.updated); $skipped = @($R.skipped); $rejected = @($R.rejected)
  if ($added.Count) { $parts.Add("thêm $($added -join ', ')") }
  if ($updated.Count) { $parts.Add("sửa $($updated -join ', ')") }
  if ($skipped.Count) { $parts.Add("bỏ qua $(($skipped | ForEach-Object { $_.tc }) -join ', ') (đã có trong danh sách chuẩn)") }
  if ($rejected.Count) { $parts.Add("lỗi: " + (($rejected | ForEach-Object { "$($_.tc) - $($_.error)" }) -join '; ')) }
  if (-not $parts.Count) { $parts.Add('không có thay đổi') }
  $msg = 'Cập nhật từ điển: ' + ($parts -join ', ') + '.'
  if ($R.dictCount) { $msg += " Từ điển có $($R.dictCount) mục." }
  if ($rejected.Count) { $msg += ' Sửa lại từ lỗi rồi lưu lần nữa.' }
  return $msg
}
