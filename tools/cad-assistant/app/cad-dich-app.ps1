# Trợ lý dịch phồn thể: chạy ngầm dưới khay hệ thống suốt buổi làm việc, ở mọi ứng dụng. Bật popup khi:
# bôi chọn chữ Hán bằng chuột, Ctrl+C chữ Hán, lệnh DC trong AutoCAD (C:\Temp\cad_dich_input.txt), lệnh DQ (%TEMP%\cad_scan_new.txt).
# Popup tra từ điển phồn thể, dịch cả câu bằng Ollama hoặc API DeepSeek (nếu bật trong config.json) và lưu bản dịch
# vào thư viện để lần sau gặp lại đúng câu đó thì lấy ngay. Thêm nghĩa từ mới và nạp lại từ điển không cần tắt mở.
# Chạy bằng start-assistant.bat. Lưu file này dạng UTF-8 có BOM.

# -Recovered: run-assistant.ps1 mở lại sau khi chết bất thường (hiện lại ghi chú DC gần nhất).
# -SelfTest <file>: test-them-tu.ps1 chạy trên bản chép tạm, tự thao tác khung thêm từ rồi ghi kết quả vào file.
param([switch]$Recovered, [string]$SelfTest)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
. (Join-Path $PSScriptRoot 'core.ps1')

$Root = Split-Path -Parent $PSScriptRoot
$Cfg = Get-CadConfig $Root
$LogPath = if ($SelfTest) { "$SelfTest.log" } else { Join-Path $env:TEMP 'cad-dich-app.log' }
function Write-Log([string]$Msg) {
  try { Add-Content -LiteralPath $LogPath -Value "$((Get-Date).ToString('s')) $Msg" -Encoding UTF8 } catch { }
}

# Chỉ chạy 1 bản
$created = $false
$Mutex = New-Object System.Threading.Mutex($true, $(if ($SelfTest) { 'Local\CadDichAssistantSelfTest' } else { 'Local\CadDichAssistant' }), [ref]$created)
if (-not $created) { exit 0 }

try {
  $Dict = Import-CadDict $Cfg.DictPath $Cfg.QueuePath
} catch {
  [Windows.Forms.MessageBox]::Show("Không đọc được từ điển:`n$($Cfg.DictPath)`n`n$($_.Exception.Message)", 'Trợ lý dịch phồn thể') | Out-Null
  exit 2
}

# Báo cho cad-dich.lsp biết ứng dụng đang chạy
try {
  $pidDir = Split-Path -Parent $Cfg.PidPath
  if (-not (Test-Path -LiteralPath $pidDir)) { [void](New-Item -ItemType Directory -Path $pidDir) }
  # Thoát đúng cách thì file PID bị xóa. Còn sót nghĩa là lần trước tiến trình bị tắt ngang (hoặc tắt máy).
  if (Test-Path -LiteralPath $Cfg.PidPath) { Write-Log 'CẢNH BÁO: lần chạy trước không thoát bình thường, xem các dòng ngay phía trên.' }
  [IO.File]::WriteAllText($Cfg.PidPath, "$PID")
} catch { Write-Log "PID: $($_.Exception.Message)" }

# Trạng thái dùng chung giữa các sự kiện (biến PowerShell không phân biệt hoa thường: không đặt tên trùng)
$App = @{
  FileStamp = $null; ScanStamp = $null; LastText = ''; LastClip = $null; OwnClip = $null; Segs = @()
  Job = $null; NodeJob = $null; Pending = (New-Object System.Collections.Generic.List[object])
  Tick = 0; AiOffline = $false; Cloud = (Test-CadCloudAi $Cfg); Scan = $null; InTick = $false; Node = (Find-CadNode $Cfg)
  Mouse = $false; Tm = $null; TmHit = $false; TmFiles = $null; TmStamp = ''; Win = $false; MouseDown = $null; SelJob = $null; SelRs = $null; LastSel = ''
  AddReq = $null; AddAt = $null; AddAct = ''; HoldStamp = $null
}
$Categories = @('vật liệu', 'gia công', 'lắp đặt', 'ghi chú')

# Thư viện bản dịch (đọc gộp file của mọi máy nếu có TmSyncDir). File của chính máy này bị hỏng thì cất bản sao
# .bad trước, vì lần lưu sau sẽ ghi đè lên nó.
function Import-Tm {
  $App.TmFiles = Get-CadTmFiles $Cfg
  $r = Import-CadTmFiles $App.TmFiles.Read
  foreach ($e in $r.Errors) {
    Write-Log "TM: $($e.Path): $($e.Message)"
    if ($e.Path -eq $App.TmFiles.Own) {
      try { Copy-Item -LiteralPath $e.Path -Destination "$($e.Path).bad-$((Get-Date).ToString('yyyyMMddHHmmss'))" } catch { }
    }
  }
  $App.TmStamp = Get-CadTmStamp $App.TmFiles.Read
  return ,$r.Map
}

