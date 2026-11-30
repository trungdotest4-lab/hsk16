# Kiểm phần lõi trợ lý (core.ps1) trên Windows bằng bộ ca test-vectors.json (đáp án sinh từ lib/lookup.mjs,
# lib/scan.mjs và cad-dich.lsp trên máy dev), chạy add-terms.mjs thật trên bản sao tạm,
# rồi giả lập lệnh DC (ghi C:\Temp\cad_dich_input.txt) và lệnh DQ (ghi %TEMP%\cad_scan_new.txt) để popup bật lên.
# Chạy bằng test-gia-lap.bat (thêm -NoFlow để bỏ phần giả lập). Lưu file này dạng UTF-8 có BOM.
param([switch]$NoFlow)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
$Root = Split-Path -Parent $PSScriptRoot
$Cfg = Get-CadConfig $Root
$ResultFile = New-CadResultFile $Root 'test-gia-lap.txt'
function Out-Test([string]$Text, [string]$Color = 'Gray') { Write-CadResult $ResultFile $Text $Color }
trap { Out-Test "LỖI: $($_.Exception.Message) | $($_.ScriptStackTrace)" 'Red'; Out-Test "Kết quả đầy đủ: $ResultFile"; exit 1 }
$V = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'test-vectors.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json

$script:Fails = 0
function Check([bool]$Cond, [string]$Msg) {
  if ($Cond) { Out-Test "ĐẠT    $Msg" 'Green' } else { Out-Test "TRƯỢT  $Msg" 'Red'; $script:Fails++ }
}

# Từ điển thu nhỏ mang theo trong test-vectors.json: kết quả không đổi khi người dùng đã thêm từ vào từ điển thật
function New-MiniDict {
  $map = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
  foreach ($p in $V.miniDict.PSObject.Properties) { $map[$p.Name] = @($p.Value) }
  return [pscustomobject]@{ Map = $map; MaxLen = [int]$V.maxLen; Count = $map.Count }
}
function Format-Segs($Segs) { ($Segs | ForEach-Object { if ($_.Hits) { "$($_.Text)=$($_.Hits[0].vi)" } else { "[$($_.Text)]" } }) -join ' | ' }

# 1. Nạp từ điển thật
$sw = [Diagnostics.Stopwatch]::StartNew()
$Dict = Import-CadDict $Cfg.DictPath $Cfg.QueuePath
$sw.Stop()
Check ($Dict.Count -ge $V.dictCount) "nạp từ điển thật: $($Dict.Count) mục (bản gốc $($V.dictCount), nhiều hơn là do đã thêm từ) trong $($sw.ElapsedMilliseconds) ms"
Check ([bool]$Dict.Map.ContainsKey($V.hitWord)) "từ điển thật có $($V.hitWord)"
$Mini = New-MiniDict

# 2. Giải mã chuỗi từ AutoCAD
foreach ($c in $V.decode) {
  $got = ConvertFrom-CadEscapes $c.input
  Check ($got -ceq $c.expect) "giải mã $($c.label): '$got'"
}

# 3. Tách cụm từ: phải giống hệt bản JavaScript đã kiểm (lib/lookup.mjs)
foreach ($c in $V.segment) {
  $got = Format-Segs (Split-CadText $Mini $c.input)
  Check ($got -ceq $c.expect) "tách '$($c.input)'"
  if ($got -cne $c.expect) { Out-Test "       được: $got`n       cần:  $($c.expect)" }
}

# Ca đối chứng: kỳ vọng sai phải trượt, từ điển thiếu 1 từ phải tra ra khác
$c0 = $V.segment[0]
Check ((Format-Segs (Split-CadText $Mini $c0.input)) -cne ($c0.expect + 'x')) 'đối chứng: kỳ vọng sai phải bị phát hiện'
$small = New-MiniDict
[void]$small.Map.Remove($V.hitWord)
Check ((Format-Segs (Split-CadText $small $c0.input)) -cne $c0.expect) "đối chứng: bỏ $($V.hitWord) khỏi từ điển thì kết quả phải khác"

