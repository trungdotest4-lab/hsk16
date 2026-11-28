# Trợ lý dịch CAD: chạy ngầm dưới khay hệ thống, theo dõi C:\Temp\cad_dich_input.txt (lệnh DC),
# %TEMP%\cad_scan_new.txt (lệnh DQ) và Clipboard. Bật popup tra từ điển phồn thể (dịch cả câu bằng Ollama nếu máy có),
# cho thêm nghĩa từ mới và nạp lại từ điển ngay, không cần tắt mở.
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
  $Dict = Import-CadDict $Cfg.DictPath $Cfg.QueuePath
} catch {
  [Windows.Forms.MessageBox]::Show("Không đọc được từ điển:`n$($Cfg.DictPath)`n`n$($_.Exception.Message)", 'Trợ lý dịch CAD') | Out-Null
  exit 1
}

# Báo cho cad-dich.lsp biết ứng dụng đang chạy
try {
  $pidDir = Split-Path -Parent $Cfg.PidPath
  if (-not (Test-Path -LiteralPath $pidDir)) { [void](New-Item -ItemType Directory -Path $pidDir) }
  [IO.File]::WriteAllText($Cfg.PidPath, "$PID")
} catch { Write-Log "PID: $($_.Exception.Message)" }

# Trạng thái dùng chung giữa các sự kiện (biến PowerShell không phân biệt hoa thường: không đặt tên trùng)
$App = @{
  FileStamp = $null; ScanStamp = $null; LastText = ''; LastClip = $null; OwnClip = $null; Segs = @()
  Job = $null; NodeJob = $null; Pending = (New-Object System.Collections.Generic.List[object])
  Tick = 0; AiOffline = $false; Scan = $null; Modal = $false; Node = (Find-CadNode $Cfg)
}
$Categories = @('vật liệu', 'gia công', 'lắp đặt', 'ghi chú')

[Windows.Forms.Application]::EnableVisualStyles()
$FontHan = New-Object Drawing.Font('Microsoft JhengHei UI', 20)
$FontList = New-Object Drawing.Font('Microsoft JhengHei UI', 11)
$FontUi = New-Object Drawing.Font('Segoe UI', 10)

function New-Button($Panel, [string]$Text) {
  $b = New-Object Windows.Forms.Button
  $b.Text = $Text
  $b.AutoSize = $true
  $b.Padding = New-Object Windows.Forms.Padding(6, 2, 6, 2)
  $Panel.Controls.Add($b)
  return $b
}

function New-Label([string]$Text) {
  $l = New-Object Windows.Forms.Label
  $l.Text = $Text
  $l.AutoSize = $true
  $l.MaximumSize = New-Object Drawing.Size(560, 0)
  $l.ForeColor = [Drawing.Color]::DimGray
  $l.Margin = New-Object Windows.Forms.Padding(0, 4, 0, 4)
  return $l
}

# ---------- Cửa sổ ----------
$form = New-Object Windows.Forms.Form
$form.Text = 'Trợ lý dịch CAD'
$form.TopMost = $true
$form.ShowInTaskbar = $false
$form.FormBorderStyle = 'SizableToolWindow'
$form.StartPosition = 'Manual'
$form.Size = New-Object Drawing.Size(620, 640)
$form.MinimumSize = New-Object Drawing.Size(440, 440)
$form.KeyPreview = $true
$form.Font = $FontUi

$tabs = New-Object Windows.Forms.TabControl
$tabs.Dock = 'Fill'
$tabNote = New-Object Windows.Forms.TabPage('Dịch ghi chú')
$tabScan = New-Object Windows.Forms.TabPage('Từ mới từ bản vẽ')
$tabs.TabPages.Add($tabNote)
$tabs.TabPages.Add($tabScan)
$form.Controls.Add($tabs)

# ---------- Tab 1: dịch ghi chú (lệnh DC, Clipboard) ----------
$layout = New-Object Windows.Forms.TableLayoutPanel
$layout.Dock = 'Fill'
$layout.Padding = New-Object Windows.Forms.Padding(6)
$layout.ColumnCount = 1
$layout.RowCount = 6
foreach ($h in @(@('Absolute', 96), @('Percent', 100), @('AutoSize', 0), @('Absolute', 110), @('AutoSize', 0), @('AutoSize', 0))) {
  [void]$layout.RowStyles.Add((New-Object Windows.Forms.RowStyle($h[0], $h[1])))
}
$tabNote.Controls.Add($layout)

$txtSrc = New-Object Windows.Forms.TextBox
$txtSrc.Multiline = $true
$txtSrc.ReadOnly = $true
$txtSrc.HideSelection = $false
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
foreach ($c in @(@('Chữ', 100), @('Pinyin', 110), @('Zhuyin', 120), @('Nghĩa', 220))) { [void]$list.Columns.Add($c[0], $c[1]) }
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