# Máy khác vừa lưu thêm câu (Google Drive đã đồng bộ file về): gộp vào thư viện đang dùng
function Sync-Tm {
  $files = Get-CadTmFiles $Cfg
  $stamp = Get-CadTmStamp $files.Read
  if ($stamp -eq $App.TmStamp) { return }
  $App.TmFiles = $files
  $App.TmStamp = $stamp
  $r = Import-CadTmFiles $files.Read
  $n = 0
  foreach ($it in $r.Map.Values) { if (Merge-CadTmItem $App.Tm $it) { $n++ } }
  if ($n) { Write-Log "TM: gộp $n câu từ máy khác" }
}

$App.Tm = New-CadTm
try { $App.Tm = Import-Tm } catch { Write-Log "TM: $($_.Exception.Message)" }
if (-not $App.TmFiles) { $App.TmFiles = [pscustomobject]@{ Own = $Cfg.TmPath; Read = @($Cfg.TmPath) } }
if ($Cfg.TmSyncDir) { Write-Log "TM: đồng bộ qua $($Cfg.TmSyncDir), máy này ghi $($App.TmFiles.Own), $($App.Tm.Count) câu" }

# Hàm Windows để biết chuột đang bấm và cửa sổ nào đang được dùng (dịch khi bôi chọn, popup không cướp con trỏ).
# Máy chặn Add-Type (chế độ ConstrainedLanguage) thì tắt hai việc đó, phần còn lại vẫn chạy.
# GetAsyncKeyState (đọc nút chuột) dễ bị phần mềm bảo mật nghi ngờ: chỉ khai báo khi bật WatchSelection.
try {
  if ($Cfg.WatchSelection) {
    Add-Type -Namespace CadDich -Name Mouse -MemberDefinition '[DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vKey);'
    $App.Mouse = $true
  }
} catch { Write-Log "Add-Type Mouse: $($_.Exception.Message)" }
try {
  Add-Type -Namespace CadDich -Name Win -MemberDefinition @'
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint processId);
'@
  $App.Win = $true
} catch { Write-Log "Add-Type: $($_.Exception.Message)" }

# Lỗi trong sự kiện giao diện: ghi nhật ký rồi chạy tiếp, không để ứng dụng tắt. Phải đặt trước khi tạo cửa sổ.
try { [Windows.Forms.Application]::SetUnhandledExceptionMode([Windows.Forms.UnhandledExceptionMode]::CatchException) }
catch { Write-Log "SetUnhandledExceptionMode: $($_.Exception.Message)" }
[Windows.Forms.Application]::add_ThreadException({
    param($src, $ev)
    $ex = $ev.Exception
    $at = if ($ex.ErrorRecord) { $ex.ErrorRecord.ScriptStackTrace } else { $ex.StackTrace }
    Write-Log "LỖI giao diện: $($ex.Message) | $at"
    try { Set-AllStatus "Có lỗi: $($ex.Message) (đã ghi vào $LogPath)" } catch { }
  })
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
$form.Text = 'Trợ lý dịch phồn thể'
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
$layout.RowCount = 7
foreach ($h in @(@('Absolute', 96), @('Percent', 100), @('AutoSize', 0), @('Absolute', 110), @('AutoSize', 0), @('AutoSize', 0), @('AutoSize', 0))) {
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
$lblAi.Text = $(if (Test-CadCloudAi $Cfg) { 'Bản dịch cả câu (DeepSeek, ghi chú được gửi lên Internet):' } else { 'Bản dịch cả câu (AI):' })
$lblAi.AutoSize = $true
$lblAi.Margin = New-Object Windows.Forms.Padding(0, 8, 0, 2)
$layout.Controls.Add($lblAi, 0, 2)

$txtAi = New-Object Windows.Forms.TextBox
$txtAi.Multiline = $true
$txtAi.ReadOnly = $false   # sửa được bản dịch rồi bấm "Lưu bản dịch"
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
$btnAi = New-Button $buttons $(if (Test-CadCloudAi $Cfg) { 'Dịch cả câu (DeepSeek)' } else { 'Dịch cả câu (AI)' })
$btnCopy = New-Button $buttons 'Copy bản dịch'
$btnTm = New-Button $buttons 'Lưu bản dịch'
$btnAdd = New-Button $buttons 'Thêm từ...'
$btnSave = New-Button $buttons 'Lưu để ôn tập'
$btnClose = New-Button $buttons 'Đóng'

# Khung thêm từ: nằm ngay trong popup, ẩn/hiện. Không dùng hộp modal (ShowDialog) vì nó chạy vòng lặp sự kiện lồng.
# Open là cờ riêng: thuộc tính Visible của WinForms còn phụ thuộc popup và tab đang hiện.
$AddUi = @{ Open = $false; Start = ''; Context = '' }
$AddUi.Panel = New-Object Windows.Forms.TableLayoutPanel
$AddUi.Panel.AutoSize = $true
$AddUi.Panel.Dock = 'Fill'
$AddUi.Panel.Visible = $false
$AddUi.Panel.ColumnCount = 4
$AddUi.Panel.BackColor = [Drawing.Color]::FromArgb(245, 248, 252)
foreach ($w in @(@('AutoSize', 0), @('Percent', 50), @('AutoSize', 0), @('Percent', 50))) {
  [void]$AddUi.Panel.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle($w[0], $w[1])))
}
foreach ($k in 'Tc', 'Py', 'Zy', 'Vi') {
  $AddUi[$k] = New-Object Windows.Forms.TextBox
  $AddUi[$k].Dock = 'Fill'
}
$AddUi.Tc.Font = $FontList
$AddUi.Zy.Font = $FontList
$AddUi.Cat = New-Object Windows.Forms.ComboBox
$AddUi.Cat.DropDownStyle = 'DropDownList'
$AddUi.Cat.Dock = 'Fill'
[void]$AddUi.Cat.Items.AddRange([object[]]$Categories)
$AddUi.Cat.SelectedItem = 'ghi chú'
foreach ($f in @(@('Chữ', 'Tc', 0, 0, 1), @('Loại', 'Cat', 2, 0, 1), @('Pinyin', 'Py', 0, 1, 1), @('Zhuyin', 'Zy', 2, 1, 1), @('Nghĩa', 'Vi', 0, 2, 3))) {
  $AddUi.Panel.Controls.Add((New-Label $f[0]), $f[2], $f[3])
  $AddUi.Panel.Controls.Add($AddUi[$f[1]], ($f[2] + 1), $f[3])
  $AddUi.Panel.SetColumnSpan($AddUi[$f[1]], $f[4])
}
$AddUi.Hint = New-Label 'Ô Chữ sửa được để tách cụm (ví dụ chỉ giữ 高程). Pinyin gõ số thanh: gao1 cheng2; để trống thì máy tự lấy và đánh dấu cần kiểm. Zhuyin để trống sẽ tự sinh.'
$AddUi.Panel.Controls.Add($AddUi.Hint, 0, 3)
$AddUi.Panel.SetColumnSpan($AddUi.Hint, 4)
$AddUi.Err = New-Label ''
$AddUi.Err.ForeColor = [Drawing.Color]::Firebrick
$AddUi.Panel.Controls.Add($AddUi.Err, 0, 4)
$AddUi.Panel.SetColumnSpan($AddUi.Err, 4)
$addBar = New-Object Windows.Forms.FlowLayoutPanel
$addBar.AutoSize = $true
$addBar.Dock = 'Fill'
$AddUi.Panel.Controls.Add($addBar, 0, 5)
$AddUi.Panel.SetColumnSpan($addBar, 4)
$AddUi.Ok = New-Button $addBar 'Lưu vào từ điển'
$AddUi.Cancel = New-Button $addBar 'Hủy'
$layout.Controls.Add($AddUi.Panel, 0, 6)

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