# 4. Tốc độ tra (yêu cầu dưới 100 ms mỗi ghi chú), đo trên từ điển thật
$long = ($V.segment | ForEach-Object { $_.input }) -join '，'
$sw = [Diagnostics.Stopwatch]::StartNew()
for ($k = 0; $k -lt 20; $k++) { [void](Split-CadText $Dict $long) }
$sw.Stop()
$ms = $sw.Elapsed.TotalMilliseconds / 20
Check ($ms -lt 100) ("tra 1 ghi chú {0} ký tự: {1:N1} ms" -f $long.Length, $ms)

# 5. Lưu để ôn tập: không lưu trùng
$tmp = Join-Path $env:TEMP "cad-dich-test-$PID.json"
if (Test-Path $tmp) { Remove-Item $tmp }
$all = Split-CadText $Mini $c0.input   # trả nguyên mảng, phải gán trước rồi mới lọc
$segs = @($all | Where-Object { $_.Hits })
$r1 = Save-CadWords $tmp @($segs[0], $segs[1]) $c0.input
$r2 = Save-CadWords $tmp @($segs[1], $segs[2]) $c0.input
$saved = [IO.File]::ReadAllText($tmp, [Text.Encoding]::UTF8) | ConvertFrom-Json
Check ($r1.Added -eq 2 -and $r2.Added -eq 1 -and $r2.Skipped -eq 1 -and @($saved.words).Count -eq 3) "lưu 2 từ rồi lưu thêm 1 từ trùng + 1 từ mới: sổ có $(@($saved.words).Count) từ"
Check ($saved.format -eq 'hsk16-cad-words' -and $saved.words[0].tc -eq $segs[0].Text -and $saved.words[0].zhuyin -eq $segs[0].Hits[0].z) 'file lưu có đủ chữ, zhuyin, đúng định dạng'
Remove-Item $tmp

# 6. Quét từ mới (lệnh DQ): đọc file quét, lọc số đo, gom cụm chưa có nghĩa, xếp theo số lần
$scan = ConvertFrom-CadScan $V.scan.content
$gotLines = @($scan.Lines | ForEach-Object { '{0}|{1}' -f $_.Times, $_.Text }) -join ' / '
Check ($scan.Drawing -ceq $V.scan.drawing -and $gotLines -ceq (@($V.scan.lines) -join ' / ')) "đọc file quét: bản vẽ '$($scan.Drawing)', $(@($scan.Lines).Count) chuỗi (giải cả mã Big5 \M+)"
$ignore = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
foreach ($w in $V.scan.ignore) { [void]$ignore.Add($w) }
$cands = Get-CadScanCandidates $Mini $scan.Lines $ignore
$gotC = @($cands | ForEach-Object { '{0}|{1}|{2}' -f $_.Text, $_.Times, $_.Context }) -join ' / '
$wantC = @($V.scan.expect) -join ' / '
$shortC = @($cands | ForEach-Object { '{0}×{1}' -f $_.Text, $_.Times }) -join ', '
Check ($gotC -ceq $wantC) "cụm chưa có nghĩa, xếp theo số lần: $shortC"
if ($gotC -cne $wantC) { Out-Test "       được: $gotC`n       cần:  $wantC" }
$noIgnore = Get-CadScanCandidates $Mini $scan.Lines $null
Check ($noIgnore.Count -eq $cands.Count + 1) 'đối chứng: bỏ danh sách Bỏ qua thì hiện thêm đúng 1 cụm'

# 7. Thêm từ mới vào bộ nhớ (tra được ngay, chưa cần Node.js)
$ov = $V.overlay
$d2 = New-MiniDict
Check ((Format-Segs (Split-CadText $d2 $ov.note)) -ceq $ov.before -and ((Get-CadScanRuns $d2 $ov.note) -join ' | ') -ceq $ov.runsBefore) "trước khi thêm: $($ov.before)"
$n = Add-CadOverlay $d2 @($ov.item)
Check ($n -eq 1 -and (Format-Segs (Split-CadText $d2 $ov.note)) -ceq $ov.after) "thêm $($ov.item.tc) vào bộ nhớ: $(Format-Segs (Split-CadText $d2 $ov.note))"
Check (((Get-CadScanRuns $d2 $ov.note) -join ' | ') -ceq $ov.runsAfter) "cụm còn thiếu nghĩa sau khi thêm: $((Get-CadScanRuns $d2 $ov.note) -join ' | ')"
$n2 = Add-CadOverlay $d2 @([pscustomobject]@{ tc = $V.hitWord; vi = 'x'; pinyin = ''; zhuyin = ''; category = 'ghi chú' })
Check ($n2 -eq 0 -and $d2.Map[$V.hitWord][0].vi -ne 'x') "không ghi đè thuật ngữ chuẩn $($V.hitWord)"

