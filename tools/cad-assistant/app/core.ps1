# Lõi trợ lý dịch CAD: nạp từ điển, giải mã chuỗi từ AutoCAD, tách cụm từ, lưu từ để ôn.
# Không dùng WinForms để chạy kiểm được bằng test-gia-lap.ps1. Lưu file này dạng UTF-8 có BOM
# (Windows PowerShell 5.1 đọc file không BOM theo bảng mã ANSI, làm hỏng chữ tiếng Việt).

$script:CadCodePages = @{ '1' = 932; '2' = 950; '3' = 949; '4' = 1361; '5' = 936 }
try { [Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance) } catch { }

function Get-CadConfig([string]$Root) {
  $cfg = [ordered]@{
    InputPath      = 'C:\Temp\cad_dich_input.txt'
    PidPath        = 'C:\Temp\cad_dich_app.pid'
    DictPath       = Join-Path $Root 'data\dict-tc-offline.json'
    SavedPath      = Join-Path $Root 'data\saved-cad-words.json'
    OllamaUrl      = 'http://localhost:11434'
    Model          = 'qwen2.5'
    WatchClipboard = $true
    AutoAI         = $true
  }
  $file = Join-Path $Root 'config.json'
  if (Test-Path -LiteralPath $file) {
    $user = [IO.File]::ReadAllText($file, [Text.Encoding]::UTF8).TrimStart([char]0xFEFF) | ConvertFrom-Json
    foreach ($p in $user.PSObject.Properties) { if ($cfg.Contains($p.Name)) { $cfg[$p.Name] = $p.Value } }
  }
  [pscustomobject]$cfg
}

function Import-CadDict([string]$Path) {
  $obj = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8).TrimStart([char]0xFEFF) | ConvertFrom-Json
  $map = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
  $max = 1
  foreach ($p in $obj.entries.PSObject.Properties) {
    $map[$p.Name] = @($p.Value)
    if ($p.Name.Length -gt $max) { $max = $p.Name.Length }
  }
  [pscustomobject]@{ Map = $map; MaxLen = $max; Count = $map.Count }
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
Bạn là kỹ sư dịch bản vẽ thi công nhôm kính, mặt dựng, khung inox ở Đài Loan.
Dịch ghi chú bản vẽ dưới đây từ tiếng Trung phồn thể sang tiếng Việt kỹ thuật, ngắn gọn.
Giữ nguyên số, đơn vị, ký hiệu và mã vật liệu. Chỉ trả lời bản dịch, không giải thích.

Thuật ngữ phải dùng đúng:
$glossary

Ghi chú:
$Text
"@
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
  $json = ConvertTo-Json -InputObject $data -Depth 5
  $dir = Split-Path -Parent $Path
  if ($dir -and -not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Path $dir) }
  $tmp = "$Path.tmp"
  [IO.File]::WriteAllText($tmp, $json, (New-Object Text.UTF8Encoding $false))
  Move-Item -LiteralPath $tmp -Destination $Path -Force
  [pscustomobject]@{ Added = $added; Skipped = $skipped; Total = $words.Count }
}

# Đọc file đầu vào (cho phép AutoCAD đang ghi dở: mở chia sẻ đọc/ghi)
function Read-CadInput([string]$Path) {
  $fs = New-Object IO.FileStream($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]'ReadWrite, Delete')
  try {
    $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8, $true)
    return (ConvertFrom-CadEscapes $sr.ReadToEnd())
  } finally { $fs.Dispose() }
}
