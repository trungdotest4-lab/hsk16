# Trợ lý dịch CAD: chạy ngầm dưới khay hệ thống, theo dõi C:\Temp\cad_dich_input.txt và Clipboard,
# bật popup tra từ điển phồn thể (và dịch cả câu bằng Ollama nếu máy có).
# Chạy bằng start-assistant.bat. Lưu file này dạng UTF-8 có BOM.

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
. (Join-Path $PSScriptRoot 'core.ps1')

$Root = Split-Path -Parent $PSScriptRoot
$Cfg = Get-CadConfig $Root
$LogPath = Join-Path $env:TEMP 'cad-dich-app.log'
function Write-Log([string]$Msg) {
  try { Add-Content -LiteralPath $LogPath -Value "$((Get-Date).ToString('s')) $Msg" -Encoding UTF8 } catch { }
}

# Chỉ chạy 1 bản
$created = $false
$Mutex = New-Object System.Threading.Mutex($true, 'Local\CadDichAssistant', [ref]$created)
if (-not $created) { exit 0 }

try {
  $Dict = Import-CadDict $Cfg.DictPath
} catch {
  [Windows.Forms.MessageBox]::Show("Không đọc được từ điển:`n$($Cfg.DictPath)`n`n$($_.Exception.Message)", 'Trợ lý dịch CAD') | Out-Null
  exit 1
}

# Báo cho cad-dich.lsp biết ứng dụng đang chạy
$pidDir = Split-Path -Parent $Cfg.PidPath
if (-not (Test-Path -LiteralPath $pidDir)) { [void](New-Item -ItemType Directory -Path $pidDir) }
[IO.File]::WriteAllText($Cfg.PidPath, "$PID")

# Trạng thái dùng chung giữa các sự kiện (biến PowerShell không phân biệt hoa thường: không đặt tên trùng)
$App = @{ FileStamp = $null; LastText = ''; LastClip = $null; OwnClip = $null; Segs = @(); Job = $null; Tick = 0 }

[Windows.Forms.Application]::EnableVisualStyles()
$FontHan = New-Object Drawing.Font('Microsoft JhengHei UI', 20)
$FontList = New-Object Drawing.Font('Microsoft JhengHei UI', 11)
$FontUi = New-Object Drawing.Font('Segoe UI', 10)

# ---------- Popup ----------
$form = New-Object Windows.Forms.Form
$form.Text = 'Trợ lý dịch CAD'
$form.TopMost = $true
$form.ShowInTaskbar = $false
$form.FormBorderStyle = 'SizableToolWindow'
$form.StartPosition = 'Manual'
$form.Size = New-Object Drawing.Size(560, 600)
$form.MinimumSize = New-Object Drawing.Size(420, 420)
$form.KeyPreview = $true
$form.Font = $FontUi

$layout = New-Object Windows.Forms.TableLayoutPanel
$layout.Dock = 'Fill'
$layout.Padding = New-Object Windows.Forms.Padding(8)
$layout.ColumnCount = 1
$layout.RowCount = 6
foreach ($h in @(@('Absolute', 96), @('Percent', 100), @('AutoSize', 0), @('Absolute', 110), @('AutoSize', 0), @('AutoSize', 0))) {
  [void]$layout.RowStyles.Add((New-Object Windows.Forms.RowStyle($h[0], $h[1])))
}
$form.Controls.Add($layout)

$txtSrc = New-Object Windows.Forms.TextBox
$txtSrc.Multiline = $true
$txtSrc.ReadOnly = $true
$txtSrc.ScrollBars = 'Vertical'
$txtSrc.Font = $FontHan
$txtSrc.BackColor = [Drawing.Color]::White
$txtSrc.Dock = 'Fill'
$layout.Controls.Add($txtSrc, 0, 0)

$list = New-Object Windows.Forms.ListView
$list.View = 'Details'
$list.FullRowSelect = $true
$list.MultiSelect = $true
$list.HideSelection = $false
$list.Font = $FontList
$list.Dock = 'Fill'
foreach ($c in @(@('Chữ', 90), @('Pinyin', 110), @('Zhuyin', 120), @('Nghĩa', 200))) { [void]$list.Columns.Add($c[0], $c[1]) }
$layout.Controls.Add($list, 0, 1)

