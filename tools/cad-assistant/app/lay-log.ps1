# Gom nhật ký trợ lý và sự kiện Windows liên quan vào test-results\lay-log.txt. Chỉ đọc, không sửa gì, không đọc API key.
# Chạy bằng lay-log.bat. Lưu dạng UTF-8 có BOM.
. (Join-Path $PSScriptRoot 'core.ps1')
$Root = Split-Path -Parent $PSScriptRoot
$file = New-CadResultFile $Root 'lay-log.txt'
function Add-Part([string]$Title, [scriptblock]$Get) {
  Write-Host (ConvertTo-CadAscii "Dang lay: $Title")
  $text = try { (& $Get | Out-String -Width 400).Trim() } catch { "không lấy được: $($_.Exception.Message)" }
  [IO.File]::AppendAllText($file, "`r`n=== $Title ===`r`n$text`r`n", (New-Object Text.UTF8Encoding $false))
}
$since = (Get-Date).AddDays(-7)
Add-Part 'PowerShell' { "$($PSVersionTable.PSVersion) $($ExecutionContext.SessionState.LanguageMode)" }
Add-Part 'Các mục trong config.json (chỉ tên, không lấy giá trị)' { $c = Join-Path $Root 'config.json'; if (Test-Path -LiteralPath $c) { ([IO.File]::ReadAllText($c, [Text.Encoding]::UTF8).TrimStart([char]0xFEFF) | ConvertFrom-Json).PSObject.Properties.Name -join ', ' } else { 'không có file' } }
foreach ($n in 'cad-dich-app.log', 'cad-dich-app.log.old') {
  Add-Part "$n (200 dòng cuối)" { $l = Join-Path $env:TEMP $n; if (Test-Path -LiteralPath $l) { Get-Content -LiteralPath $l -Tail 200 -Encoding UTF8 } else { 'không có file' } }
}
Add-Part 'Application: lỗi của powershell' { Get-WinEvent -FilterHashtable @{ LogName = 'Application'; ProviderName = 'Application Error', '.NET Runtime', 'Windows Error Reporting'; StartTime = $since } -ErrorAction Stop | Where-Object { $_.Message -match 'powershell' } | Select-Object -First 8 TimeCreated, ProviderName, Message | Format-List }
Add-Part 'Windows Defender' { Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Windows Defender/Operational'; Id = 1116, 1117, 1121, 1122; StartTime = $since } -ErrorAction Stop | Select-Object -First 8 TimeCreated, Id, Message | Format-List }
Write-Host (ConvertTo-CadAscii "Xong. Ket qua: $file")