$lblStatus = New-Label ''
$layout.Controls.Add($lblStatus, 0, 4)

$buttons = New-Object Windows.Forms.FlowLayoutPanel
$buttons.AutoSize = $true
$buttons.Dock = 'Fill'
$buttons.WrapContents = $true
$layout.Controls.Add($buttons, 0, 5)
$btnAi = New-Button $buttons 'Dịch cả câu (AI)'
$btnCopy = New-Button $buttons 'Copy bản dịch'
$btnAdd = New-Button $buttons 'Thêm từ...'
$btnSave = New-Button $buttons 'Lưu để ôn tập'
$btnClose = New-Button $buttons 'Đóng'

# ---------- Tab 2: từ mới từ bản vẽ (lệnh DQ) ----------
$scanLayout = New-Object Windows.Forms.TableLayoutPanel
$scanLayout.Dock = 'Fill'
$scanLayout.Padding = New-Object Windows.Forms.Padding(6)
$scanLayout.ColumnCount = 1
$scanLayout.RowCount = 5
foreach ($h in @(@('AutoSize', 0), @('AutoSize', 0), @('Percent', 100), @('AutoSize', 0), @('AutoSize', 0))) {
  [void]$scanLayout.RowStyles.Add((New-Object Windows.Forms.RowStyle($h[0], $h[1])))
}
$tabScan.Controls.Add($scanLayout)

$lblScanInfo = New-Label 'Chưa có dữ liệu quét. Trong AutoCAD gõ DQ, chọn vùng hoặc Enter để quét cả bản vẽ.'
$lblScanInfo.ForeColor = [Drawing.Color]::Black
$scanLayout.Controls.Add($lblScanInfo, 0, 0)
$scanLayout.Controls.Add((New-Label 'Gõ nghĩa vào cột Nghĩa rồi bấm Cập nhật hệ thống. Pinyin gõ số thanh (gao1 cheng2), để trống thì máy tự lấy và đánh dấu cần kiểm; zhuyin tự sinh. Muốn tách cụm thì sửa cột Chữ, thêm dòng mới ở cuối bảng.'), 0, 1)

$grid = New-Object Windows.Forms.DataGridView
$grid.Dock = 'Fill'
$grid.AllowUserToAddRows = $true
$grid.AllowUserToDeleteRows = $true
$grid.RowHeadersVisible = $false
$grid.EditMode = 'EditOnEnter'
$grid.BackgroundColor = [Drawing.Color]::White
$grid.Font = $FontList
$grid.ColumnHeadersDefaultCellStyle.Font = $FontUi
function New-GridColumn([string]$Name, [string]$Header, [int]$Width, [bool]$ReadOnly) {
  $col = New-Object Windows.Forms.DataGridViewTextBoxColumn
  $col.Name = $Name
  $col.HeaderText = $Header
  $col.Width = $Width
  $col.ReadOnly = $ReadOnly
  $col.SortMode = 'NotSortable'
  return $col
}
$colCat = New-Object Windows.Forms.DataGridViewComboBoxColumn
$colCat.Name = 'Cat'
$colCat.HeaderText = 'Loại'
$colCat.Width = 90
$colCat.FlatStyle = 'Flat'
[void]$colCat.Items.AddRange([object[]]$Categories)
$colVi = New-GridColumn 'Vi' 'Nghĩa tiếng Việt' 180 $false
$colVi.AutoSizeMode = 'Fill'
$colVi.MinimumWidth = 120
[void]$grid.Columns.Add((New-GridColumn 'Times' 'Lần' 44 $true))
[void]$grid.Columns.Add((New-GridColumn 'Tc' 'Chữ' 110 $false))
[void]$grid.Columns.Add((New-GridColumn 'Py' 'Pinyin' 100 $false))
[void]$grid.Columns.Add((New-GridColumn 'Zy' 'Zhuyin' 90 $false))
[void]$grid.Columns.Add($colVi)
[void]$grid.Columns.Add($colCat)
[void]$grid.Columns.Add((New-GridColumn 'Ctx' 'Chuỗi trên bản vẽ' 150 $true))
$grid.Columns['Ctx'].DefaultCellStyle.ForeColor = [Drawing.Color]::Gray
$grid.Columns['Times'].DefaultCellStyle.Alignment = 'MiddleRight'
$grid.add_DefaultValuesNeeded({ $_.Row.Cells['Cat'].Value = 'ghi chú' })
$grid.add_DataError({ $_.ThrowException = $false })
$scanLayout.Controls.Add($grid, 0, 2)

$lblScanStatus = New-Label ''
$scanLayout.Controls.Add($lblScanStatus, 0, 3)