$lblAi = New-Object Windows.Forms.Label
$lblAi.Text = 'Bản dịch cả câu (AI):'
$lblAi.AutoSize = $true
$lblAi.Margin = New-Object Windows.Forms.Padding(0, 8, 0, 2)
$layout.Controls.Add($lblAi, 0, 2)

$txtAi = New-Object Windows.Forms.TextBox
$txtAi.Multiline = $true
$txtAi.ReadOnly = $true
$txtAi.ScrollBars = 'Vertical'
$txtAi.Font = New-Object Drawing.Font('Segoe UI', 11)
$txtAi.BackColor = [Drawing.Color]::White
$txtAi.Dock = 'Fill'
$layout.Controls.Add($txtAi, 0, 3)

$lblStatus = New-Object Windows.Forms.Label
$lblStatus.AutoSize = $true
$lblStatus.ForeColor = [Drawing.Color]::DimGray
$lblStatus.Margin = New-Object Windows.Forms.Padding(0, 6, 0, 6)
$layout.Controls.Add($lblStatus, 0, 4)

$buttons = New-Object Windows.Forms.FlowLayoutPanel
$buttons.AutoSize = $true
$buttons.Dock = 'Fill'
$buttons.WrapContents = $true
$layout.Controls.Add($buttons, 0, 5)
function New-Button([string]$Text) {
  $b = New-Object Windows.Forms.Button
  $b.Text = $Text
  $b.AutoSize = $true
  $b.Padding = New-Object Windows.Forms.Padding(6, 2, 6, 2)
  $buttons.Controls.Add($b)
  return $b
}
$btnAi = New-Button 'Dịch cả câu (AI)'
$btnCopy = New-Button 'Copy bản dịch'
$btnSave = New-Button 'Lưu để ôn tập'
$btnClose = New-Button 'Đóng'

function Set-Status([string]$Text) { $lblStatus.Text = $Text }

function Show-Popup {
  $scr = [Windows.Forms.Screen]::FromPoint([Windows.Forms.Cursor]::Position).WorkingArea
  $form.Location = New-Object Drawing.Point(($scr.Right - $form.Width - 12), ($scr.Bottom - $form.Height - 12))
  if (-not $form.Visible) { $form.Show() }
  $form.Activate()
}

function Show-Note([string]$Text) {
  if ($Text -eq $App.LastText -and $form.Visible) { $form.Activate(); return }
  $App.LastText = $Text
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $segs = Split-CadText $Dict $Text
  $App.Segs = $segs
  $txtSrc.Text = $Text -replace "`r?`n", "`r`n"
  $list.BeginUpdate()
  $list.Items.Clear()
  $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
  $unknown = ''
  $found = 0
  # Gộp chữ không có trong từ điển đứng liền nhau thành 1 dòng
  $rows = New-Object System.Collections.Generic.List[object]
  foreach ($seg in $segs) {
    if ($seg.Hits) {
      if ($unknown) { $rows.Add([pscustomobject]@{ Text = $unknown; Hits = $null }); $unknown = '' }
      $rows.Add($seg)
    } elseif (Test-CadHasHan $seg.Text) { $unknown += $seg.Text }
    elseif ($unknown) { $rows.Add([pscustomobject]@{ Text = $unknown; Hits = $null }); $unknown = '' }
  }
  if ($unknown) { $rows.Add([pscustomobject]@{ Text = $unknown; Hits = $null }) }
  foreach ($row in $rows) {
    if (-not $seen.Add([string]$row.Text)) { continue }
    $item = New-Object Windows.Forms.ListViewItem([string]$row.Text)
    if ($row.Hits) {
      $h = $row.Hits[0]
      $vi = Get-CadMeaning $row.Hits
      if ($h.check) { $vi += ' (cần kiểm)' }
      [void]$item.SubItems.Add([string]$h.p)
      [void]$item.SubItems.Add([string]$h.z)
      [void]$item.SubItems.Add($vi)
      if ($h.src -eq 'cad') { $item.ForeColor = [Drawing.Color]::FromArgb(0, 70, 140) }
      $item.Tag = $row
      $found++
    } else {
      [void]$item.SubItems.Add('')
      [void]$item.SubItems.Add('')
      [void]$item.SubItems.Add('(chưa có trong từ điển)')
      $item.ForeColor = [Drawing.Color]::Gray
    }
    [void]$list.Items.Add($item)
  }
  $list.EndUpdate()
  $sw.Stop()
  $txtAi.Text = ''
  Set-Status "Tra từ điển: $found cụm có nghĩa, $($sw.ElapsedMilliseconds) ms."
  Show-Popup
  if ($miAi.Checked) { Start-AiTranslate }
}