# 7b. DeepSeek: dựng yêu cầu, đọc trả lời, phân loại lỗi (không gọi mạng)
$dsCfg = [pscustomobject]@{ AiProvider = ' DeepSeek '; DeepSeekModel = 'deepseek-flash'; DeepSeekApiKey = '' }
Check ((Test-CadCloudAi $dsCfg) -and -not (Test-CadCloudAi ([pscustomobject]@{ AiProvider = 'ollama' }))) 'AiProvider "deepseek" bật DeepSeek, "ollama" thì không'
Check ((Select-CadAiKey @('', '  ', ' sk-b ', 'sk-c')) -ceq 'sk-b' -and (Select-CadAiKey @('', $null)) -ceq '') 'chọn API key: lấy khóa đầu tiên không trống, không có thì rỗng'
$prompt = Get-CadPrompt $V.overlay.note @()
$bodyJson = New-CadDeepSeekBody $dsCfg $prompt
$body = $bodyJson | ConvertFrom-Json
Check ($bodyJson.Contains('"messages":[{') -and $body.messages[0].role -eq 'user' -and $body.messages[0].content -ceq $prompt) "yêu cầu DeepSeek: messages là mảng, giữ nguyên chữ phồn thể ($($V.overlay.note))"
Check ($body.model -eq 'deepseek-flash' -and $body.thinking.type -eq 'disabled' -and $body.stream -eq $false) 'yêu cầu DeepSeek: đúng model, tắt chế độ suy nghĩ, không stream'
$reply = ConvertFrom-CadDeepSeekReply '{"model":"deepseek-flash","choices":[{"index":0,"message":{"role":"assistant","content":"  Cao độ đáy tường +536.5 \n"}}],"usage":{"total_tokens":57}}'
Check ($reply.Text -ceq 'Cao độ đáy tường +536.5' -and $reply.Tokens -eq 57) "đọc trả lời DeepSeek: '$($reply.Text)', $($reply.Tokens) token"
$emptyFails = $false
try { [void](ConvertFrom-CadDeepSeekReply '{"choices":[{"message":{"content":""}}]}') } catch { $emptyFails = $true }
Check $emptyFails 'đối chứng: trả lời rỗng bị coi là lỗi, không hiện ô trống'
$kinds = (@(0, 401, 402, 429, 503, 500) | ForEach-Object { Get-CadAiErrorKind $_ }) -join ','
Check ($kinds -eq 'offline,badkey,nobalance,busy,busy,error') "phân loại lỗi HTTP: $kinds"

# 7b2. Trông chừng: khi nào mở lại
$n0 = [datetime]'2026-01-01T10:00:00'
$r3 = @($n0.AddMinutes(-1), $n0.AddMinutes(-2), $n0.AddMinutes(-3))
$old3 = @($n0.AddMinutes(-11), $n0.AddMinutes(-12), $n0.AddMinutes(-13))
$dec = @((Get-CadRestart 0 @() $n0), (Get-CadRestart 2 @() $n0), (Get-CadRestart 1073807364 @() $n0), (Get-CadRestart (-1073741819) @() $n0), (Get-CadRestart 1 $r3 $n0), (Get-CadRestart 1 $old3 $n0)) -join ','
Check ($dec -eq 'stop,stop,stop,restart,giveup,restart') "trông chừng: thoát menu/lỗi từ điển/tắt máy thì thôi, sập thì mở lại, 3 lần trong 10 phút thì dừng ($dec)"