$scanButtons = New-Object Windows.Forms.FlowLayoutPanel
$scanButtons.AutoSize = $true
$scanButtons.Dock = 'Fill'
$scanButtons.WrapContents = $true
$scanLayout.Controls.Add($scanButtons, 0, 4)
$btnScanSave = New-Button $scanButtons 'Cập nhật hệ thống'
$btnScanIgnore = New-Button $scanButtons 'Bỏ qua dòng đang chọn'
$btnScanRefresh = New-Button $scanButtons 'Quét lại'
$btnScanClose = New-Button $scanButtons 'Đóng'

function Set-Status([string]$Text) { $lblStatus.Text = $Text }
function Set-ScanStatus([string]$Text) { $lblScanStatus.Text = $Text }
function Set-AllStatus([string]$Text) { $lblStatus.Text = $Text; $lblScanStatus.Text = $Text }

function Show-Popup {
  if (-not $form.Visible) {
    $scr = [Windows.Forms.Screen]::FromPoint([Windows.Forms.Cursor]::Position).WorkingArea
    $form.Location = New-Object Drawing.Point(($scr.Right - $form.Width - 12), ($scr.Bottom - $form.Height - 12))
    $form.Show()
  }
  $form.Activate()
}

# ---------- Bảng tra của 1 ghi chú ----------
function Update-NoteView([string]$Text) {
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
      if ($h.user) { $vi += ' (tự thêm)' }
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
      [void]$item.SubItems.Add('(chưa có trong từ điển, bấm để thêm)')
      $item.ForeColor = [Drawing.Color]::Gray
      $item.Name = 'new'
    }
    [void]$list.Items.Add($item)
  }
  $list.EndUpdate()
  $sw.Stop()
  $mode = if ($App.AiOffline) { ' Chế độ từ điển Offline.' } else { '' }
  Set-Status "Tra từ điển: $found cụm có nghĩa, $($sw.ElapsedMilliseconds) ms.$mode"
}