# ---------- Dịch cả câu bằng Ollama (chạy nền, không làm đơ popup) ----------
$AiScript = {
  param($Url, $Model, $Prompt)
  function Invoke-Http($Method, $Uri, $Body, $TimeoutMs) {
    $req = [Net.HttpWebRequest]::Create($Uri)
    $req.Method = $Method
    $req.Timeout = $TimeoutMs
    $req.ReadWriteTimeout = $TimeoutMs
    $req.Proxy = $null
    if ($Body) {
      $bytes = [Text.Encoding]::UTF8.GetBytes($Body)
      $req.ContentType = 'application/json; charset=utf-8'
      $st = $req.GetRequestStream(); $st.Write($bytes, 0, $bytes.Length); $st.Close()
    }
    $resp = $req.GetResponse()
    $rd = New-Object IO.StreamReader($resp.GetResponseStream(), [Text.Encoding]::UTF8)
    $text = $rd.ReadToEnd()
    $rd.Close(); $resp.Close()
    return $text
  }
  try { $tags = (Invoke-Http 'GET' "$Url/api/tags" $null 1500 | ConvertFrom-Json).models }
  catch { return @{ Ok = $false; Kind = 'offline' } }
  $names = @($tags | ForEach-Object { $_.name })
  $pick = $names | Where-Object { $_ -eq $Model -or $_ -like "$($Model):*" -or $_ -like "$Model*" } | Select-Object -First 1
  if (-not $pick) { return @{ Ok = $false; Kind = 'nomodel'; Models = ($names -join ', ') } }
  $body = @{ model = $pick; prompt = $Prompt; stream = $false; options = @{ temperature = 0.2 } } | ConvertTo-Json -Compress -Depth 4
  try {
    $r = Invoke-Http 'POST' "$Url/api/generate" $body 180000 | ConvertFrom-Json
    return @{ Ok = $true; Model = $pick; Text = ([string]$r.response).Trim() }
  } catch { return @{ Ok = $false; Kind = 'error'; Error = $_.Exception.Message } }
}

function Stop-AiJob {
  if ($App.Job) {
    try { [void]$App.Job.PS.BeginStop($null, $null) } catch { }
    $App.Job = $null
  }
}

function Start-AiTranslate {
  if (-not $App.LastText) { return }
  Stop-AiJob
  $ps = [PowerShell]::Create()
  [void]$ps.AddScript($AiScript.ToString()).AddArgument($Cfg.OllamaUrl).AddArgument($Cfg.Model).AddArgument((Get-CadPrompt $App.LastText $App.Segs))
  $App.Job = @{ PS = $ps; Handle = $ps.BeginInvoke(); Started = Get-Date; Text = $App.LastText }
  $txtAi.Text = ''
  Set-Status "$($lblStatus.Text)  Đang dịch cả câu bằng AI..."
}