# 7c. Thư viện bản dịch (ghi vào thư mục tạm, không đụng thư viện thật)
$tmPath = Join-Path $env:TEMP "cad-dich-tm-$PID\translation-memory.json"
$tm = Import-CadTm $tmPath
Check ($tm.Count -eq 0) 'thư viện chưa có file: bắt đầu trống'
$src = $V.segment[0].input   # 鋁板厚度3mm，氟碳烤漆
[void](Set-CadTm $tm $src 'Tấm nhôm dày 3mm, sơn fluorocarbon (ca kiểm thử)' 'deepseek-flash' $false)
Save-CadTm $tmPath $tm
$tm2 = Import-CadTm $tmPath
$hit = Find-CadTm $tm2 "  $src`r`n"
Check ($hit -and $hit.vi -ceq 'Tấm nhôm dày 3mm, sơn fluorocarbon (ca kiểm thử)' -and $hit.model -eq 'deepseek-flash') 'lưu rồi nạp lại: tìm được câu (bỏ khoảng trắng, xuống dòng ở đầu cuối)'
Check ([bool](Find-CadTm $tm2 $V.segment[1].input)) "chữ/số toàn khổ ($($V.segment[1].input)) khớp cùng câu"
Check (-not (Find-CadTm $tm2 $V.segment[2].input)) 'đối chứng: câu khác không lấy nhầm bản dịch'
[void](Set-CadTm $tm2 $src 'Bản sửa tay (ca kiểm thử)' 'sửa tay' $true)
Save-CadTm $tmPath $tm2
$tm3 = Import-CadTm $tmPath
Check ($tm3.Count -eq 1 -and (Find-CadTm $tm3 $src).edited -and (Find-CadTm $tm3 $src).vi -ceq 'Bản sửa tay (ca kiểm thử)') 'sửa bản dịch: thay tại chỗ, không thêm dòng trùng, đánh dấu sửa tay'
Check (-not (Set-CadTm $tm3 $src '   ' 'x' $false) -and (Find-CadTm $tm3 $src).vi -ceq 'Bản sửa tay (ca kiểm thử)') 'đối chứng: bản dịch rỗng không ghi đè'
Remove-Item -LiteralPath (Split-Path -Parent $tmPath) -Recurse -Force

# 7d. Đồng bộ thư viện giữa các máy qua thư mục chung (Google Drive): mỗi máy 1 file, đọc gộp
$sync = Join-Path $env:TEMP "cad-dich-sync-$PID"
$localTm = Join-Path $env:TEMP "cad-dich-sync-local-$PID.json"
[void](New-Item -ItemType Directory -Path $sync -Force)
function New-TmItem($Src, $Vi, $At, [bool]$Edited) { [pscustomobject]@{ src = $Src; vi = $Vi; model = 'deepseek-flash'; edited = $Edited; at = $At } }
function Write-TmFile($Path, $Items) { Write-CadJson $Path ([ordered]@{ format = 'hsk16-translation-memory'; version = 1; items = @($Items) }) }
$sX = $V.segment[0].input; $sY = $V.segment[2].input; $sZ = $V.segment[3].input; $sW = $V.segment[4].input
Write-TmFile (Join-Path $sync 'translation-memory-PCA.json') @(
  (New-TmItem $sX 'X bản AI, lưu sau' '2026-01-02T08:00:00' $false),
  (New-TmItem $sY 'Y bản cũ' '2026-01-01T08:00:00' $false),
  (New-TmItem $sZ 'Z chỉ có ở máy A' '2026-01-01T09:00:00' $false))
Write-TmFile (Join-Path $sync 'translation-memory-MACB.json') @(
  (New-TmItem $sX 'X bản sửa tay, lưu trước' '2026-01-01T07:00:00' $true),
  (New-TmItem $sY 'Y bản mới' '2026-01-03T08:00:00' $false))