function Show-Note([string]$Text) {
  $tabs.SelectedTab = $tabNote
  if ($Text -eq $App.LastText -and $form.Visible) { $form.Activate(); return }
  $App.LastText = $Text
  Update-NoteView $Text
  $txtAi.Text = ''
  Show-Popup
  if ($miAi.Checked -and -not $App.AiOffline) { Start-AiTranslate }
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
  if (-not $Prompt) { return @{ Ok = $true; Kind = 'probe'; Model = $pick } }   # chỉ dò xem máy có Ollama không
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

function Start-AiJob([string]$Prompt, [bool]$Probe) {
  Stop-AiJob
  $ps = [PowerShell]::Create()
  [void]$ps.AddScript($AiScript.ToString()).AddArgument($Cfg.OllamaUrl).AddArgument($Cfg.Model).AddArgument($Prompt)
  $App.Job = @{ PS = $ps; Handle = $ps.BeginInvoke(); Started = Get-Date; Text = $App.LastText; Probe = $Probe }
}

function Start-AiTranslate {
  if (-not $App.LastText) { return }
  Start-AiJob (Get-CadPrompt $App.LastText $App.Segs) $false
  $txtAi.Text = ''
  Set-Status "$($lblStatus.Text)  Đang dịch cả câu bằng AI..."
}

# Máy không có Ollama: thu gọn ô bản dịch AI, chỉ ghi "Chế độ từ điển Offline"
function Set-AiOffline([bool]$Off) {
  $App.AiOffline = $Off
  $lblAi.Visible = -not $Off
  $txtAi.Visible = -not $Off
  $layout.RowStyles[3].Height = $(if ($Off) { 0 } else { 110 })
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
  if (-not $res) { $res = @{ Ok = $false; Kind = 'error'; Error = 'không có kết quả' } }
  $res = $res.PSObject.BaseObject   # bỏ lớp bọc PSObject của kết quả luồng nền
  if ($res.Kind -eq 'offline' -or $res.Kind -eq 'nomodel') { Set-AiOffline $true }
  elseif ($res.Ok) { Set-AiOffline $false }
  if ($job.Probe) {
    if ($App.AiOffline -and -not $lblStatus.Text) { Set-Status 'Chế độ từ điển Offline.' }
    return
  }
  if ($job.Text -ne $App.LastText) { return }   # popup đã chuyển sang ghi chú khác
  if ($res.Ok) {
    $txtAi.Text = $res.Text
    Set-Status "Đã dịch bằng AI ($($res.Model)). Bản dịch AI cần đối chiếu với bảng thuật ngữ."
  } else {
    switch ($res.Kind) {
      'offline' { Set-Status 'Chế độ từ điển Offline.' }
      'nomodel' { Set-Status "Chế độ từ điển Offline (Ollama chưa có model $($Cfg.Model): ollama pull $($Cfg.Model))." }
      default { Set-Status "AI lỗi: $($res.Error)"; Write-Log "AI: $($res.Error)" }
    }
  }
}

# ---------- Thêm từ mới vào từ điển ----------
# Nạp đè ngay vào bộ nhớ, ghi hàng chờ, rồi gọi add-terms.mjs (Node.js) chạy nền để ghi cad-terms-tc.json
# và build lại dict-tc-offline.json; xong thì nạp lại từ điển. Trong lúc Node chạy, từ mới chờ ở App.Pending.
function Save-UserTerms($Items) {
  $items = @($Items | Where-Object { $_ })
  if (-not $items.Count) { return }
  [void](Add-CadOverlay $Dict $items)
  $words = ($items | ForEach-Object { $_.tc }) -join ', '
  Set-AllStatus "Đã thêm $words, tra được ngay. Đang ghi vào file từ điển..."
  if ($App.NodeJob) {
    foreach ($it in $items) { $App.Pending.Add($it) }
  } else {
    try { [void](Add-CadQueue $Cfg.QueuePath $items) }
    catch { Set-AllStatus "Không ghi được hàng chờ $($Cfg.QueuePath): $($_.Exception.Message)"; Write-Log "Queue: $($_.Exception.Message)" }
    Start-NodeBuild
  }
  if ($App.LastText) { Update-NoteView $App.LastText }
}

function Start-NodeBuild {
  if ($App.NodeJob) { return }
  if (-not $App.Node) {
    Set-AllStatus 'Đã lưu vào hàng chờ, từ mới tra được ngay. Máy chưa có Node.js nên chưa ghi vào cad-terms-tc.json (xem HANDOVER-WINDOWS.md).'
    return
  }
  $ps = [PowerShell]::Create()
  [void]$ps.AddScript($CadNodeScript.ToString()).AddArgument($App.Node).AddArgument((Join-Path $Root 'add-terms.mjs')).AddArgument($Cfg.QueuePath).AddArgument($Cfg.TermsPath).AddArgument($Cfg.DictPath)
  $App.NodeJob = @{ PS = $ps; Handle = $ps.BeginInvoke(); Started = Get-Date }
}

function Test-NodeJob {
  $job = $App.NodeJob
  if (-not $job) { return }
  if (-not $job.Handle.IsCompleted) {
    if (((Get-Date) - $job.Started).TotalSeconds -gt 90) {
      try { [void]$job.PS.BeginStop($null, $null) } catch { }
      $App.NodeJob = $null
      Set-AllStatus 'Node.js không trả lời sau 90 giây. Từ mới vẫn tra được ngay và còn ở hàng chờ, lần mở sau sẽ ghi lại.'
      Write-Log 'add-terms: quá 90 giây'
    }
    return
  }
  $App.NodeJob = $null
  try { $res = $job.PS.EndInvoke($job.Handle) | Select-Object -First 1 } catch { $res = @{ Ok = $false; Error = $_.Exception.Message } }
  $job.PS.Dispose()
  if ($res) { $res = $res.PSObject.BaseObject }
  $r = ConvertFrom-CadNodeResult $res
  if ($res) { Write-Log ("add-terms: $([string]$res.Out) $([string]$res.Err) $([string]$res.Error)".Trim()) }
  if ($r.ok -and $r.rebuilt) {
    # Nạp lại từ điển vừa build (kèm hàng chờ còn lại và từ đang chờ) mà không tắt ứng dụng
    try {
      $fresh = Import-CadDict $Cfg.DictPath $Cfg.QueuePath
      [void](Add-CadOverlay $fresh $App.Pending)
      $Dict.Map = $fresh.Map
      $Dict.MaxLen = $fresh.MaxLen
      $Dict.Count = $fresh.Count
    } catch { Write-Log "Reload: $($_.Exception.Message)" }
  }
  Set-AllStatus (Format-CadNodeResult $r)
  if ($App.LastText) { Update-NoteView $App.LastText }
  if ($App.Pending.Count) {
    $next = $App.Pending.ToArray()
    $App.Pending.Clear()
    try { [void](Add-CadQueue $Cfg.QueuePath $next) } catch { Write-Log "Queue: $($_.Exception.Message)" }
    Start-NodeBuild
  }
}

# Hộp thêm 1 từ: chữ (sửa được), pinyin, zhuyin, nghĩa, loại. Trả đối tượng từ hoặc $null nếu bấm Hủy.
function Show-AddTermDialog([string]$Text, [string]$Context) {
  $D = @{ Result = $null }
  $dlg = New-Object Windows.Forms.Form
  $dlg.Text = 'Thêm từ vào từ điển'
  $dlg.FormBorderStyle = 'FixedDialog'
  $dlg.MaximizeBox = $false
  $dlg.MinimizeBox = $false
  $dlg.ShowInTaskbar = $false
  $dlg.StartPosition = 'CenterParent'
  $dlg.TopMost = $true
  $dlg.Font = $FontUi
  $dlg.AutoSize = $true
  $dlg.AutoSizeMode = 'GrowAndShrink'

  $t = New-Object Windows.Forms.TableLayoutPanel
  $t.AutoSize = $true
  $t.AutoSizeMode = 'GrowAndShrink'
  $t.ColumnCount = 2
  $t.Padding = New-Object Windows.Forms.Padding(12)
  [void]$t.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle('AutoSize')))
  [void]$t.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle('AutoSize')))
  $dlg.Controls.Add($t)
  function Add-DlgRow([string]$Label, $Ctl) {
    $l = New-Object Windows.Forms.Label
    $l.Text = $Label
    $l.AutoSize = $true
    $l.Anchor = 'Left'
    $l.Margin = New-Object Windows.Forms.Padding(0, 6, 10, 6)
    $Ctl.Width = 320
    $Ctl.Margin = New-Object Windows.Forms.Padding(0, 4, 0, 4)
    $t.Controls.Add($l)
    $t.Controls.Add($Ctl)
  }
  $D.Tc = New-Object Windows.Forms.TextBox
  $D.Tc.Font = New-Object Drawing.Font('Microsoft JhengHei UI', 16)
  $D.Tc.Text = $Text
  $D.Py = New-Object Windows.Forms.TextBox
  $D.Zy = New-Object Windows.Forms.TextBox
  $D.Zy.Font = $FontList
  $D.Vi = New-Object Windows.Forms.TextBox
  $D.Cat = New-Object Windows.Forms.ComboBox
  $D.Cat.DropDownStyle = 'DropDownList'
  [void]$D.Cat.Items.AddRange([object[]]$Categories)
  $D.Cat.SelectedItem = 'ghi chú'
  # Từ đã tự thêm trước đây: điền sẵn để sửa
  $cur = $null
  if ($Text -and $Dict.Map.TryGetValue($Text, [ref]$cur)) {
    $h = @($cur)[0]
    if ($h.user) {
      $D.Py.Text = [string]$h.p; $D.Zy.Text = [string]$h.z; $D.Vi.Text = [string]$h.vi
      if ($Categories -contains $h.cat) { $D.Cat.SelectedItem = [string]$h.cat }
    }
  }
  Add-DlgRow 'Chữ' $D.Tc
  Add-DlgRow 'Pinyin' $D.Py
  Add-DlgRow 'Zhuyin' $D.Zy
  Add-DlgRow 'Nghĩa' $D.Vi
  Add-DlgRow 'Loại' $D.Cat
  $hint = New-Label 'Ô Chữ sửa được để tách cụm (ví dụ chỉ giữ 高程). Pinyin gõ số thanh sau mỗi âm tiết: gao1 cheng2 (5 = thanh nhẹ). Để trống thì máy tự lấy và đánh dấu cần kiểm. Zhuyin để trống sẽ tự sinh từ pinyin.'
  $hint.MaximumSize = New-Object Drawing.Size(420, 0)
  $t.Controls.Add($hint)
  $t.SetColumnSpan($hint, 2)
  $D.Err = New-Label ''
  $D.Err.ForeColor = [Drawing.Color]::Firebrick
  $t.Controls.Add($D.Err)
  $t.SetColumnSpan($D.Err, 2)
  $bar = New-Object Windows.Forms.FlowLayoutPanel
  $bar.AutoSize = $true
  $bar.FlowDirection = 'RightToLeft'
  $bar.Dock = 'Fill'
  $t.Controls.Add($bar)
  $t.SetColumnSpan($bar, 2)
  $cancel = New-Button $bar 'Hủy'
  $cancel.DialogResult = [Windows.Forms.DialogResult]::Cancel
  $ok = New-Button $bar 'Lưu vào từ điển'
  $dlg.AcceptButton = $ok
  $dlg.CancelButton = $cancel
  $ok.add_Click({
      $tc = Get-CadHanText $D.Tc.Text
      if (-not $tc -or $tc.Length -gt 12) { $D.Err.Text = 'Ô Chữ phải có 1 đến 12 chữ Hán.'; return }
      if (-not $D.Vi.Text.Trim()) { $D.Err.Text = 'Chưa có nghĩa tiếng Việt.'; [void]$D.Vi.Focus(); return }
      $D.Result = [pscustomobject]@{
        tc = $tc; pinyin = $D.Py.Text.Trim(); zhuyin = $D.Zy.Text.Trim(); vi = $D.Vi.Text.Trim()
        category = [string]$D.Cat.SelectedItem; context = $Context
      }
      $dlg.DialogResult = [Windows.Forms.DialogResult]::OK
    })
  $dlg.add_Shown({ if ($D.Tc.Text) { [void]$D.Vi.Focus() } else { [void]$D.Tc.Focus() } })
  $App.Modal = $true   # trong lúc mở hộp này: không bật ghi chú mới đè lên
  try { [void]$dlg.ShowDialog($form) } finally { $App.Modal = $false; $dlg.Dispose() }
  return $D.Result
}