function Test-AiJob {
  $job = $App.Job
  if (-not $job) { return }
  if (-not $job.Handle.IsCompleted) {
    if (((Get-Date) - $job.Started).TotalSeconds -gt 200) { Stop-AiJob; Set-Status 'AI quá thời gian chờ, chỉ dùng kết quả tra từ điển.' }
    return
  }
  $App.Job = $null
  try { $res = $job.PS.EndInvoke($job.Handle) | Select-Object -First 1 } catch { $res = @{ Ok = $false; Kind = 'error'; Error = $_.Exception.Message } }
  $job.PS.Dispose()
  if ($job.Text -ne $App.LastText) { return }   # popup đã chuyển sang ghi chú khác
  if (-not $res) { $res = @{ Ok = $false; Kind = 'error'; Error = 'không có kết quả' } }
  $res = $res.PSObject.BaseObject   # bỏ lớp bọc PSObject của kết quả luồng nền
  if ($res.Ok) {
    $txtAi.Text = $res.Text
    Set-Status "Đã dịch bằng AI ($($res.Model)). Bản dịch AI cần đối chiếu với bảng thuật ngữ."
  } else {
    switch ($res.Kind) {
      'offline' { Set-Status 'Không thấy Ollama trên máy (localhost:11434): chỉ dùng kết quả tra từ điển.' }
      'nomodel' { Set-Status "Ollama chưa có model $($Cfg.Model). Chạy: ollama pull $($Cfg.Model)" }
      default { Set-Status "AI lỗi: $($res.Error)"; Write-Log "AI: $($res.Error)" }
    }
  }
}

# ---------- Clipboard ----------
function Set-OwnClipboard([string]$Text) {
  for ($k = 0; $k -lt 5; $k++) {
    try { [Windows.Forms.Clipboard]::SetText($Text); $App.OwnClip = $Text; $App.LastClip = $Text; return $true }
    catch { Start-Sleep -Milliseconds 50 }
  }
  return $false
}

function Get-ClipboardText {
  try { if ([Windows.Forms.Clipboard]::ContainsText()) { return [Windows.Forms.Clipboard]::GetText() } } catch { }
  return $null
}

# ---------- Nút ----------
$btnAi.add_Click({ Start-AiTranslate })
$btnClose.add_Click({ $form.Hide() })
$btnCopy.add_Click({
    $text = $txtAi.Text.Trim()
    if (-not $text) { $text = Get-CadGloss $App.Segs }
    if (-not $text) { Set-Status 'Chưa có gì để copy.'; return }
    if (Set-OwnClipboard $text) { Set-Status 'Đã copy bản dịch, dán vào CAD bằng Ctrl+V.' } else { Set-Status 'Không copy được, thử lại.' }
  })
$btnSave.add_Click({
    $items = @($list.SelectedItems | Where-Object { $_.Tag } | ForEach-Object { $_.Tag })
    if (-not $items.Count) { Set-Status 'Chọn một hoặc vài dòng có nghĩa trong bảng rồi bấm Lưu để ôn tập.'; return }
    try {
      $r = Save-CadWords $Cfg.SavedPath $items $App.LastText
      $msg = "Đã lưu $($r.Added) từ để ôn tập"
      if ($r.Skipped) { $msg += ", $($r.Skipped) từ đã có sẵn" }
      Set-Status "$msg. Sổ có $($r.Total) từ."
    } catch { Set-Status "Không lưu được: $($_.Exception.Message)"; Write-Log "Save: $($_.Exception.Message)" }
  })
$form.add_KeyDown({ if ($_.KeyCode -eq 'Escape') { $form.Hide() } })
$form.add_FormClosing({ if ($_.CloseReason -eq 'UserClosing') { $_.Cancel = $true; $form.Hide() } })