[IO.File]::WriteAllText((Join-Path $sync 'translation-memory-HONG.json'), '{ "items": [ hỏng')
Write-TmFile $localTm @((New-TmItem $sW 'W lưu trên máy trước khi bật đồng bộ' '2025-12-31T08:00:00' $false))
$scfg = [pscustomobject]@{ TmPath = $localTm; TmSyncDir = $sync }
$files = Get-CadTmFiles $scfg
$me = Get-CadMachineName
Check ($files.Own -eq (Join-Path $sync "translation-memory-$me.json") -and @($files.Read).Count -eq 5) "đồng bộ: máy này ghi translation-memory-$me.json, đọc $(@($files.Read).Count) file (3 file trong thư mục + thư viện cũ + file của máy này)"
$r = Import-CadTmFiles $files.Read
$m = $r.Map
Check ((Find-CadTm $m $sX).vi -ceq 'X bản sửa tay, lưu trước') 'cùng câu: bản sửa tay thắng bản AI dù lưu trước'
Check ((Find-CadTm $m $sY).vi -ceq 'Y bản mới') 'cùng câu, cùng loại: bản lưu sau thắng'
Check ((Find-CadTm $m $sZ) -and (Find-CadTm $m $sW) -and $m.Count -eq 4) "gộp đủ câu của mọi máy và thư viện cũ: $($m.Count) câu"
Check (@($r.Errors).Count -eq 1 -and $r.Errors[0].Path -like '*HONG.json') 'đối chứng: file hỏng bị bỏ qua và báo lỗi, các file khác vẫn đọc được'
$rev = Import-CadTmFiles @($files.Read | Sort-Object -Descending)
Check (((@($rev.Map.Values) | ForEach-Object { $_.vi } | Sort-Object) -join '|') -ceq ((@($m.Values) | ForEach-Object { $_.vi } | Sort-Object) -join '|')) 'đối chứng: đọc theo thứ tự ngược cho cùng kết quả'
$stamp1 = Get-CadTmStamp $files.Read
Save-CadTm $files.Own $m
$files2 = Get-CadTmFiles $scfg
Check ((Get-CadTmStamp $files2.Read) -ne $stamp1 -and (Import-CadTm $files.Own).Count -eq 4) 'lưu: file của máy này có đủ 4 câu, dấu thay đổi đổi theo'
Check (-not (Merge-CadTmItem $m (New-TmItem $sX 'X bản AI mới hơn' '2026-02-01T08:00:00' $false)) -and (Find-CadTm $m $sX).edited) 'bản AI mới hơn không đè bản sửa tay'
Check ((Get-CadTmTime ([pscustomobject]@{ at = [datetime]'2026-01-02T08:00:00' })) -eq '2026-01-02T08:00:00') 'giờ lưu đọc đúng cả khi JSON trả về kiểu DateTime'
Remove-Item -LiteralPath $sync -Recurse -Force
Remove-Item -LiteralPath $localTm -Force

