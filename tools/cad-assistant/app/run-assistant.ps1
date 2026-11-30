# Chạy trợ lý và trông chừng: chết bất thường thì ghi mã thoát vào nhật ký rồi mở lại (giới hạn số lần, xem Get-CadRestart).
# Thoát bằng menu khay thì không mở lại. start-assistant.bat gọi file này. Lưu dạng UTF-8 có BOM.
param(
  [string]$App = (Join-Path $PSScriptRoot 'cad-dich-app.ps1'),
  [string]$Exe = 'powershell.exe',
  [string]$ExeArgs = '-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden',
  [string]$LogPath = (Join-Path $env:TEMP 'cad-dich-app.log'),
  [int]$DelayMs = 1500,
  [switch]$Quiet
)
. (Join-Path $PSScriptRoot 'core.ps1')

function Write-Log([string]$Msg) {
  try { Add-Content -LiteralPath $LogPath -Value "$((Get-Date).ToString('s')) [trông chừng] $Msg" -Encoding UTF8 } catch { }
}

# Nhật ký quá 1 MB thì chuyển sang .old (giữ 1 bản cũ)
try {
  $fi = New-Object IO.FileInfo $LogPath
  if ($fi.Exists -and $fi.Length -gt 1MB) { Move-Item -LiteralPath $LogPath -Destination "$LogPath.old" -Force }
} catch { }

$crashes = New-Object System.Collections.Generic.List[datetime]
$recovered = $false
while ($true) {
  $psi = New-Object Diagnostics.ProcessStartInfo
  $psi.FileName = $Exe
  $psi.Arguments = '{0} -File "{1}"{2}' -f $ExeArgs, $App, $(if ($recovered) { ' -Recovered' } else { '' })
  $psi.UseShellExecute = $false
  $psi.CreateNoWindow = $true
  $psi.RedirectStandardError = $true
  try { $proc = [Diagnostics.Process]::Start($psi) } catch { Write-Log "không mở được trợ lý: $($_.Exception.Message)"; exit 1 }
  $errTask = $proc.StandardError.ReadToEndAsync()
  $proc.WaitForExit()
  $code = $proc.ExitCode
  $now = Get-Date
  $action = Get-CadRestart $code $crashes.ToArray() $now
  if ($action -eq 'stop') { exit 0 }
  $crashes.Add($now)
  $errText = ''
  if ($errTask.Wait(2000)) { $errText = ([string]$errTask.Result -replace '\s+', ' ').Trim() }
  if ($errText.Length -gt 1500) { $errText = $errText.Substring(0, 1500) }
  Write-Log ("TRỢ LÝ CHẾT BẤT THƯỜNG, mã thoát {0} (0x{0:X8}), lần {1}. {2}" -f $code, $crashes.Count, $errText)
  if ($action -eq 'giveup') {
    Write-Log 'Chết quá nhiều lần trong 10 phút, không tự mở lại nữa.'
    if (-not $Quiet) {
      try {
        Add-Type -AssemblyName System.Windows.Forms
        [void][Windows.Forms.MessageBox]::Show("Trợ lý dịch bị tắt nhiều lần liên tiếp nên đã ngừng tự mở lại.`nNhật ký: $LogPath", 'Trợ lý dịch phồn thể')
      } catch { }
    }
    exit 1
  }
  Start-Sleep -Milliseconds $DelayMs
  $recovered = $true
}