# ---------- Khay hệ thống ----------
function New-TrayIcon {
  $bmp = New-Object Drawing.Bitmap 32, 32
  $g = [Drawing.Graphics]::FromImage($bmp)
  $g.TextRenderingHint = 'AntiAliasGridFit'
  $g.Clear([Drawing.Color]::FromArgb(0, 90, 160))
  $f = New-Object Drawing.Font('Microsoft JhengHei UI', 22, [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
  $sf = New-Object Drawing.StringFormat
  $sf.Alignment = 'Center'
  $sf.LineAlignment = 'Center'
  $g.DrawString([string][char]0x8B6F, $f, [Drawing.Brushes]::White, (New-Object Drawing.RectangleF(0, 0, 32, 32)), $sf)  # 譯
  $g.Dispose()
  return [Drawing.Icon]::FromHandle($bmp.GetHicon())
}

$menu = New-Object Windows.Forms.ContextMenuStrip
$miShow = New-Object Windows.Forms.ToolStripMenuItem('Mở cửa sổ dịch')
$miClip = New-Object Windows.Forms.ToolStripMenuItem('Theo dõi Clipboard')
$miClip.CheckOnClick = $true
$miClip.Checked = [bool]$Cfg.WatchClipboard
$miAi = New-Object Windows.Forms.ToolStripMenuItem('Tự dịch cả câu bằng AI (Ollama)')
$miAi.CheckOnClick = $true
$miAi.Checked = [bool]$Cfg.AutoAI
$miExit = New-Object Windows.Forms.ToolStripMenuItem('Thoát')
[void]$menu.Items.AddRange(@($miShow, $miClip, $miAi, (New-Object Windows.Forms.ToolStripSeparator), $miExit))

$tray = New-Object Windows.Forms.NotifyIcon
$tray.Icon = New-TrayIcon
$tray.Text = 'Trợ lý dịch CAD'
$tray.ContextMenuStrip = $menu
$tray.Visible = $true
$tray.add_DoubleClick({ Show-Popup })
$miShow.add_Click({ Show-Popup })

$Ctx = New-Object Windows.Forms.ApplicationContext
$miExit.add_Click({ $Ctx.ExitThread() })

# ---------- Theo dõi file và Clipboard (hỏi vòng 200 ms, chạy trên luồng giao diện) ----------
function Get-FileStamp {
  $fi = New-Object IO.FileInfo $Cfg.InputPath
  if (-not $fi.Exists) { return $null }
  return "$($fi.LastWriteTimeUtc.Ticks)-$($fi.Length)"
}

# Lúc mở: file mới ghi trong 15 giây (do lệnh DC vừa mở ứng dụng) thì hiện ngay, file cũ thì bỏ qua
$fi0 = New-Object IO.FileInfo $Cfg.InputPath
if ($fi0.Exists -and ((Get-Date).ToUniversalTime() - $fi0.LastWriteTimeUtc).TotalSeconds -gt 15) { $App.FileStamp = Get-FileStamp }
$App.LastClip = Get-ClipboardText

$timer = New-Object Windows.Forms.Timer
$timer.Interval = 200
$timer.add_Tick({
    try {
      $App.Tick++
      $stamp = Get-FileStamp
      if ($stamp -and $stamp -ne $App.FileStamp) {
        $App.FileStamp = $stamp
        $text = $null
        try { $text = Read-CadInput $Cfg.InputPath } catch { $App.FileStamp = $null }  # đang bị khóa: đọc lại lần sau
        if ($text) { Show-Note $text }
      }
      if ($miClip.Checked -and ($App.Tick % 2 -eq 0)) {
        $clip = Get-ClipboardText
        if ($null -ne $clip -and $clip -ne $App.LastClip) {
          $App.LastClip = $clip
          if ($clip -ne $App.OwnClip -and $clip.Length -le 4000) {
            $text = ConvertFrom-CadEscapes $clip
            if ($text -and (Test-CadHasHan $text)) { Show-Note $text }
          }
        }
      }
      Test-AiJob
    } catch { Write-Log "Tick: $($_.Exception.Message)" }
  })
$timer.Start()
Write-Log "Khởi động, PID $PID, từ điển $($Dict.Count) mục."

try {
  [Windows.Forms.Application]::Run($Ctx)
} finally {
  $timer.Stop()
  Stop-AiJob
  $tray.Visible = $false
  $tray.Dispose()
  try { if ((Get-Content -LiteralPath $Cfg.PidPath -Raw).Trim() -eq "$PID") { Remove-Item -LiteralPath $Cfg.PidPath -Force } } catch { }
  $Mutex.ReleaseMutex()
}