# 7e. Chữ in ra màn hình, và logic khung thêm từ (lấy đúng hàm của cad-dich-app.ps1, thay ô nhập bằng ô giả)
Check ((ConvertTo-CadAscii 'ĐẠT → Đã thêm nghĩa đúng 高程') -ceq 'DAT -> Da them nghia dung ??') 'màn hình: bỏ dấu tiếng Việt, chữ Hán thành dấu hỏi'
& {
  $ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 'cad-dich-app.ps1'), [ref]$null, [ref]$null)
  foreach ($n in 'Request-AddTerm', 'Get-AddDraft', 'Test-AddDirty', 'Open-AddPanel', 'Close-AddPanel', 'Save-AddPanel', 'Invoke-AddActions') {
    $fn = $ast.Find({ param($x) $x -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $x.Name -eq $n }, $true)
    . ([scriptblock]::Create($fn.Extent.Text.Replace('[Windows.Forms.SystemInformation]::DoubleClickTime', '150')))
  }
  $st = @{ Saved = @(); Fail = $false }
  function Write-Log { }
  function Save-UserTerms($Items) { if ($st.Fail) { throw 'lỗi giả lập' }; $st.Saved += @($Items) }
  function New-Box { $b = [pscustomobject]@{ Text = ''; Visible = $false; SelectedItem = '' }; $b | Add-Member ScriptMethod Focus { $true }; $b }
  $AddUi = @{ Open = $false; Start = ''; Context = '' }
  foreach ($k in 'Panel', 'Tc', 'Py', 'Zy', 'Vi', 'Cat', 'Err') { $AddUi[$k] = New-Box }
  $App = @{ AddReq = $null; AddAt = $null; AddAct = ''; LastText = '牆底部高程+536.5' }
  $form = @{ Visible = $true }
  $Categories = @('vật liệu', 'gia công', 'lắp đặt', 'ghi chú')
  $Dict = New-MiniDict
  function Step([string]$Act) { $App.AddAct = $Act; Invoke-AddActions }
  function Click([string]$T) { Request-AddTerm $T; Start-Sleep -Milliseconds 200; Invoke-AddActions }
  Invoke-AddActions
  Check (-not $AddUi.Open) 'khung thêm từ, đối chứng: không bấm thì không mở'
  Request-AddTerm '牆底部'; Invoke-AddActions
  Check (-not $AddUi.Open) 'vừa bấm: chưa mở trong thời gian bấm đúp'
  Start-Sleep -Milliseconds 200; Invoke-AddActions
  Check ($AddUi.Open -and $AddUi.Panel.Visible -and $AddUi.Tc.Text -ceq '牆底部' -and -not (Test-AddDirty)) 'hết thời gian bấm đúp: mở khung, điền sẵn chữ, chưa tính là gõ dở'
  Step 'save'
  Check ($AddUi.Open -and $st.Saved.Count -eq 0 -and $AddUi.Err.Text) 'đối chứng: chưa gõ nghĩa thì không lưu, khung vẫn mở'
  $AddUi.Vi.Text = 'ca kiểm thử'
  Click '程'
  Check ((Test-AddDirty) -and $AddUi.Tc.Text -ceq '牆底部' -and $AddUi.Vi.Text -ceq 'ca kiểm thử') 'đang gõ dở mà bấm từ khác: giữ nguyên chữ đã gõ'
  $st.Fail = $true
  $threw = $false; try { Step 'save' } catch { $threw = $true }
  Check ($threw -and $AddUi.Open -and $AddUi.Vi.Text -ceq 'ca kiểm thử') 'lưu bị lỗi: khung vẫn mở, chữ đã gõ còn nguyên'
  $st.Fail = $false
  Step 'save'
  Check (-not $AddUi.Open -and $st.Saved.Count -eq 1 -and $st.Saved[0].tc -ceq '牆底部' -and $st.Saved[0].context -ceq $App.LastText) 'lưu được: đóng khung, gửi đúng 1 từ kèm ngữ cảnh'
  Click '程'; $AddUi.Vi.Text = 'ca kiểm thử'; Step 'cancel'
  Check (-not $AddUi.Open -and $st.Saved.Count -eq 1) 'hủy: đóng khung, không lưu'
  Step 'save'
  Check ($st.Saved.Count -eq 1) 'đối chứng: khung đã đóng thì lệnh lưu không có tác dụng'
  $form.Visible = $false; Click '程'
  Check (-not $AddUi.Open -and $null -eq $App.AddReq) 'popup đã ẩn: không mở khung'
}

