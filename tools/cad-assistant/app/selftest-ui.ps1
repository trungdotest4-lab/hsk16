# Tự thao tác khung thêm từ trên cửa sổ thật. cad-dich-app.ps1 nạp file này khi có -SelfTest (bản chép tạm do test-them-tu.ps1 tạo).
# Nghĩa "ca kiểm thử" chỉ nằm trong bản chép tạm, bị xóa sau khi kiểm. Lưu dạng UTF-8 có BOM.
$ST = @{ Steps = (New-Object System.Collections.Generic.List[object]); I = 0; Phase = 'do'; Since = (Get-Date); Fails = 0; Hold = $null }
function Add-StResult([bool]$Ok, [string]$Msg) {
  if (-not $Ok) { $ST.Fails++ }
  [IO.File]::AppendAllText($SelfTest, "$(if ($Ok) { 'ĐẠT   ' } else { 'TRƯỢT ' }) $Msg`r`n", (New-Object Text.UTF8Encoding $false))
}
function Add-StStep([string]$Name, [scriptblock]$Do, [scriptblock]$Until, [int]$Sec = 8) { $ST.Steps.Add(@{ Name = $Name; Do = $Do; Until = $Until; Sec = $Sec }) }
function Send-StNote([string]$Text) { [IO.File]::WriteAllText($Cfg.InputPath, $Text, (New-Object Text.UTF8Encoding $true)) }
function Get-StNewItem([int]$N) { return @($list.Items | Where-Object { $_.Name -eq 'new' })[$N] }
# Gọi đúng đường OnMouseClick của bảng, như khi bấm chuột trái vào dòng
function Invoke-StClick($Item) {
  $Item.EnsureVisible()
  $r = $Item.Bounds
  $ev = New-Object Windows.Forms.MouseEventArgs([Windows.Forms.MouseButtons]::Left, 1, ($r.X + 8), ($r.Y + [int]($r.Height / 2)), 0)
  $m = [Windows.Forms.Control].GetMethod('OnMouseClick', [Reflection.BindingFlags]'Instance, NonPublic')
  [void]$m.Invoke($list, [object[]]@($ev))
}
$stA = -join [char[]]@(0x9F98, 0x0041, 0x9750, 0x0042, 0x9F49)   # 3 chữ Hán hiếm, chắc chắn chưa có trong từ điển
$stB = $stA + 'C2'

Add-StStep 'ghi chú DC: popup hiện, có 3 dòng chưa có nghĩa' { Send-StNote $stA } { $form.Visible -and @($list.Items | Where-Object { $_.Name -eq 'new' }).Count -eq 3 }
Add-StStep 'bấm dòng 1: khung mở ngay trong popup' { $ST.Hold = (Get-StNewItem 0).Text; Invoke-StClick (Get-StNewItem 0) } { $AddUi.Open -and $AddUi.Panel.Visible -and $AddUi.Tc.Text -ceq $ST.Hold }
Add-StStep 'không có cửa sổ thứ hai nào được mở' { } { [Windows.Forms.Application]::OpenForms.Count -eq 1 }
Add-StStep 'đối chứng: lưu khi chưa có nghĩa thì báo lỗi, khung vẫn mở' { $AddUi.Ok.PerformClick() } { $AddUi.Open -and $AddUi.Err.Text }
Add-StStep 'gõ nghĩa rồi lưu: khung đóng, từ tra được, dòng không còn xám' { $AddUi.Vi.Text = 'ca kiểm thử'; $AddUi.Ok.PerformClick() } { -not $AddUi.Open -and $Dict.Map.ContainsKey($ST.Hold) -and @($list.Items | Where-Object { $_.Name -eq 'new' }).Count -eq 2 }
Add-StStep 'bấm đúp dòng 2: khung mở đúng 1 lần' { $it = Get-StNewItem 0; $ST.Hold = $it.Text; Invoke-StClick $it; Invoke-StClick $it } { $AddUi.Open -and $AddUi.Tc.Text -ceq $ST.Hold }
Add-StStep 'đang gõ dở mà Node.js và AI xong việc: chữ đã gõ còn nguyên' { $AddUi.Vi.Text = 'đang gõ' } { -not $App.NodeJob -and -not $App.Job -and $AddUi.Open -and $AddUi.Vi.Text -ceq 'đang gõ' } 100
Add-StStep 'đang gõ dở mà có ghi chú DC mới: chữ đã gõ còn nguyên, có báo' { Send-StNote $stB } { $null -ne $App.HoldStamp -and $AddUi.Open -and $AddUi.Vi.Text -ceq 'đang gõ' -and $App.LastText -ceq $stA }
Add-StStep 'hủy: khung đóng, không lưu, ghi chú mới tự hiện' { $AddUi.Cancel.PerformClick() } { -not $AddUi.Open -and -not $Dict.Map.ContainsKey($ST.Hold) -and $App.LastText -ceq $stB }
Add-StStep 'chưa gõ gì mà có ghi chú mới: khung tự đóng, ghi chú mới hiện' { Invoke-StClick (Get-StNewItem 0); $ST.Hold = $null } { if ($AddUi.Open -and -not $ST.Hold) { $ST.Hold = 1; Send-StNote $stA }; $ST.Hold -and -not $AddUi.Open -and $App.LastText -ceq $stA }
foreach ($n in 1..15) {
  Add-StStep "mở rồi hủy lần $n" { Invoke-StClick (Get-StNewItem 0); $ST.Hold = $null } { if ($AddUi.Open -and -not $ST.Hold) { $ST.Hold = 1; $App.AddAct = 'cancel' }; $ST.Hold -and -not $AddUi.Open }
}
Add-StStep 'nhật ký không có lỗi nào trong lúc thao tác' { } { -not (Select-String -LiteralPath $LogPath -Pattern 'LỖI giao diện|Tick:|THOÁT DO LỖI' -Encoding UTF8 -Quiet) } 2
Add-StStep 'đối chứng: cố ý gây lỗi trong sự kiện thì được ghi nhật ký, ứng dụng vẫn chạy' { [void]$form.BeginInvoke([Action]{ throw 'lỗi cố ý của ca kiểm thử' }) } { Select-String -LiteralPath $LogPath -Pattern 'LỖI giao diện: .*lỗi cố ý' -Encoding UTF8 -Quiet }

$stTimer = New-Object Windows.Forms.Timer
$stTimer.Interval = 150
$stTimer.add_Tick({
    if ($ST.Phase -eq 'end' -or $App.InTick) { return }
    if ($ST.I -ge $ST.Steps.Count) {
      $ST.Phase = 'end'
      Add-StResult $true 'ứng dụng sống tới hết các bước'
      [IO.File]::AppendAllText($SelfTest, "HET $($ST.Fails)`r`n", (New-Object Text.UTF8Encoding $false))
      $Ctx.ExitThread()
      return
    }
    $step = $ST.Steps[$ST.I]
    try {
      if ($ST.Phase -eq 'do') { $ST.Phase = 'wait'; $ST.Since = Get-Date; & $step.Do; return }
      $ok = [bool](& $step.Until)
      $late = ((Get-Date) - $ST.Since).TotalSeconds -gt $step.Sec
      if ($ok -or $late) { Add-StResult $ok $step.Name; $ST.I++; $ST.Phase = 'do' }
    } catch { Add-StResult $false "$($step.Name): $($_.Exception.Message)"; $ST.I++; $ST.Phase = 'do' }
  })
$stTimer.Start()
