# Kiểm khung thêm từ trên cửa sổ thật: chép trợ lý sang thư mục tạm, chạy bản chép với -SelfTest rồi đọc kết quả.
# Không đụng từ điển, thư viện hay trợ lý đang chạy. Không cần gõ gì. Chạy bằng test-them-tu.bat. Lưu dạng UTF-8 có BOM.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
$Root = Split-Path -Parent $PSScriptRoot
$ResultFile = New-CadResultFile $Root 'test-them-tu.txt'
function Out-Test([string]$Text, [string]$Color = 'Gray') { Write-CadResult $ResultFile $Text $Color }
$work = Join-Path $env:TEMP "cad-dich-ui-$PID"
$code = 1
try {
  $real = Get-CadConfig $Root
  foreach ($d in 'app', 'lib', 'data') { [void](New-Item -ItemType Directory -Path (Join-Path $work $d) -Force) }
  Copy-Item -Path (Join-Path $Root 'app\*') -Destination (Join-Path $work 'app')
  Copy-Item -Path (Join-Path $Root 'lib\*') -Destination (Join-Path $work 'lib')
  Copy-Item -Path (Join-Path $Root '*.mjs') -Destination $work
  foreach ($f in 'dict-tc-offline.json', 'cad-terms-tc.json') { Copy-Item -LiteralPath (Join-Path $Root "data\$f") -Destination (Join-Path $work 'data') }
  # Cấu hình riêng: không theo dõi Clipboard/chuột, không gọi AI ngoài, không đụng file của trợ lý thật
  $cfg = [ordered]@{
    InputPath = (Join-Path $work 'input.txt'); PidPath = (Join-Path $work 'app.pid'); ScanPath = (Join-Path $work 'scan.txt')
    WatchClipboard = $false; WatchSelection = $false; AutoAI = $false; AiProvider = 'ollama'; OllamaUrl = 'http://127.0.0.1:9'; NodePath = [string]$real.NodePath
  }
  Write-CadJson (Join-Path $work 'config.json') $cfg
  $out = Join-Path $work 'result.txt'
  Out-Test 'Cửa sổ dịch sẽ tự bật và tự thao tác khoảng 1 phút. Không bấm chuột, không gõ phím.'
  $psi = New-Object Diagnostics.ProcessStartInfo
  $psi.FileName = 'powershell.exe'
  $psi.Arguments = '-NoProfile -STA -ExecutionPolicy Bypass -File "{0}" -SelfTest "{1}"' -f (Join-Path $work 'app\cad-dich-app.ps1'), $out
  $psi.UseShellExecute = $false
  $psi.CreateNoWindow = $true
  $psi.RedirectStandardError = $true
  $proc = [Diagnostics.Process]::Start($psi)
  $errTask = $proc.StandardError.ReadToEndAsync()
  $done = $proc.WaitForExit(300000)
  if (-not $done) { try { $proc.Kill() } catch { } }
  $lines = if (Test-Path -LiteralPath $out) { @([IO.File]::ReadAllLines($out, [Text.Encoding]::UTF8)) } else { @() }
  foreach ($ln in $lines) { if ($ln -notlike 'HET*') { Out-Test $ln $(if ($ln -like 'TRƯỢT*') { 'Red' } else { 'Green' }) } }
  $end = @($lines | Where-Object { $_ -like 'HET*' })
  if ($done -and $proc.ExitCode -eq 0 -and $end.Count -eq 1 -and $end[0] -eq 'HET 0') { $code = 0; Out-Test 'Tất cả phép kiểm đạt.' 'Green' }
  elseif (-not $done) { Out-Test 'TRƯỢT: quá 5 phút, ứng dụng bị treo.' 'Red' }
  elseif (-not $end.Count) { Out-Test ('TRƯỢT: ứng dụng chết giữa chừng, mã thoát {0} (0x{0:X8}).' -f $proc.ExitCode) 'Red' }
  else { Out-Test 'Có phép kiểm TRƯỢT.' 'Red' }
  if ($code -and $errTask.Wait(2000)) { Out-Test "stderr: $(([string]$errTask.Result).Trim())" }
  if ($ResultFile -and (Test-Path -LiteralPath "$out.log")) { [IO.File]::AppendAllText($ResultFile, "`r`n--- nhật ký ---`r`n" + [IO.File]::ReadAllText("$out.log", [Text.Encoding]::UTF8)) }
} catch { Out-Test "LỖI: $($_.Exception.Message) | $($_.ScriptStackTrace)" 'Red' }
finally { if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue } }
Out-Test "Kết quả đầy đủ: $ResultFile"
exit $code