function Add-TermFromNote([string]$Text) {
  $r = Show-AddTermDialog $Text $App.LastText
  if ($r) { Save-UserTerms @($r) }
}

# ---------- Tab từ mới từ bản vẽ ----------
function Update-ScanGrid([bool]$KeepTyped) {
  if (-not $App.Scan) { return }
  try { [void]$grid.EndEdit() } catch { [void]$grid.CancelEdit() }   # đang gõ dở trong bảng thì chốt ô trước
  # Giữ lại nghĩa đã gõ mà chưa lưu khi quét lại
  $typed = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
  if ($KeepTyped) {
    foreach ($row in $grid.Rows) {
      if ($row.IsNewRow) { continue }
      $key = [string]$row.Cells['Tc'].Value
      if ($key -and ([string]$row.Cells['Vi'].Value -or [string]$row.Cells['Py'].Value)) {
        $typed[$key] = @([string]$row.Cells['Py'].Value, [string]$row.Cells['Zy'].Value, [string]$row.Cells['Vi'].Value, [string]$row.Cells['Cat'].Value)
      }
    }
  }
  $ignore = Read-CadIgnore $Cfg.IgnorePath
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $cands = Get-CadScanCandidates $Dict $App.Scan.Lines $ignore
  $sw.Stop()
  $grid.Rows.Clear()
  foreach ($c in $cands) {
    $i = $grid.Rows.Add()
    $row = $grid.Rows[$i]
    $row.Cells['Times'].Value = $c.Times
    $row.Cells['Tc'].Value = $c.Text
    $row.Cells['Cat'].Value = 'ghi chú'
    $row.Cells['Ctx'].Value = $c.Context
    $keep = $null
    if ($typed.TryGetValue($c.Text, [ref]$keep)) {
      $row.Cells['Py'].Value = $keep[0]; $row.Cells['Zy'].Value = $keep[1]; $row.Cells['Vi'].Value = $keep[2]
      if ($Categories -contains $keep[3]) { $row.Cells['Cat'].Value = $keep[3] }
    }
  }
  $occ = 0
  foreach ($ln in $App.Scan.Lines) { $occ += $ln.Times }
  $name = if ($App.Scan.Drawing) { $App.Scan.Drawing } else { '(không rõ tên)' }
  $lblScanInfo.Text = "Bản vẽ $($name): $($App.Scan.Lines.Count) chuỗi chữ Hán khác nhau ($occ lần). $($cands.Count) cụm chưa có nghĩa, xếp theo số lần xuất hiện."
  Set-ScanStatus "Đối chiếu từ điển $($Dict.Count) mục trong $($sw.ElapsedMilliseconds) ms.$(if ($App.AiOffline) { ' Chế độ từ điển Offline.' })"
}