# Passive: bật do Ctrl+C hoặc bôi chọn ở ứng dụng khác. Popup hiện lên trên cùng nhưng trả con trỏ
# về cửa sổ đang làm việc, để người dùng gõ / bôi chọn tiếp mà không phải bấm lại.
function Show-Popup([bool]$Passive) {
  $prev = [IntPtr]::Zero
  if ($Passive -and $App.Win) { $prev = [CadDich.Win]::GetForegroundWindow() }
  if (-not $form.Visible) {
    $scr = [Windows.Forms.Screen]::FromPoint([Windows.Forms.Cursor]::Position).WorkingArea
    $form.Location = New-Object Drawing.Point(($scr.Right - $form.Width - 12), ($scr.Bottom - $form.Height - 12))
    $form.Show()
  }
  if ($prev -ne [IntPtr]::Zero) { [void][CadDich.Win]::SetForegroundWindow($prev) }
  else { $form.Activate() }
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

function Show-Note([string]$Text, [bool]$Passive) {
  if ($Text -eq $App.LastText -and $form.Visible) {
    if (-not $Passive) { $tabs.SelectedTab = $tabNote; $form.Activate() }
    return
  }
  $tabs.SelectedTab = $tabNote
  $App.AddReq = $null   # ghi chú mới: bỏ yêu cầu thêm từ của ghi chú cũ
  if ($AddUi.Open) { Close-AddPanel }   # chỉ tới đây khi chưa gõ dở (xem nhịp đồng hồ)
  $App.LastText = $Text
  Update-NoteView $Text
  # Câu đã có trong thư viện: lấy bản dịch đã lưu, không gọi AI
  $hit = Find-CadTm $App.Tm $Text
  $App.TmHit = [bool]$hit
  if ($hit) {
    $txtAi.Text = [string]$hit.vi
    Set-AiBox $true
    $how = if ($hit.edited) { 'bản đã sửa tay' } else { "AI $($hit.model)" }
    Set-Status "$($lblStatus.Text)  Bản dịch lấy từ thư viện ($how, lưu $((Get-CadTmTime $hit).Replace('T', ' '))), không gọi AI."
    Show-Popup $Passive
    return
  }
  $txtAi.Text = ''
  Set-AiBox (-not $App.AiOffline)
  Show-Popup $Passive
  if ($miAi.Checked -and -not $App.AiOffline) { Start-AiTranslate }
}

# Ghi 1 câu vào thư viện. Bản AI không tự ghi đè bản người dùng đã sửa tay.
function Save-TmEntry([string]$Text, [string]$Vi, [string]$Model, [bool]$Edited) {
  $old = Find-CadTm $App.Tm $Text
  if (-not $Edited -and $old -and $old.edited) { return 'Thư viện vẫn giữ bản đã sửa tay (bấm Lưu bản dịch để thay).' }
  if (-not (Set-CadTm $App.Tm $Text $Vi $Model $Edited)) { return '' }
  try {
    Save-CadTm $App.TmFiles.Own $App.Tm
    $App.TmStamp = Get-CadTmStamp $App.TmFiles.Read
    return "Đã lưu vào thư viện ($($App.Tm.Count) câu)."
  } catch {
    Write-Log "TM: $($App.TmFiles.Own): $($_.Exception.Message)"
    if ($App.TmFiles.Own -eq $Cfg.TmPath) { return "Không ghi được thư viện: $($_.Exception.Message)" }
    # Thư mục đồng bộ không ghi được (Google Drive chưa chạy, mất ổ G:...): lưu tạm trên máy, lần sau tự chép sang
    try { Save-CadTm $Cfg.TmPath $App.Tm; return 'Chưa ghi được vào thư mục đồng bộ, đã lưu tạm trên máy (lần lưu sau tự chép sang).' }
    catch { return "Không ghi được thư viện: $($_.Exception.Message)" }
  }
}

# ---------- Dịch khi bôi chọn chữ ----------
# Mỗi nhịp đồng hồ xem nút chuột trái: nhả ra sau khi kéo (lệch từ 8 điểm ảnh) là có thể vừa bôi chọn.
# Hỏi chữ đang chọn qua UI Automation ở luồng nền (không đụng Clipboard, không gửi phím Ctrl+C).
# Chạy được ở ứng dụng có hỗ trợ (Word, Notepad, Edge, Chrome...). Ứng dụng không hỗ trợ thì dùng Ctrl+C.
$SelScript = {
  try {
    Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
    $el = [Windows.Automation.AutomationElement]::FocusedElement
    $walker = [Windows.Automation.TreeWalker]::ControlViewWalker
    for ($i = 0; $el -and $i -lt 6; $i++) {
      $pat = $null
      if ($el.TryGetCurrentPattern([Windows.Automation.TextPattern]::Pattern, [ref]$pat)) {
        $sb = New-Object Text.StringBuilder
        foreach ($r in $pat.GetSelection()) { [void]$sb.Append($r.GetText(4001)) }
        return $sb.ToString()
      }
      $el = $walker.GetParent($el)
    }
  } catch { }
  return ''
}

function Test-Selection {
  $down = ([CadDich.Mouse]::GetAsyncKeyState(1) -band 0x8000) -ne 0
  $pos = [Windows.Forms.Cursor]::Position
  if ($down) { if (-not $App.MouseDown) { $App.MouseDown = $pos }; return }
  if (-not $App.MouseDown) { return }
  $start = $App.MouseDown
  $App.MouseDown = $null
  if ([Math]::Abs($pos.X - $start.X) + [Math]::Abs($pos.Y - $start.Y) -lt 8) { return }   # bấm chuột, không kéo
  if ($App.SelJob -or [Windows.Forms.Form]::ActiveForm) { return }
  $procId = [uint32]0
  [void][CadDich.Win]::GetWindowThreadProcessId([CadDich.Win]::GetForegroundWindow(), [ref]$procId)
  if (-not $procId -or $procId -eq $PID) { return }
  $name = ''
  try { $name = (Get-Process -Id $procId -ErrorAction Stop).ProcessName } catch { }
  if (@($Cfg.SelectionIgnore) -contains $name) { return }
  if (-not $App.SelRs) {
    $App.SelRs = [RunspaceFactory]::CreateRunspace()
    $App.SelRs.Open()
  }
  $ps = [PowerShell]::Create()
  $ps.Runspace = $App.SelRs
  [void]$ps.AddScript($SelScript.ToString())
  $App.SelJob = @{ PS = $ps; Handle = $ps.BeginInvoke(); Started = Get-Date }
}

function Test-SelJob {
  $job = $App.SelJob
  if (-not $job) { return }
  if (-not $job.Handle.IsCompleted) {
    # Ứng dụng kia treo: bỏ luồng này, lần sau tạo luồng mới
    if (((Get-Date) - $job.Started).TotalSeconds -gt 3) {
      $App.SelJob = $null
      try { [void]$job.PS.BeginStop($null, $null) } catch { }
      $App.SelRs = $null
    }
    return
  }
  $App.SelJob = $null
  $text = ''
  try { $text = [string]($job.PS.EndInvoke($job.Handle) | Select-Object -First 1) } catch { }
  $job.PS.Dispose()
  $text = $text.Trim()
  if (-not $text -or $text.Length -gt 4000 -or $text -eq $App.LastSel) { return }
  $App.LastSel = $text
  if ((Test-CadHasHan $text) -and -not (Test-AddDirty)) { Show-Note $text $true }
}

# ---------- Dịch cả câu bằng Ollama trên máy hoặc API DeepSeek (chạy nền, không làm đơ popup) ----------
# DeepSeek: thân yêu cầu dựng sẵn ở luồng chính (New-CadDeepSeekBody), luồng nền chỉ gửi và trả lại chuỗi JSON thô.
$AiScript = {
  param($Provider, $Url, $Model, $Prompt, $Key, $CloudBody)
  function Invoke-Http($Method, $Uri, $Body, $TimeoutMs, $Key) {
    $req = [Net.HttpWebRequest]::Create($Uri)
    $req.Method = $Method
    $req.Timeout = $TimeoutMs
    $req.ReadWriteTimeout = $TimeoutMs
    if ($Key) {
      $req.Headers.Add('Authorization', "Bearer $Key")
      $req.Proxy = [Net.WebRequest]::GetSystemWebProxy()   # mạng công ty có thể đi qua proxy
      $req.Proxy.Credentials = [Net.CredentialCache]::DefaultCredentials
    } else {
      $req.Proxy = $null   # Ollama trên máy
    }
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
  if ($Provider -eq 'deepseek') {
    if (-not $Key) { return @{ Ok = $false; Kind = 'nokey' } }
    # Windows PowerShell 5.1 có thể mặc định chưa bật TLS 1.2
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    try {
      # Dò lúc mở: chỉ hỏi danh sách model để kiểm khóa và mạng, không gửi ghi chú nào
      if (-not $Prompt) { [void](Invoke-Http 'GET' "$Url/models" $null 8000 $Key); return @{ Ok = $true; Kind = 'probe'; Model = $Model } }
      return @{ Ok = $true; Kind = 'raw'; Model = $Model; Raw = (Invoke-Http 'POST' "$Url/chat/completions" $CloudBody 60000 $Key) }
    } catch {
      $e = $_.Exception
      while ($e -and -not ($e -is [Net.WebException])) { $e = $e.InnerException }
      $status = 0
      $detail = $_.Exception.Message
      if ($e) {
        $detail = $e.Message
        if ($e.Response) {
          $status = [int]$e.Response.StatusCode
          try {
            $rd = New-Object IO.StreamReader($e.Response.GetResponseStream(), [Text.Encoding]::UTF8)
            $msg = ($rd.ReadToEnd() | ConvertFrom-Json).error.message
            $rd.Close()
            if ($msg) { $detail = [string]$msg }
          } catch { }
        }
      }
      return @{ Ok = $false; Kind = 'http'; Status = $status; Error = $detail }
    }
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
  if ($App.Cloud) {
    $body = if ($Prompt) { New-CadDeepSeekBody $Cfg $Prompt } else { '' }
    [void]$ps.AddScript($AiScript.ToString()).AddArgument('deepseek').AddArgument(([string]$Cfg.DeepSeekUrl).TrimEnd('/')).AddArgument($Cfg.DeepSeekModel).AddArgument($Prompt).AddArgument((Get-CadAiKey $Cfg)).AddArgument($body)
  } else {
    [void]$ps.AddScript($AiScript.ToString()).AddArgument('ollama').AddArgument($Cfg.OllamaUrl).AddArgument($Cfg.Model).AddArgument($Prompt).AddArgument('').AddArgument('')
  }
  $App.Job = @{ PS = $ps; Handle = $ps.BeginInvoke(); Started = Get-Date; Text = $App.LastText; Probe = $Probe }
}

function Start-AiTranslate {
  if (-not $App.LastText) { return }
  Start-AiJob (Get-CadPrompt $App.LastText $App.Segs) $false
  $txtAi.Text = ''
  $who = if ($App.Cloud) { 'DeepSeek (qua Internet)' } else { 'AI' }
  Set-Status "$($lblStatus.Text)  Đang dịch cả câu bằng $who..."
}

function Get-AiFailText($Res) {
  switch ($Res.Kind) {
    'offline' { if ($App.Cloud) { return "Không kết nối được DeepSeek ($($Res.Error)). Chế độ từ điển Offline." } else { return 'Chế độ từ điển Offline.' } }
    'nomodel' { return "Chế độ từ điển Offline (Ollama chưa có model $($Cfg.Model): ollama pull $($Cfg.Model))." }
    'nokey' { return 'Chưa có API key DeepSeek (đặt biến môi trường DEEPSEEK_API_KEY, xem HUONG-DAN-CAD.md mục 4). Chế độ từ điển Offline.' }
    'badkey' { return 'API key DeepSeek sai hoặc đã bị thu hồi. Chế độ từ điển Offline.' }
    'nobalance' { return 'Tài khoản DeepSeek hết tiền, nạp thêm ở platform.deepseek.com. Vẫn tra từ điển bình thường.' }
    'busy' { return 'DeepSeek đang quá tải hoặc gửi quá nhanh, thử lại sau ít phút.' }
    default { return "AI lỗi: $($Res.Error)" }
  }
}

# Máy không có AI (hoặc chưa có khóa DeepSeek): thu gọn ô bản dịch AI, chỉ ghi "Chế độ từ điển Offline"
function Set-AiOffline([bool]$Off) {
  $App.AiOffline = $Off
  Set-AiBox ((-not $Off) -or $App.TmHit)   # câu lấy từ thư viện thì vẫn hiện bản dịch
}

function Set-AiBox([bool]$Show) {
  $lblAi.Visible = $Show
  $txtAi.Visible = $Show
  $layout.RowStyles[3].Height = $(if ($Show) { 110 } else { 0 })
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
  if ($res.Kind -eq 'http') { $res.Kind = Get-CadAiErrorKind $res.Status }
  if ($res.Kind -eq 'raw') {
    try {
      $reply = ConvertFrom-CadDeepSeekReply $res.Raw
      $res = @{ Ok = $true; Model = $(if ($reply.Model) { $reply.Model } else { $res.Model }); Text = $reply.Text; Tokens = $reply.Tokens }
    } catch { $res = @{ Ok = $false; Kind = 'error'; Error = "đọc trả lời DeepSeek: $($_.Exception.Message)" } }
  }
  if (@('offline', 'nomodel', 'nokey', 'badkey') -contains $res.Kind) { Set-AiOffline $true }
  elseif ($res.Ok) { Set-AiOffline $false }
  if ($res.Kind -and $res.Kind -ne 'probe' -and $res.Error) { Write-Log "AI ($($res.Kind)): $($res.Error)" }
  if ($job.Probe) {
    if ($App.AiOffline -and -not $lblStatus.Text) { Set-Status (Get-AiFailText $res) }
    return
  }
  # Lưu vào thư viện cả khi popup đã chuyển sang câu khác (đã tốn token thì giữ lại)
  $tmNote = if ($res.Ok) { Save-TmEntry $job.Text $res.Text $res.Model $false } else { '' }
  if ($job.Text -ne $App.LastText) { return }   # popup đã chuyển sang ghi chú khác
  if ($res.Ok) {
    $txtAi.Text = $res.Text
    $App.TmHit = $false
    $used = if ($res.Tokens) { ", $($res.Tokens) token" } else { '' }
    Set-Status "Đã dịch bằng AI ($($res.Model)$used). $tmNote Bản dịch AI cần đối chiếu với bảng thuật ngữ."
  } else {
    Set-Status (Get-AiFailText $res)
  }
}

# ---------- Thêm từ mới vào từ điển ----------
# Nạp đè ngay vào bộ nhớ, ghi hàng chờ, rồi gọi add-terms.mjs (Node.js) chạy nền để ghi cad-terms-tc.json
# và build lại dict-tc-offline.json; xong thì nạp lại từ điển. Trong lúc Node chạy, từ mới chờ ở App.Pending.
function Save-UserTerms($Items) {
  $items = @($Items | Where-Object { $_ })
  if (-not $items.Count) { return }
  Write-Log 'Thêm từ: lưu, nạp vào bộ nhớ'
  [void](Add-CadOverlay $Dict $items)
  $words = ($items | ForEach-Object { $_.tc }) -join ', '
  Set-AllStatus "Đã thêm $words, tra được ngay. Đang ghi vào file từ điển..."
  if ($App.NodeJob) {
    foreach ($it in $items) { $App.Pending.Add($it) }
  } else {
    try { [void](Add-CadQueue $Cfg.QueuePath $items) }
    catch { Set-AllStatus "Không ghi được hàng chờ $($Cfg.QueuePath): $($_.Exception.Message)"; Write-Log "Queue: $($_.Exception.Message)" }
    Write-Log 'Thêm từ: đã ghi hàng chờ, gọi Node.js'
    Start-NodeBuild
  }
  Write-Log 'Thêm từ: dựng lại bảng'
  if ($App.LastText) { Update-NoteView $App.LastText }
  Write-Log 'Thêm từ: xong'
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
# Sự kiện chuột và nút chỉ ghi yêu cầu (AddReq, AddAct); nhịp đồng hồ mới làm (Invoke-AddActions), để bảng không bị
# dựng lại khi sự kiện của nó còn dở. Mở sau thời gian bấm đúp để cú bấm thứ hai không rơi vào dòng khác.
function Request-AddTerm([string]$Text) {
  Write-Log "Thêm từ: bấm '$Text'"
  $App.AddReq = $Text
  $App.AddAt = (Get-Date).AddMilliseconds([Windows.Forms.SystemInformation]::DoubleClickTime)
}

function Get-AddDraft { return (@($AddUi.Tc.Text, $AddUi.Py.Text, $AddUi.Zy.Text, $AddUi.Vi.Text, [string]$AddUi.Cat.SelectedItem) -join "`n") }

# Đang gõ dở: khung mở và có ô đã đổi so với lúc mở
function Test-AddDirty { return ($AddUi.Open -and (Get-AddDraft) -cne $AddUi.Start) }

function Open-AddPanel([string]$Text, [string]$Context) {
  if (Test-AddDirty) { $AddUi.Err.Text = 'Đang gõ dở từ này: bấm Lưu vào từ điển hoặc Hủy trước.'; return }
  $AddUi.Tc.Text = $Text
  $AddUi.Py.Text = ''; $AddUi.Zy.Text = ''; $AddUi.Vi.Text = ''; $AddUi.Err.Text = ''
  $AddUi.Cat.SelectedItem = 'ghi chú'
  # Từ đã tự thêm trước đây: điền sẵn để sửa
  $cur = $null
  if ($Text -and $Dict.Map.TryGetValue($Text, [ref]$cur)) {
    $h = @($cur)[0]
    if ($h.user) {
      $AddUi.Py.Text = [string]$h.p; $AddUi.Zy.Text = [string]$h.z; $AddUi.Vi.Text = [string]$h.vi
      if ($Categories -contains $h.cat) { $AddUi.Cat.SelectedItem = [string]$h.cat }
    }
  }
  $AddUi.Context = $Context
  $AddUi.Start = Get-AddDraft
  $AddUi.Open = $true
  $AddUi.Panel.Visible = $true
  [void]$(if ($Text) { $AddUi.Vi } else { $AddUi.Tc }).Focus()
  Write-Log "Thêm từ: mở khung cho '$Text'"
}

function Close-AddPanel {
  $AddUi.Open = $false
  $AddUi.Panel.Visible = $false
  Write-Log 'Thêm từ: đóng khung'
}

# Lưu xong mới đóng khung: nếu lưu lỗi thì chữ đã gõ vẫn còn
function Save-AddPanel {
  $tc = Get-CadHanText $AddUi.Tc.Text
  if (-not $tc -or $tc.Length -gt 12) { $AddUi.Err.Text = 'Ô Chữ phải có 1 đến 12 chữ Hán.'; return }
  if (-not $AddUi.Vi.Text.Trim()) { $AddUi.Err.Text = 'Chưa có nghĩa tiếng Việt.'; [void]$AddUi.Vi.Focus(); return }
  Save-UserTerms @([pscustomobject]@{
      tc = $tc; pinyin = $AddUi.Py.Text.Trim(); zhuyin = $AddUi.Zy.Text.Trim(); vi = $AddUi.Vi.Text.Trim()
      category = [string]$AddUi.Cat.SelectedItem; context = $AddUi.Context
    })
  Close-AddPanel
}

function Invoke-AddActions {
  $act = $App.AddAct
  $App.AddAct = ''
  if ($act -and $AddUi.Open) { if ($act -eq 'save') { Save-AddPanel } else { Close-AddPanel } }
  if ($null -eq $App.AddReq -or (Get-Date) -lt $App.AddAt) { return }
  $text = [string]$App.AddReq
  $App.AddReq = $null
  if ($form.Visible) { Open-AddPanel $text $App.LastText }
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
# Lưu (hoặc sửa) bản dịch của câu đang xem vào thư viện. Máy không có AI: bấm lần đầu để mở ô gõ bản dịch.
$btnTm.add_Click({
    if (-not $App.LastText) { Set-Status 'Chưa có câu nào để lưu bản dịch.'; return }
    if (-not $txtAi.Visible) {
      Set-AiBox $true
      [void]$txtAi.Focus()
      Set-Status 'Gõ bản dịch vào ô trên rồi bấm Lưu bản dịch lần nữa.'
      return
    }
    $vi = $txtAi.Text.Trim()
    if (-not $vi) { [void]$txtAi.Focus(); Set-Status 'Gõ bản dịch vào ô trên rồi bấm Lưu bản dịch.'; return }
    $old = Find-CadTm $App.Tm $App.LastText
    if ($old -and [string]$old.vi -ceq $vi) { Set-Status 'Bản dịch này đã có trong thư viện.'; return }
    # Bản AI vừa dịch, chưa sửa chữ nào: lưu như bản AI; có sửa thì đánh dấu là bản sửa tay
    $edited = -not ($old -and -not $old.edited -and [string]$old.vi -ceq $vi)
    $msg = Save-TmEntry $App.LastText $vi 'sửa tay' $edited
    $App.TmHit = $true
    Set-Status $msg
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
    Request-AddTerm (Get-CadHanText $pick)
  })
$AddUi.Ok.add_Click({ $App.AddAct = 'save' })
$AddUi.Cancel.add_Click({ $App.AddAct = 'cancel' })
foreach ($k in 'Tc', 'Py', 'Zy', 'Vi') {
  $AddUi[$k].add_KeyDown({ if ($_.KeyCode -eq 'Enter') { $_.SuppressKeyPress = $true; $App.AddAct = 'save' } })
}
# Bấm vào dòng xám "(chưa có trong từ điển)" là mở khung thêm từ
$list.add_MouseClick({
    $hit = $list.HitTest($_.Location)
    if ($hit.Item -and $hit.Item.Name -eq 'new') { Request-AddTerm $hit.Item.Text }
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

$form.add_KeyDown({ if ($_.KeyCode -eq 'Escape' -and -not $grid.IsCurrentCellInEditMode) { if ($AddUi.Open -and $tabs.SelectedTab -eq $tabNote) { $App.AddAct = 'cancel' } else { $form.Hide() } } })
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
$miSel = New-Object Windows.Forms.ToolStripMenuItem('Dịch khi bôi chọn chữ (kéo chuột)')
$miSel.CheckOnClick = $true
$miSel.Checked = $App.Mouse -and $App.Win
$miSel.Enabled = $App.Mouse -and $App.Win
if ($App.Cloud) {
  # Gửi ra Internet: mặc định chỉ gửi khi bấm nút, không tự gửi mỗi ghi chú (kể cả chữ copy vào Clipboard)
  $miAi = New-Object Windows.Forms.ToolStripMenuItem('Tự gửi mỗi ghi chú lên DeepSeek để dịch')
  $miAi.Checked = [bool]$Cfg.CloudAutoAI
} else {
  $miAi = New-Object Windows.Forms.ToolStripMenuItem('Tự dịch cả câu bằng AI (Ollama)')
  $miAi.Checked = [bool]$Cfg.AutoAI
}
$miAi.CheckOnClick = $true
$miExit = New-Object Windows.Forms.ToolStripMenuItem('Thoát')
[void]$menu.Items.AddRange(@($miShow, $miScan, $miClip, $miSel, $miAi, (New-Object Windows.Forms.ToolStripSeparator), $miExit))

$tray = New-Object Windows.Forms.NotifyIcon
$tray.Icon = New-TrayIcon
$tray.Text = 'Trợ lý dịch phồn thể'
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
function Test-Fresh([string]$Path, [int]$Seconds = 15) {
  $fi = New-Object IO.FileInfo $Path
  return ($fi.Exists -and ((Get-Date).ToUniversalTime() - $fi.LastWriteTimeUtc).TotalSeconds -le $Seconds)
}
# Vừa được mở lại sau khi chết: ghi chú DC trong 30 phút gần đây được hiện lại để làm tiếp
$freshSec = if ($Recovered) { 1800 } else { 15 }
if (-not (Test-Fresh $Cfg.InputPath $freshSec)) { $App.FileStamp = Get-FileStamp $Cfg.InputPath }
if (-not (Test-Fresh $Cfg.ScanPath)) { $App.ScanStamp = Get-FileStamp $Cfg.ScanPath }
$App.LastClip = Get-ClipboardText

$timer = New-Object Windows.Forms.Timer
$timer.Interval = 200
$timer.add_Tick({
    # Gọi Clipboard (OLE) có thể bơm thông điệp, nhịp sau chen vào giữa nhịp trước: bỏ qua nhịp chen
    if ($App.InTick) { return }
    $App.InTick = $true
    try {
      $App.Tick++
      $stamp = Get-FileStamp $Cfg.InputPath
      if ($stamp -and $stamp -ne $App.FileStamp -and (Test-AddDirty)) {
        # Đang gõ dở nghĩa: giữ chữ đã gõ, báo 1 lần; lưu hoặc hủy xong thì ghi chú mới tự hiện
        if ($App.HoldStamp -ne $stamp) {
          $App.HoldStamp = $stamp
          $tabs.SelectedTab = $tabNote
          Show-Popup
          Set-Status 'Có ghi chú mới từ AutoCAD. Bấm Lưu vào từ điển hoặc Hủy để xem.'
        }
      } elseif ($stamp -and $stamp -ne $App.FileStamp) {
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
            if ($text -and (Test-CadHasHan $text) -and -not (Test-AddDirty)) { $App.LastSel = $text.Trim(); Show-Note $text $true }
          }
        }
      }
      if ($Cfg.TmSyncDir -and ($App.Tick % 25 -eq 0)) { try { Sync-Tm } catch { Write-Log "TM sync: $($_.Exception.Message)" } }   # 5 giây/lần
      if ($miSel.Checked -and $App.Mouse -and $App.Win) { Test-Selection }
      Test-SelJob
      Test-AiJob
      Test-NodeJob
      Invoke-AddActions
    } catch {
      Write-Log "Tick: $($_.Exception.Message) | $($_.ScriptStackTrace)"
      try { Set-AllStatus "Có lỗi: $($_.Exception.Message) (đã ghi nhật ký)" } catch { }
    } finally { $App.InTick = $false }
  })
$timer.Start()
Write-Log "Khởi động$(if ($Recovered) { ' lại sau khi chết bất thường' }), PID $PID, từ điển $($Dict.Count) mục, Node.js: $(if ($App.Node) { $App.Node } else { 'không có' })."

# Dò Ollama ngay lúc mở để máy không có AI chỉ hiện "Chế độ từ điển Offline"
Start-AiJob '' $true
# Từ còn trong hàng chờ từ lần trước (máy lúc đó chưa có Node.js, hoặc từ bị lỗi): thử ghi lại
if ((Read-CadQueue $Cfg.QueuePath).Count -and $App.Node) { Start-NodeBuild }

if ($SelfTest) { . (Join-Path $PSScriptRoot 'selftest-ui.ps1') }

$ExitCode = 0
try {
  [Windows.Forms.Application]::Run($Ctx)
  Write-Log 'Thoát bình thường.'
} catch {
  $ExitCode = 1
  Write-Log "THOÁT DO LỖI: $($_.Exception.Message) | $($_.ScriptStackTrace)"
} finally {
  $timer.Stop()
  Stop-AiJob
  if ($App.SelRs) { try { $App.SelRs.Dispose() } catch { } }
  if ($App.Pending.Count) { try { [void](Add-CadQueue $Cfg.QueuePath $App.Pending.ToArray()) } catch { } }
  $tray.Visible = $false
  $tray.Dispose()
  try { if ((Get-Content -LiteralPath $Cfg.PidPath -Raw).Trim() -eq "$PID") { Remove-Item -LiteralPath $Cfg.PidPath -Force } } catch { }
  $Mutex.ReleaseMutex()
}
exit $ExitCode