# 8. Hàng chờ + add-terms.mjs chạy thật (trên bản sao tạm của file dữ liệu)
$node = Find-CadNode $Cfg
if (-not $node) {
  Out-Test 'BỎ QUA  add-terms.mjs: máy chưa có Node.js (từ mới vẫn dùng được trong bộ nhớ và hàng chờ, nhưng không ghi được vào cad-terms-tc.json)' 'Yellow'
} else {
  Out-Test "Node.js: $node ($(& $node --version))"
  $dir = Join-Path $env:TEMP "cad-dich-flow-$PID"
  [void](New-Item -ItemType Directory -Path $dir -Force)
  $tcfg = [pscustomobject]@{
    QueuePath = Join-Path $dir 'cad-terms-queue.json'
    TermsPath = Join-Path $dir 'cad-terms-tc.json'
    DictPath  = Join-Path $dir 'dict-tc-offline.json'
  }
  Copy-Item -LiteralPath $Cfg.TermsPath -Destination $tcfg.TermsPath
  Copy-Item -LiteralPath $Cfg.DictPath -Destination $tcfg.DictPath
  $at = $V.addTerms
  $q = Add-CadQueue $tcfg.QueuePath @($at.queue)
  Check ($q -eq @($at.queue).Count) "ghi hàng chờ $q từ"
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $res = Invoke-CadAddTerms $tcfg $Root $node
  $sw.Stop()
  Check ([bool]$res.ok) "add-terms.mjs chạy xong trong $($sw.ElapsedMilliseconds) ms: $(Format-CadNodeResult $res)"
  if ($res.ok) {
    Check (@($res.added) -contains $at.expectAdded -and @($res.rejected | ForEach-Object { $_.tc }) -contains $at.expectRejected -and @($res.skipped | ForEach-Object { $_.tc }) -contains $at.expectSkipped) "thêm $($at.expectAdded), giữ lại từ lỗi $($at.expectRejected), bỏ qua từ trùng $($at.expectSkipped)"
    $fresh = Import-CadDict $tcfg.DictPath
    $h = $fresh.Map[$at.expectAdded][0]
    Check ($h.p -ceq $at.expectPinyin -and $h.z -ceq $at.expectZhuyin -and $h.user) "nạp lại từ điển: $($at.expectAdded) = $($h.p) / $($h.z) / $($h.vi)"
    $left = Read-CadQueue $tcfg.QueuePath
    Check ($left.Count -eq 1 -and $left[0].tc -eq $at.expectRejected -and $left[0].error) "hàng chờ còn từ lỗi kèm lý do: $($left[0].error)"
    $termsText = [IO.File]::ReadAllText($tcfg.TermsPath, [Text.Encoding]::UTF8)
    Check ($termsText.Contains("{ `"tc`": `"$($at.expectAdded)`"")) 'cad-terms-tc.json (bản sao) có dòng từ mới đúng định dạng'
  }
  Remove-Item -LiteralPath $dir -Recurse -Force
}

Out-Test ''
if ($script:Fails) { Out-Test "$script:Fails phép kiểm TRƯỢT" 'Red' } else { Out-Test 'Tất cả phép kiểm đạt.' 'Green' }
Out-Test "Kết quả đầy đủ: $ResultFile"
if ($NoFlow) { exit $script:Fails }

# 9. Giả lập lệnh DC và DQ trên ứng dụng thật
function Test-AppRunning {
  if (-not (Test-Path -LiteralPath $Cfg.PidPath)) { return $false }
  $p = (Get-Content -LiteralPath $Cfg.PidPath -Raw).Trim()
  return [bool](Get-Process -Id $p -ErrorAction SilentlyContinue)
}
Out-Test "`nGiả lập lệnh DC (ghi vào $($Cfg.InputPath)):"
if (-not (Test-AppRunning)) {
  Out-Test 'Trợ lý chưa chạy, đang mở start-assistant.bat...'
  Start-Process -FilePath (Join-Path $Root 'start-assistant.bat') -WindowStyle Hidden
  Start-Sleep -Seconds 5
}
Check (Test-AppRunning) "trợ lý đang chạy (file PID $($Cfg.PidPath))"
$dir = Split-Path -Parent $Cfg.InputPath
if (-not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Path $dir) }
foreach ($note in $V.samples) {
  # Ghi giống cad-dich.lsp: UTF-8 có BOM, xuống dòng CRLF
  [IO.File]::WriteAllText($Cfg.InputPath, ($note.text -replace "`r?`n", "`r`n"), (New-Object Text.UTF8Encoding $true))
  Out-Test "`n-> Đã ghi: $($note.label)"
  Out-Test "   Popup ở góc phải dưới phải hiện: $($note.expect)"
  Start-Sleep -Seconds 6
}

Out-Test "`nGiả lập lệnh DQ (ghi vào $($Cfg.ScanPath)):"
[IO.File]::WriteAllText($Cfg.ScanPath, $V.scan.content.TrimStart([char]0xFEFF), (New-Object Text.UTF8Encoding $true))
$liveScan = ConvertFrom-CadScan $V.scan.content
$liveIgnore = Read-CadIgnore $Cfg.IgnorePath
$liveCands = Get-CadScanCandidates $Dict $liveScan.Lines $liveIgnore
$liveText = @($liveCands | ForEach-Object { '{0} ({1} lần)' -f $_.Text, $_.Times }) -join ', '
Out-Test "   Cửa sổ phải chuyển sang tab 'Từ mới từ bản vẽ', bảng có: $liveText"
Out-Test "`nXong. Kiểm thêm bằng tay (xem HANDOVER-WINDOWS.md, mục 4):"
Out-Test "  - Tab Dịch ghi chú: bấm 'Copy bản dịch' rồi Ctrl+V vào Notepad; chọn 1 dòng rồi bấm 'Lưu để ôn tập'."
Out-Test "  - Tab Từ mới: KHÔNG gõ nghĩa thật cho từ thử ở đây nếu chưa chắc nghĩa; muốn thử nút Cập nhật hệ thống thì làm theo HANDOVER-WINDOWS.md."