function Show-Scan {
  try { $App.Scan = Read-CadScan $Cfg.ScanPath }
  catch { $App.ScanStamp = $null; return }   # AutoCAD đang ghi: đọc lại lần sau
  Update-ScanGrid $false
  $tabs.SelectedTab = $tabScan
  Show-Popup
}

function Get-GridText($Row, [string]$Col) { return ([string]$Row.Cells[$Col].Value).Trim() }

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

# ---------- Nút tab dịch ----------
$btnAi.add_Click({ Start-AiTranslate })
$btnClose.add_Click({ $form.Hide() })
$btnCopy.add_Click({
    $text = if ($txtAi.Visible) { $txtAi.Text.Trim() } else { '' }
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
# Thêm từ: lấy phần chữ đang bôi đen ở ô trên, không có thì lấy dòng đang chọn trong bảng
$btnAdd.add_Click({
    $pick = $txtSrc.SelectedText
    if (-not (Get-CadHanText $pick) -and $list.SelectedItems.Count) { $pick = $list.SelectedItems[0].Text }
    Add-TermFromNote (Get-CadHanText $pick)
  })
# Bấm vào dòng xám "(chưa có trong từ điển)" là mở hộp thêm từ
$list.add_MouseClick({
    $hit = $list.HitTest($_.Location)
    if ($hit.Item -and $hit.Item.Name -eq 'new') { Add-TermFromNote $hit.Item.Text }
  })

# ---------- Nút tab từ mới ----------
$btnScanSave.add_Click({
    [void]$grid.EndEdit()
    $items = New-Object System.Collections.Generic.List[object]
    $done = New-Object System.Collections.Generic.List[object]
    $bad = New-Object System.Collections.Generic.List[string]
    foreach ($row in $grid.Rows) {
      if ($row.IsNewRow) { continue }
      $vi = Get-GridText $row 'Vi'
      if (-not $vi) { continue }
      $raw = Get-GridText $row 'Tc'
      $tc = Get-CadHanText $raw
      if (-not $tc -or $tc -cne ($raw -replace '\s', '') -or $tc.Length -gt 12) { $bad.Add($raw); continue }
      $cat = [string]$row.Cells['Cat'].Value
      if ($Categories -notcontains $cat) { $cat = 'ghi chú' }
      $items.Add([pscustomobject]@{
          tc = $tc; pinyin = (Get-GridText $row 'Py'); zhuyin = (Get-GridText $row 'Zy'); vi = $vi
          category = $cat; context = [string]$row.Cells['Ctx'].Value
        })
      $done.Add($row)
    }
    if (-not $items.Count) {
      if ($bad.Count) { Set-ScanStatus "Ô Chữ chỉ được có 1 đến 12 chữ Hán: $($bad -join ', ')." }
      else { Set-ScanStatus 'Gõ nghĩa tiếng Việt vào cột Nghĩa ở các dòng cần lưu rồi bấm Cập nhật hệ thống.' }
      return
    }
    foreach ($row in $done) { $grid.Rows.Remove($row) }
    Save-UserTerms $items.ToArray()
    # Bỏ các dòng chưa gõ nghĩa mà nay đã được từ điển phủ hết (ví dụ 牆底部高程 sau khi thêm 牆底部 và 高程)
    $gone = New-Object System.Collections.Generic.List[object]
    foreach ($row in $grid.Rows) {
      if ($row.IsNewRow -or (Get-GridText $row 'Vi')) { continue }
      $tc = Get-GridText $row 'Tc'
      if ($tc -and (Get-CadScanRuns $Dict $tc).Count -eq 0) { $gone.Add($row) }
    }
    foreach ($row in $gone) { $grid.Rows.Remove($row) }
    if ($bad.Count) { Set-ScanStatus "$($lblScanStatus.Text) Chưa lưu: $($bad -join ', ') (ô Chữ chỉ được có chữ Hán)." }
  })
$btnScanIgnore.add_Click({
    $idx = New-Object 'System.Collections.Generic.SortedSet[int]'
    foreach ($cell in $grid.SelectedCells) { [void]$idx.Add($cell.RowIndex) }
    $words = New-Object System.Collections.Generic.List[string]
    $rowsToGo = New-Object System.Collections.Generic.List[object]
    foreach ($i in $idx) {
      $row = $grid.Rows[$i]
      if ($row.IsNewRow) { continue }
      $tc = Get-GridText $row 'Tc'
      if ($tc) { $words.Add($tc) }
      $rowsToGo.Add($row)
    }
    if (-not $rowsToGo.Count) { Set-ScanStatus 'Chọn ô ở các dòng muốn bỏ qua (kéo chuột để chọn nhiều dòng).'; return }
    try { if ($words.Count) { Add-CadIgnore $Cfg.IgnorePath $words.ToArray() } }
    catch { Set-ScanStatus "Không ghi được danh sách bỏ qua: $($_.Exception.Message)"; return }
    foreach ($row in $rowsToGo) { $grid.Rows.Remove($row) }
    Set-ScanStatus "Đã bỏ qua $($words -join ', '). Lần quét sau không hiện lại (danh sách ở $($Cfg.IgnorePath))."
  })
$btnScanRefresh.add_Click({
    if (-not $App.Scan) { Set-ScanStatus 'Chưa có dữ liệu quét. Trong AutoCAD gõ DQ.'; return }
    [void]$grid.EndEdit()
    Update-ScanGrid $true
  })
$btnScanClose.add_Click({ $form.Hide() })

$form.add_KeyDown({ if ($_.KeyCode -eq 'Escape' -and -not $grid.IsCurrentCellInEditMode) { $form.Hide() } })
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
$miScan = New-Object Windows.Forms.ToolStripMenuItem('Từ mới từ bản vẽ')
$miClip = New-Object Windows.Forms.ToolStripMenuItem('Theo dõi Clipboard')
$miClip.CheckOnClick = $true
$miClip.Checked = [bool]$Cfg.WatchClipboard
$miAi = New-Object Windows.Forms.ToolStripMenuItem('Tự dịch cả câu bằng AI (Ollama)')
$miAi.CheckOnClick = $true
$miAi.Checked = [bool]$Cfg.AutoAI
$miExit = New-Object Windows.Forms.ToolStripMenuItem('Thoát')
[void]$menu.Items.AddRange(@($miShow, $miScan, $miClip, $miAi, (New-Object Windows.Forms.ToolStripSeparator), $miExit))

$tray = New-Object Windows.Forms.NotifyIcon
$tray.Icon = New-TrayIcon
$tray.Text = 'Trợ lý dịch CAD'
$tray.ContextMenuStrip = $menu
$tray.Visible = $true
$tray.add_DoubleClick({ Show-Popup })
$miShow.add_Click({ $tabs.SelectedTab = $tabNote; Show-Popup })
$miScan.add_Click({ $tabs.SelectedTab = $tabScan; Show-Popup })

$Ctx = New-Object Windows.Forms.ApplicationContext
$miExit.add_Click({ $Ctx.ExitThread() })

# ---------- Theo dõi file và Clipboard (hỏi vòng 200 ms, chạy trên luồng giao diện) ----------
function Get-FileStamp([string]$Path) {
  $fi = New-Object IO.FileInfo $Path
  if (-not $fi.Exists) { return $null }
  return "$($fi.LastWriteTimeUtc.Ticks)-$($fi.Length)"
}

# Lúc mở: file mới ghi trong 15 giây (do lệnh DC/DQ vừa mở ứng dụng) thì hiện ngay, file cũ thì bỏ qua
function Test-Fresh([string]$Path) {
  $fi = New-Object IO.FileInfo $Path
  return ($fi.Exists -and ((Get-Date).ToUniversalTime() - $fi.LastWriteTimeUtc).TotalSeconds -le 15)
}
if (-not (Test-Fresh $Cfg.InputPath)) { $App.FileStamp = Get-FileStamp $Cfg.InputPath }
if (-not (Test-Fresh $Cfg.ScanPath)) { $App.ScanStamp = Get-FileStamp $Cfg.ScanPath }
$App.LastClip = Get-ClipboardText

$timer = New-Object Windows.Forms.Timer
$timer.Interval = 200
$timer.add_Tick({
    try {
      $App.Tick++
      if ($App.Modal) { Test-AiJob; Test-NodeJob; return }
      $stamp = Get-FileStamp $Cfg.InputPath
      if ($stamp -and $stamp -ne $App.FileStamp) {
        $App.FileStamp = $stamp
        $text = $null
        try { $text = Read-CadInput $Cfg.InputPath } catch { $App.FileStamp = $null }  # đang bị khóa: đọc lại lần sau
        if ($text) { Show-Note $text }
      }
      $stamp = Get-FileStamp $Cfg.ScanPath
      if ($stamp -and $stamp -ne $App.ScanStamp) {
        $App.ScanStamp = $stamp
        Show-Scan
      }
      if ($miClip.Checked -and ($App.Tick % 2 -eq 0)) {
        $clip = Get-ClipboardText
        if ($null -ne $clip -and $clip -ne $App.LastClip) {
          $App.LastClip = $clip
          # Bỏ qua khi người dùng đang thao tác trong cửa sổ trợ lý (ví dụ copy 1 ô của bảng từ mới)
          if ($clip -ne $App.OwnClip -and $clip.Length -le 4000 -and -not [Windows.Forms.Form]::ActiveForm) {
            $text = ConvertFrom-CadEscapes $clip
            if ($text -and (Test-CadHasHan $text)) { Show-Note $text }
          }
        }
      }
      Test-AiJob
      Test-NodeJob
    } catch { Write-Log "Tick: $($_.Exception.Message)" }
  })
$timer.Start()
Write-Log "Khởi động, PID $PID, từ điển $($Dict.Count) mục, Node.js: $(if ($App.Node) { $App.Node } else { 'không có' })."

# Dò Ollama ngay lúc mở để máy không có AI chỉ hiện "Chế độ từ điển Offline"
Start-AiJob '' $true
# Từ còn trong hàng chờ từ lần trước (máy lúc đó chưa có Node.js, hoặc từ bị lỗi): thử ghi lại
if ((Read-CadQueue $Cfg.QueuePath).Count -and $App.Node) { Start-NodeBuild }

try {
  [Windows.Forms.Application]::Run($Ctx)
} finally {
  $timer.Stop()
  Stop-AiJob
  if ($App.Pending.Count) { try { [void](Add-CadQueue $Cfg.QueuePath $App.Pending.ToArray()) } catch { } }
  $tray.Visible = $false
  $tray.Dispose()
  try { if ((Get-Content -LiteralPath $Cfg.PidPath -Raw).Trim() -eq "$PID") { Remove-Item -LiteralPath $Cfg.PidPath -Force } } catch { }
  $Mutex.ReleaseMutex()
}
