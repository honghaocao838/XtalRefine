param([string]$Kind,[int]$Quiet,[string]$Root,[string]$Olex)
$ErrorActionPreference='Stop'
$env:PSModulePath="$PSHOME\Modules"
$log="$env:TEMP\XtalRefine-GPU.log"
$zh=([Globalization.CultureInfo]::CurrentUICulture.Name -like 'zh*') -or ([Globalization.CultureInfo]::CurrentCulture.Name -like 'zh*')
function L($cn,$en){if($zh){$cn}else{$en}}
$reg='HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall'
$cli=Get-ItemProperty "$reg\XtalRefinePortable31" -ErrorAction SilentlyContinue
$previous=Get-ItemProperty "$reg\XtalRefineOlex32" -ErrorAction SilentlyContinue
if(!$Root){$Root=if($cli){$cli.InstallLocation}elseif($previous){$previous.Engine}elseif($Kind -eq 'Update'){"$env:LOCALAPPDATA\Programs\XtalRefine Portable 3.1"}else{"$env:LOCALAPPDATA\Programs\XtalRefine GPU 1.0.5"}}
if(!$Olex -and $previous){$Olex=$previous.Olex2}
$script:outputStyle='table'
$styleFile=Join-Path $Root 'OlexBridge32\output-style.txt'
if([IO.File]::Exists($styleFile)){
 $savedStyle=[IO.File]::ReadAllText($styleFile).Trim()
 if($savedStyle -in @('xl','table')){$script:outputStyle=$savedStyle}
}
$script:hosts=@()
if($Olex -and ([IO.Path]::GetFileName($Olex) -ieq 'olex2.exe')){$Olex=Split-Path -LiteralPath $Olex}
$script:library=[string]$cli.CuBlasDirectory
if(!$script:library -and (Test-Path -LiteralPath "$Root\app\xtalrefine.cuda")){$script:library=[IO.File]::ReadAllText("$Root\app\xtalrefine.cuda").Trim()}
$script:knownEnvs=@()
$script:parentDir="$env:LOCALAPPDATA\XtalRefine\GPU-V3"
function BeginTask($action){
 $info=New-Object Diagnostics.ProcessStartInfo
 $info.FileName="$PSHOME\powershell.exe"
 $info.WorkingDirectory=$PSScriptRoot
 $info.UseShellExecute=$false
 $info.CreateNoWindow=$true
 $info.RedirectStandardOutput=$true
 $info.RedirectStandardError=$true
 $base='-NoProfile -NonInteractive -ExecutionPolicy Bypass -File '
 $info.EnvironmentVariables['XTR_INTERACTIVE']=[string](1-$Quiet)
 $info.EnvironmentVariables['XTR_SETUP_BIN']=[string]$script:library
 $info.EnvironmentVariables['XTR_SETUP_PARENT']=$script:parentDir
 if($action -eq 'Scan'){
  [IO.File]::Delete("$PSScriptRoot\found-libs.json")
  $info.Arguments=$base+'"'+$PSScriptRoot+'\discover.ps1" "'+$PSScriptRoot+'\found-libs.json"'
 }elseif($action -eq 'Install'){
  $info.Arguments=$base+'"'+$PSScriptRoot+'\deploy.ps1" -Root "'+$script:Root+'" -Olex "'+$script:Olex+'" -OutputStyle '+$script:outputStyle
 }else{
  $info.Arguments=$base+'"'+$PSScriptRoot+'\gpu.ps1" -Root "'+$script:Root+'" -Action '+$action
 }
 $script:job=[Diagnostics.Process]::Start($info)
 $script:outTask=$job.StandardOutput.ReadToEndAsync()
 $script:errTask=$job.StandardError.ReadToEndAsync()
 $script:actionName=$action
}
if($Quiet){
 if($Kind -eq 'Update' -and !(Test-Path -LiteralPath "$Root\XtalRefine.exe")){exit 16}
 BeginTask 'Check'
 $job.WaitForExit()
 if($job.ExitCode){exit $job.ExitCode}
 BeginTask 'Install'
 $job.WaitForExit()
 exit $job.ExitCode
}
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$script:exitCode=1223
$script:busy=$false
$script:step=1
$script:mode=''
$script:nextAction=''
$script:device=''
$script:pred=''
$script:downloaded=$false
$script:started=Get-Date
$navy='#112C3D';$teal='#006F68';$ink='#162E3E';$muted='#506477';$light='#F0F5F7';$white='#FFFFFF'
function C($v){[Drawing.ColorTranslator]::FromHtml($v)}
$form=New-Object Windows.Forms.Form
$form.Text='XtalRefine GPU 1.0.5'
$form.StartPosition='CenterScreen'
$form.FormBorderStyle='FixedDialog'
$form.MaximizeBox=$false
$form.BackColor=C $white
$form.ShowIcon=$false
$form.AutoScaleMode='None'
$g=$form.CreateGraphics()
$scale=$g.DpiX/96
$g.Dispose()
function D($n){[int][Math]::Round($n*$scale)}
$form.ClientSize=New-Object Drawing.Size((D 774),(D 526))
function Box($kind,$parent,$x,$y,$w,$h,$txt='',$size=10,$color='#162E3E',$bold=$false){
 $c=New-Object ("Windows.Forms."+$kind)
 $c.SetBounds((D $x),(D $y),(D $w),(D $h))
 $c.ForeColor=C $color
 $style=if($bold){[Drawing.FontStyle]::Bold}else{[Drawing.FontStyle]::Regular}
 $family=if($zh){'Microsoft YaHei UI'}else{'Segoe UI'}
 $c.Font=New-Object Drawing.Font($family,$size,$style)
 if($kind -eq 'Label'){$c.TextAlign='MiddleLeft';$c.UseMnemonic=$false;$c.AutoEllipsis=$true}
 if($kind -eq 'Button'){$c.FlatStyle='Flat';$c.FlatAppearance.BorderSize=0;$c.BackColor=C $light;$c.Cursor='Hand'}
 $c.Text=$txt
 $parent.Controls.Add($c)
 return $c
}
$rail=Box Panel $form 0 0 202 526
$rail.BackColor=C $navy
$null=Box Label $rail 24 24 174 38 'XtalRefine' 19 $white $true
$null=Box Label $rail 26 65 160 24 'GPU    /    1.0.5' 10 '#75DACA' $true
$items=@()
$titles=@((L '环境检测' 'GPU check'),(L '安装内容' 'Components'),(L '安装结果' 'Finish'))
for($i=0;$i -lt 3;$i++){
 $item=Box Label $rail 14 (134+54*$i) 174 44 ("   0"+($i+1)+"     "+$titles[$i]) 10 $white $true
 $items+=$item
}
$rail.Add_Paint({
 param($sender,$eventArgs)
 $g=$eventArgs.Graphics;$g.SmoothingMode='AntiAlias'
 $pen=New-Object Drawing.Pen((C '#305669'),(D 1))
 $brush=New-Object Drawing.SolidBrush((C '#66C6BC'))
 foreach($r in 0..2){foreach($k in 0..3){
  $x=31+$k*45+($r%2)*22;$y=350+$r*39
  if($k -lt 3){$g.DrawLine($pen,(D $x),(D $y),(D ($x+45)),(D $y))}
  if($r -lt 2){foreach($dx in @(-23,22)){if(($x+$dx) -gt 20 -and ($x+$dx) -lt 191){$g.DrawLine($pen,(D $x),(D $y),(D ($x+$dx)),(D ($y+39)))}}}
  $g.FillEllipse($brush,(D ($x-3)),(D ($y-3)),(D 6),(D 6))
 }}
 $pen.Dispose();$brush.Dispose()
})
$license=Box Button $rail 22 438 159 27 (L '学术非商用 · ASL 1.0' 'Academic use · ASL 1.0') 9 $white
$license.BackColor=C $navy
$license.Add_Click({Start-Process "$env:WINDIR\System32\notepad.exe" -ArgumentList ('"'+$PSScriptRoot+'\bridge\LICENSE.txt"')})
$null=Box Label $rail 26 470 158 24 'Windows   ·   x64' 9 '#AFBFCA'
$title=Box Label $form 235 20 235 46 '' 18 $ink $true
$intro=Box Label $form 237 64 503 50 '' 10 $muted
$body=Box Panel $form 236 120 504 312
$footer=Box Panel $form 202 448 572 78
$footer.BackColor=C '#F4F7F9'
$back=Box Button $footer 26 18 98 41 (L '上一步' 'Back') 10 $muted
$cancel=Box Button $footer 261 18 86 41 (L '取消' 'Cancel') 10 $muted
$go=Box Button $footer 359 18 179 41 '' 10 $white $true
$go.BackColor=C $teal
$guide=Box Button $form 473 26 160 32 (L '显卡与 cuBLAS 说明' 'GPU and cuBLAS') 9 $teal
$guide.BringToFront()
$guide.Add_Click({ShowGpuGuide})
$inspect=Box Button $form 641 26 99 32 (L '查看日志' 'View log') 9 $teal
$inspect.BringToFront()
$inspect.Add_Click({if(Test-Path -LiteralPath $log){Start-Process notepad.exe -ArgumentList ('"'+$log+'"')}})
# Allow repair/removal of an older registered installation without requiring a working GPU.
$remove=Box Button $footer 26 18 174 41 (L '卸载已安装版本' 'Uninstall existing copy') 9 $muted
$remove.Visible=$false
$remove.Add_Click({
 if($script:busy){return}
 $path=if($cli){$cli.InstallLocation}else{$previous.InstallLocation}
 if(!$path -or ![IO.Path]::IsPathRooted($path)){return}
 $ask=(L '卸载此版本和关联的 Olex2 插件？' 'Remove this installation and its Olex2 add-on?')+"`r`n"+$path
 if([Windows.Forms.MessageBox]::Show($form,$ask,'XtalRefine','YesNo','Question','Button2') -ne 'Yes'){return}
 $proc=Start-Process "$PSScriptRoot\Uninstall.exe" -ArgumentList ('_?='+$path) -Wait -PassThru
 if(!$proc.ExitCode -and !(Test-Path "$reg\XtalRefinePortable31") -and !(Test-Path "$reg\XtalRefineOlex32")){
  $script:exitCode=0;$form.Close()
 }
})
$timer=New-Object Windows.Forms.Timer
$timer.Interval=240
function Page($n,$heading,$sub){
 $script:step=$n
 $body.Controls.Clear()
 $title.Text=$heading;$intro.Text=$sub
 for($i=0;$i -lt 3;$i++){
  $items[$i].BackColor=if($i -eq ($n-1)){C '#1B4959'}else{C $navy}
  $items[$i].ForeColor=if($i -lt $n){C '#9DEDE0'}else{C '#B2C4CC'}
 }
 $back.Visible=$n -eq 2
 $remove.Visible=($n -eq 1 -and ($cli -or $previous))
 $cancel.Visible=$n -ne 3
 $go.Enabled=$true
 $inspect.Visible=Test-Path -LiteralPath $log
}
function Row($y,$key,$value){
 $r=Box Panel $body 0 $y 504 45
 $r.BackColor=C $light
 $null=Box Label $r 14 2 105 40 $key 9 $muted
 Box Label $r 120 2 374 40 $value 9.5 $ink $true
}
. "$PSScriptRoot\libraries.ps1"
. "$PSScriptRoot\hardware.ps1"
function ShowCheck {
 Page 1 (L '检查运行环境' 'Check your GPU') (L '需要兼容的 NVIDIA 显卡。安装前会运行 GPU 计算测试。' 'A compatible NVIDIA GPU is required. Setup tests GPU arithmetic before installation.')
 $script:gpuLine=Row 0 (L '显卡' 'GPU') (L '正在识别…' 'Detecting…')
 $script:mathLine=Row 48 (L '计算模式' 'Mode') '—'
 $script:cpuLine=Row 96 (L '处理器' 'CPU') (Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0').ProcessorNameString
 $script:state=Box Label $body 0 153 504 34 '' 11 $teal $true
 $script:note=Box Label $body 0 191 504 63 '' 9.5 $muted
 $script:bar=Box ProgressBar $body 0 265 504 7
 $script:retry=Box Button $body 0 274 116 34 (L '重新检测' 'Check again') 9 $teal
 $script:scan=Box Button $body 126 274 182 34 (L '自动查找 cuBLAS' 'Find cuBLAS') 9 $teal
 $script:manual=Box Button $body 318 274 186 34 (L '手动选择目录…' 'Choose folder…') 9 $teal
 $scan.Add_Click({FindLibraries})
 $manual.Add_Click({$path=Pick $script:library;if($path){SelectRuntime $path}})
 $script:choose=Box Button $body 298 274 206 34 (L '选择已安装的引擎目录' 'Locate installed engine') 9 $teal
 $retry.Add_Click({$script:library='';StartCheck})

 $choose.Add_Click({$path=Pick $script:Root;if($path){$script:Root=$path;StartCheck}})
 ShowLibraryButtons $false;$choose.Visible=$false;$retry.Visible=$false
 StartCheck
}
function Pick($initial){
 $dlg=New-Object Windows.Forms.FolderBrowserDialog
 $dlg.SelectedPath=$initial
 if($dlg.ShowDialog($form) -eq 'OK'){return $dlg.SelectedPath}
}
function Busy($on){
 $script:busy=$on
 $remove.Enabled=!$on
 $go.Enabled=!$on;$back.Enabled=!$on;$cancel.Enabled=!$on
 if($script:step -eq 2){
  $styleBox.Enabled=(!$on -and $cb.Checked)
  $cb.Enabled=(!$on -and !$previous)
 }
 $bar.Visible=$on
 if($on){$bar.Style='Marquee';$go.Text=L '请稍候…' 'Please wait…';$timer.Start()}else{$timer.Stop()}
}
function StartCheck{
 $retry.Visible=$false;ShowLibraryButtons $false;$choose.Visible=$false
 $state.ForeColor=C $teal
 $state.Text=L '正在检测显卡和运行库…' 'Checking GPU and runtime libraries…'
 $note.Text=L '解包并校验引擎，然后测试 GPU。不会切换到 CPU。' 'Verifying the engine and testing GPU arithmetic. CPU fallback is disabled.'
 if($script:library){$note.Text=$script:library}
 Busy $true
 $form.Refresh()
 $raw=(& "$PSScriptRoot\XtrProbe.exe" | Out-String)
 $code=$LASTEXITCODE
 $script:device=if($raw -match 'Selected CUDA GPU #\d+ ([^,\r\n]+)'){$Matches[1]}else{L '未找到兼容显卡' 'No compatible device detected'}
 $gpuLine.Text=$device
 DescribeDevice $raw $code
 $mathLine.Text=if($code -eq 0){'GPU Ozaki-7'}elseif($code -eq 10){'GPU FP64'}else{'—'}
 if($Kind -eq 'Update' -and !(Test-Path -LiteralPath "$script:Root\XtalRefine.exe")){
  Busy $false
  $state.Text=L '请选择已有的 XtalRefine 目录' 'Locate your XtalRefine installation'
  $note.Text=L '升级包适用于 1.0.3、1.0.4 或 3.1 至 3.3.5。首次安装请使用完整包。' 'This update requires an existing installation. For a first installation, use the full setup.'
  $choose.Visible=$true;$go.Enabled=$false;$go.Text=L '下一步' 'Continue'
  return
 }
 BeginTask 'Check'
}
function ShowOptions{
 Page 2 (L '选择安装内容' 'Choose components') (L '引擎用于 GPU 精修。安装插件后，可在 Olex2 中直接选择 XtalRefine。' 'The GPU engine runs refinements. The add-on puts XtalRefine in the Olex2 program list.')
 $existing=Test-Path -LiteralPath "$script:Root\XtalRefine.exe"
 $desc=if($existing){L '更新 GPU 精修引擎和使用说明' 'Update GPU engine and documentation'}else{L '安装 GPU 1.0.5 精修引擎' 'Install GPU 1.0.5 engine'}
 $null=Box Label $body 0 0 503 30 $desc 11 $ink $true
 if($existing){$intro.Text=L '升级后仅支持 GPU 精修。原有的项目和数据文件会保留。' 'This update requires GPU refinement. Existing project and data files are preserved.'}
 $script:rootBox=Box TextBox $body 1 43 401 32 $script:Root 9
 $rootBox.ReadOnly=$true
 $rootBox.Multiline=$true;$rootBox.Height=D 44;$rootBox.Top=D 34
 $rootBox.ScrollBars='Vertical';$rootBox.WordWrap=$true
 $rb=Box Button $body 412 39 91 32 (L '更改' 'Change') 9 $teal
 $rb.Enabled=!$existing
 $rb.Add_Click({$p=Pick ([Environment]::GetFolderPath('LocalApplicationData'));if($p){$rootBox.Text=Join-Path $p 'XtalRefine GPU 1.0.5'}})
 $script:cb=Box CheckBox $body 1 96 232 33 (L '安装 Olex2 插件' 'Install the Olex2 add-on') 11 $ink $true
 $cb.Checked=$true;$cb.Enabled=!$previous
 $script:styleLabel=Box Label $body 235 96 80 32 (L '精修输出' 'Output') 9 $ink
 $script:styleBox=Box ComboBox $body 315 99 188 30 '' 9
 $styleBox.DropDownStyle='DropDownList'
 [void]$styleBox.Items.Add((L 'XtalRefine 表格' 'XtalRefine table'))
 [void]$styleBox.Items.Add((L 'XL 分行格式' 'XL multiline'))
 $styleBox.SelectedIndex=if($script:outputStyle -eq 'xl'){1}else{0}
 $styleBox.Add_SelectedIndexChanged({$script:outputStyle=if($styleBox.SelectedIndex -eq 1){'xl'}else{'table'}})
 $script:hostBox=Box ComboBox $body 1 134 401 32 '' 9
 $hostBox.DropDownWidth=D 700
 $hostBox.MaxDropDownItems=8
 foreach($path in $script:hosts){[void]$hostBox.Items.Add($path)}
 $hostBox.Text=$script:Olex
 $script:hb=Box Button $body 412 131 91 32 (L '浏览' 'Browse') 9 $teal
 $hb.Add_Click({
  $d=New-Object Windows.Forms.OpenFileDialog
  $d.Title=L '选择要集成的 olex2.exe' 'Select olex2.exe'
  $d.Filter='Olex2|olex2.exe'
  if($hostBox.Text -and (Test-Path -LiteralPath $hostBox.Text -PathType Container)){$d.InitialDirectory=$hostBox.Text}
  if($d.ShowDialog($form) -eq 'OK'){$hostBox.Text=Split-Path -LiteralPath $d.FileName}
  $d.Dispose()
 })
 $cb.Add_CheckedChanged({$hostBox.Enabled=$cb.Checked;$hb.Enabled=$cb.Checked;$notice.Visible=$cb.Checked;$styleBox.Enabled=$cb.Checked;$styleLabel.Enabled=$cb.Checked})
 $script:notice=Box Panel $body 0 170 504 113
 $notice.BackColor=C '#ECF6F4'
 $script:hostTitle=Box Label $notice 12 3 480 26 '' 9.5 $teal $true
 $script:hostPath=Box Label $notice 12 29 480 38 '' 9 $ink
 $null=Box Label $notice 12 68 480 42 (L '先关闭 Olex2。修改启动脚本前自动备份。受保护的目录会请求管理员授权。' 'Close Olex2. Setup backs up the startup script and requests permission for protected folders.') 9 $muted
 $hostBox.Add_TextChanged({UpdateHostHint})
 UpdateHostHint
 $script:bar=Box ProgressBar $body 0 292 504 7
 $bar.Visible=$false
 $go.Text=L '安装' 'Install'
}
function HostPath {
 $path=$hostBox.Text.Trim().Trim('"').TrimEnd('\')
 if($path -and [IO.Path]::GetFileName($path) -ieq 'olex2.exe'){$path=Split-Path -LiteralPath $path}
 if($path -and (Test-Path -LiteralPath $path -PathType Container)){return (Resolve-Path -LiteralPath $path).ProviderPath}
 return $path
}
function UpdateHostHint {
 try{$path=HostPath}catch{$path=''}
 $hostPath.Text=$path
 if(!$path){
  $n=$script:hosts.Count
  $hostTitle.Text=L "找到 $n 套 Olex2，请选择或浏览" "Found $n Olex2 installations. Select or browse."
 }elseif(!(Test-Path -LiteralPath "$path\olex2.exe" -PathType Leaf) -or !(Test-Path -LiteralPath "$path\etc\scripts\customScripts.py" -PathType Leaf)){
  $hostTitle.Text=L '目录不完整，请选择 olex2.exe' 'Incomplete folder. Select olex2.exe.'
 }elseif($previous -and $previous.Olex2 -ne $path){
  $hostTitle.Text=L '切换到以下目录，并移除旧目录的启动项' 'Move the add-on here and remove the previous entry'
 }else{
  $ver=[Diagnostics.FileVersionInfo]::GetVersionInfo("$path\olex2.exe").FileVersion
  $hostTitle.Text=L "将集成到 Olex2 $ver" "Selected Olex2 $ver"
 }
}
function ShowFinish{
 Page 3 (L '安装完成' 'Installation complete') (L 'GPU 计算测试已通过。' 'GPU arithmetic tests passed.')
 $null=Row 0 (L '精修引擎' 'Engine') 'XtalRefine GPU 1.0.5'
 $null=Row 48 (L '计算模式' 'Mode') $script:mode
 $add=if($script:Olex){L '已安装' 'Installed'}else{L '未选择' 'Skipped'}
 if($script:Olex){$add+='   /   '+$styleBox.SelectedItem}
 $null=Row 96 (L 'Olex2 插件' 'Olex2 add-on') $add
 $tip=if($script:Olex){L '打开 Olex2，载入结构，在 Work → Refine 的程序列表中选择 XtalRefine。' 'Open a structure in Olex2. Under Work → Refine, select XtalRefine from the program list.'}else{L '打开安装目录，运行 XtalRefine.exe --help 查看命令。' 'Run XtalRefine.exe --help in the installation folder.'}
 $null=Box Label $body 0 159 500 66 $tip 10 $ink
 $folder=Box Button $body 0 243 192 38 (L '打开安装目录' 'Open installation folder') 9 $teal
 $folder.Add_Click({Start-Process explorer.exe -ArgumentList ('"'+$script:Root+'"')})
 $go.Text=L '完成' 'Finish'
 $script:exitCode=0
}
$timer.Add_Tick({
 if(!$script:job){return}
 if(!$job.HasExited){
  if($actionName -eq 'Download'){
   $f=Get-ChildItem "$script:parentDir\.xtr-cublas-*\runtime.whl" -ErrorAction SilentlyContinue | Where-Object LastWriteTime -ge $script:started | Select-Object -First 1
   if($f){
    $bar.Style='Continuous';$bar.Value=[Math]::Min(100,[int](100*$f.Length/567544208))
    $state.Text=(L '正在下载 cuBLAS' 'Downloading cuBLAS')+'    '+[int]($f.Length/1000000)+' / 568 MB'
    if($bar.Value -ge 100){$state.Text=L '正在校验文件并复测 GPU…' 'Verifying files and retesting GPU…'}
   }
  }
  return
 }
 $job.WaitForExit()
 $code=$job.ExitCode
 $msg=$outTask.Result.Trim()
 $errors=$errTask.Result
 if($errors){Add-Content -LiteralPath $log -Value $errors -Encoding UTF8}
 $script:job=$null
 Busy $false
 $inspect.Visible=$true
 if($actionName -eq 'Scan'){
  $script:matchesFound=@()
  if($code -eq 0 -and (Test-Path "$PSScriptRoot\found-libs.json")){
   $data=Get-Content "$PSScriptRoot\found-libs.json" -Raw | ConvertFrom-Json
   $script:matchesFound=@($data.Libraries | Where-Object {$_})
   $script:knownEnvs=@($data.Environments | Where-Object {$_})
  }
  $retry.Visible=$true;ShowLibraryButtons $true
  $state.Text=if($script:matchesFound.Count){L '请选择要测试的运行库' 'Choose a runtime to test'}else{L '未找到配套的 cuBLAS 12 文件' 'No matching cuBLAS 12 pair found'}
  $note.Text=L '可手动选择包含两份 DLL 的目录，或下载到当前用户目录或指定的 Python 环境。' 'Select a folder containing both DLLs or download to your user folder or a Python environment.'
  $script:nextAction='Download';$go.Text=L '下载 cuBLAS…' 'Download cuBLAS…'
  if($script:matchesFound.Count){ChooseResult}
  return
 }
 if($actionName -eq 'Install'){
  if($code -eq 0){ShowFinish;return}
  $intro.Text=L '安装未完成。请检查目录权限并关闭 Olex2，详情见日志。' 'Installation incomplete. Close Olex2 and check permissions. See the log for details.'
  if($code -eq 23){$intro.Text=L '未获得管理员授权。请重试或选择可写的 Olex2 目录。' 'Permission declined. Retry or select a writable Olex2 folder.'}
  $go.Text=L '重试'  'Retry'
  $body.Enabled=$true
  return
 }
 $state.ForeColor=C '#985214'
 $retry.Visible=$true
 $go.Text=L '下一步' 'Continue'
 $go.Enabled=$false
 $script:nextAction=''
 if($code -eq 0){
  $script:mode=if($msg -eq 'fp64'){'GPU FP64'}else{'GPU Ozaki-7'}
  $mathLine.Text=$script:mode
  $state.ForeColor=C $teal
  $state.Text=L 'GPU 计算测试通过' 'GPU arithmetic tests passed'
  $note.Text=L '已校验引擎文件并完成三组矩阵测试。下一步选择安装目录和 Olex2 插件。' 'Engine files verified. Three matrix sizes passed. Continue to choose the installation folder and Olex2 integration.'
  if($msg -eq 'fp64'){
   if(Test-Path -LiteralPath "$PSScriptRoot\tested.txt"){$script:library=[IO.File]::ReadAllText("$PSScriptRoot\tested.txt")}
   if($script:library){$note.Text=(L '已通过测试，安装后使用此目录' 'Verified folder for this installation')+"`r`n"+$script:library}
   ShowLibraryButtons $true
  }
  $script:nextAction='Options';$go.Enabled=$true
 }elseif($code -in @(12,13,15) -or ($code -eq 14 -and $script:library)){
  $state.Text=if($code -eq 13){L '下载或校验失败' 'Download or verification failed'}elseif($script:library -or $code -eq 15){L '所选运行库未通过检测' 'The selected runtime failed the test'}else{L '未检测到 cuBLAS 12' 'cuBLAS 12 not detected'}
  $note.Text=L 'cuBLAS 是 NVIDIA 的 GPU 线性代数库。GPU FP64 需要 cuBLAS 和 cuBLASLt。可先查找本机运行库，若没有则需下载（约 568 MB）。' 'cuBLAS is an NVIDIA linear algebra library. GPU FP64 needs cuBLAS and cuBLASLt. Find a local copy or download both (568 MB).'
  $go.Text=L '下载 cuBLAS…' 'Download cuBLAS…'
  ShowLibraryButtons $true;$go.Enabled=$true;$script:nextAction='Download'
 }elseif($code -eq 16){
  $state.Text=L '无法校验安装文件' 'Package verification failed'
  $note.Text=L '请选择完整的 XtalRefine 安装目录，或查看日志确认文件是否缺失。' 'Choose the complete XtalRefine installation folder. Check the log for missing files.'
  $choose.Visible=!$cli
 }else{
  $state.Text=L 'GPU 检测未通过' 'GPU test failed'
  $note.Text=L '请检查 NVIDIA 驱动、显卡兼容性及可用显存。此版本不会切换到 CPU。' 'Check the NVIDIA driver, GPU compatibility and available memory. This edition does not switch to CPU.'
 }
})
$go.Add_Click({
 if($script:step -eq 3){$form.Close();return}
 if($script:step -eq 2){
  if($hostBox.Text -match '[\r\n"]' -or $rootBox.Text -match '[\r\n"]'){$intro.Text=L '请检查目录路径。' 'Check the folder paths.';return}
  $script:Root=$rootBox.Text.Trim().TrimEnd('\')
  $script:Olex=if($cb.Checked){try{HostPath}catch{''}}else{''}
  if($cb.Checked -and (!$script:Olex -or !(Test-Path -LiteralPath "$script:Olex\olex2.exe") -or !(Test-Path -LiteralPath "$script:Olex\etc\scripts\customScripts.py"))){
   $intro.Text=L '请选择包含 olex2.exe 和 etc\scripts\customScripts.py 的目录。' 'Choose the folder containing olex2.exe and etc\scripts\customScripts.py.'
   return
  }
  if($cb.Checked -and (Get-Process olex2 -ErrorAction SilentlyContinue)){
   $intro.Text=L '请先保存工作并关闭 Olex2，再点击安装。' 'Save your work and close Olex2 before installing.'
   return
  }
  if($previous -and $script:Olex -ne $previous.Olex2){
   $question=(L '切换 Olex2 插件到新目录？' 'Move the Olex2 add-on?')+"`r`n`r`n"+$previous.Olex2+"`r`n→ "+$script:Olex
   if([Windows.Forms.MessageBox]::Show($form,$question,'XtalRefine','YesNo','Question','Button2') -ne 'Yes'){return}
  }
  $intro.Text=if($cb.Checked){L '正在安装 GPU 引擎、备份启动脚本并配置 Olex2…' 'Installing the GPU engine, backing up the startup script and configuring Olex2…'}else{L '正在安装 GPU 引擎…' 'Installing the GPU engine…'}
  $body.Enabled=$false
  BeginTask 'Install';Busy $true
  return
 }
 if($script:nextAction -eq 'Download'){
  if(!(ChooseDestination)){return}
  $retry.Visible=$false;ShowLibraryButtons $false
  $script:library=''
  $state.Text=L '正在连接 PyPI…' 'Connecting to PyPI…'
  $note.Text=L '下载完成后将校验文件大小和 SHA-256，再安装并测试 GPU。' 'Setup will verify the file size and SHA-256 before installation and retest the GPU.'
  $script:started=(Get-Date).AddSeconds(-1)
  BeginTask 'Download';Busy $true
 }elseif($script:nextAction -eq 'Options'){ShowOptions}
})
$cancel.Add_Click({$form.Close()})
$back.Add_Click({ShowCheck})
$form.Add_FormClosing({param($sender,$eventArgs)if($script:busy){$eventArgs.Cancel=$true}})
$form.Add_Shown({
 try{
  & "$PSScriptRoot\detect.ps1" "$PSScriptRoot\found.txt"
  if(Test-Path "$PSScriptRoot\found.txt"){$script:hosts=@([IO.File]::ReadAllLines("$PSScriptRoot\found.txt"))}
  if($script:Olex -and $script:Olex -notin $script:hosts){$script:hosts=@($script:Olex)+$script:hosts}
  if(!$script:Olex -and $script:hosts.Count -eq 1){$script:Olex=$script:hosts[0]}
  ShowCheck
 }catch{[IO.File]::WriteAllText($log,($_ | Out-String));$script:busy=$false;$form.Close()}
})
[void]$form.ShowDialog()
exit $script:exitCode
