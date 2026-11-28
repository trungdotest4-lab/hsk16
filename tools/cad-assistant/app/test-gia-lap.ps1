# Kiểm phần lõi trợ lý (core.ps1) trên Windows bằng bộ ca test-vectors.json (đáp án sinh từ lib/lookup.mjs),
# rồi giả lập lệnh DC: ghi ghi chú phồn thể vào C:\Temp\cad_dich_input.txt để popup bật lên.
# Chạy bằng test-gia-lap.bat (thêm -NoFlow để bỏ phần giả lập). Lưu file này dạng UTF-8 có BOM.
param([switch]$NoFlow)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
$Root = Split-Path -Parent $PSScriptRoot
$Cfg = Get-CadConfig $Root
$V = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'test-vectors.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json

$script:Fails = 0
function Check([bool]$Cond, [string]$Msg) {
  if ($Cond) { Write-Host "ĐẠT    $Msg" -ForegroundColor Green } else { Write-Host "TRƯỢT  $Msg" -ForegroundColor Red; $script:Fails++ }
}

# 1. Nạp từ điển
$sw = [Diagnostics.Stopwatch]::StartNew()
$Dict = Import-CadDict $Cfg.DictPath
$sw.Stop()
Check ($Dict.Count -eq $V.dictCount) "nạp $($Dict.Count) mục (cần $($V.dictCount)) trong $($sw.ElapsedMilliseconds) ms"

# 2. Giải mã chuỗi từ AutoCAD
foreach ($c in $V.decode) {
  $got = ConvertFrom-CadEscapes $c.input
  Check ($got -ceq $c.expect) "giải mã $($c.label): '$got'"
}

# 3. Tách cụm từ: phải giống hệt bản JavaScript đã kiểm (lib/lookup.mjs)
function Format-Segs($Segs) { ($Segs | ForEach-Object { if ($_.Hits) { "$($_.Text)=$($_.Hits[0].vi)" } else { "[$($_.Text)]" } }) -join ' | ' }
foreach ($c in $V.segment) {
  $got = Format-Segs (Split-CadText $Dict $c.input)
  Check ($got -ceq $c.expect) "tách '$($c.input)'"
  if ($got -cne $c.expect) { Write-Host "       được: $got`n       cần:  $($c.expect)" }
}

# Ca đối chứng: kỳ vọng sai phải trượt, từ điển thiếu 1 từ phải tra ra khác
$c0 = $V.segment[0]
Check ((Format-Segs (Split-CadText $Dict $c0.input)) -cne ($c0.expect + 'x')) 'đối chứng: kỳ vọng sai phải bị phát hiện'
$small = [pscustomobject]@{ Map = New-Object 'System.Collections.Generic.Dictionary[string,object]'; MaxLen = $Dict.MaxLen }
foreach ($k in $Dict.Map.Keys) { if ($k -ne $V.hitWord) { $small.Map[$k] = $Dict.Map[$k] } }
Check ((Format-Segs (Split-CadText $small $c0.input)) -cne $c0.expect) "đối chứng: bỏ $($V.hitWord) khỏi từ điển thì kết quả phải khác"

# 4. Tốc độ tra (yêu cầu dưới 100 ms mỗi ghi chú)
$long = ($V.segment | ForEach-Object { $_.input }) -join '，'
$sw = [Diagnostics.Stopwatch]::StartNew()
for ($k = 0; $k -lt 20; $k++) { [void](Split-CadText $Dict $long) }
$sw.Stop()
$ms = $sw.Elapsed.TotalMilliseconds / 20
Check ($ms -lt 100) ("tra 1 ghi chú {0} ký tự: {1:N1} ms" -f $long.Length, $ms)

# 5. Lưu để ôn tập: không lưu trùng
$tmp = Join-Path $env:TEMP "cad-dich-test-$PID.json"
if (Test-Path $tmp) { Remove-Item $tmp }
$all = Split-CadText $Dict $c0.input   # trả nguyên mảng, phải gán trước rồi mới lọc
$segs = @($all | Where-Object { $_.Hits })
$r1 = Save-CadWords $tmp @($segs[0], $segs[1]) $c0.input
$r2 = Save-CadWords $tmp @($segs[1], $segs[2]) $c0.input
$saved = [IO.File]::ReadAllText($tmp, [Text.Encoding]::UTF8) | ConvertFrom-Json
Check ($r1.Added -eq 2 -and $r2.Added -eq 1 -and $r2.Skipped -eq 1 -and @($saved.words).Count -eq 3) "lưu 2 từ rồi lưu thêm 1 từ trùng + 1 từ mới: sổ có $(@($saved.words).Count) từ"
Check ($saved.format -eq 'hsk16-cad-words' -and $saved.words[0].tc -eq $segs[0].Text -and $saved.words[0].zhuyin -eq $segs[0].Hits[0].z) 'file lưu có đủ chữ, zhuyin, đúng định dạng'
Remove-Item $tmp

Write-Host ''
if ($script:Fails) { Write-Host "$script:Fails phép kiểm TRƯỢT" -ForegroundColor Red } else { Write-Host 'Tất cả phép kiểm đạt.' -ForegroundColor Green }
if ($NoFlow) { exit $script:Fails }

# 6. Giả lập lệnh DC
function Test-AppRunning {
  if (-not (Test-Path -LiteralPath $Cfg.PidPath)) { return $false }
  $p = (Get-Content -LiteralPath $Cfg.PidPath -Raw).Trim()
  return [bool](Get-Process -Id $p -ErrorAction SilentlyContinue)
}
Write-Host "`nGiả lập lệnh DC (ghi vào $($Cfg.InputPath)):"
if (-not (Test-AppRunning)) {
  Write-Host 'Trợ lý chưa chạy, đang mở start-assistant.bat...'
  Start-Process -FilePath (Join-Path $Root 'start-assistant.bat') -WindowStyle Hidden
  Start-Sleep -Seconds 5
}
Check (Test-AppRunning) "trợ lý đang chạy (file PID $($Cfg.PidPath))"
$dir = Split-Path -Parent $Cfg.InputPath
if (-not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Path $dir) }
foreach ($note in $V.samples) {
  # Ghi giống cad-dich.lsp: UTF-8 có BOM, xuống dòng CRLF
  [IO.File]::WriteAllText($Cfg.InputPath, ($note.text -replace "`r?`n", "`r`n"), (New-Object Text.UTF8Encoding $true))
  Write-Host "`n-> Đã ghi: $($note.label)"
  Write-Host "   Popup ở góc phải dưới phải hiện: $($note.expect)"
  Start-Sleep -Seconds 6
}
Write-Host "`nXong. Kiểm thêm bằng tay: bấm 'Copy bản dịch' rồi Ctrl+V vào Notepad; chọn 1 dòng rồi bấm 'Lưu để ôn tập'."
