param([string]$Root,[string]$Olex,[ValidateSet('xl','table')][string]$OutputStyle='table')
$ErrorActionPreference='Stop'
$env:PSModulePath="$PSHOME\Modules"
$reg='HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall'
$cli="$reg\XtalRefinePortable31"
$key="$reg\XtalRefineOlex32"
$log="$env:TEMP\XtalRefine-GPU.log"
function Register($k,$dir,$title){
 if(!(Test-Path $k)){New-Item $k | Out-Null}
 foreach($pair in @{DisplayName=$title;DisplayVersion='1.0.5';InstallLocation=$dir;UninstallString=('"'+$dir+'\Uninstall.exe"')}.GetEnumerator()){
  Set-ItemProperty $k $pair.Key $pair.Value
 }
}
function Set-Hook([string]$Path,[bool]$Remove){
 $lines=& "$PSScriptRoot\bridge\install_olex2.ps1" -Olex2Directory $Path -BridgeDirectory $dir -Staging -Uninstall:$Remove -AllowElevation:($env:XTR_INTERACTIVE -eq '1')
 if($lines){Add-Content -LiteralPath $log -Value $lines -Encoding UTF8}
}
$undoNew=$false
$undoOld=$false
try{
 $new=!(Test-Path -LiteralPath "$Root\XtalRefine.exe")
 $prev=Get-ItemProperty $key -ErrorAction SilentlyContinue
 $engine=Get-ItemProperty $cli -ErrorAction SilentlyContinue
 if($engine -and $engine.InstallLocation -ne $Root){throw 'Another engine is registered.'}
 if($prev -and ($prev.Engine -ne $Root -or !$Olex)){throw 'Remove the existing add-on before changing folders.'}
 $dir="$Root\OlexBridge32"
 if($Olex){
  if(!(Test-Path -LiteralPath "$Olex\olex2.exe") -or !(Test-Path -LiteralPath "$Olex\etc\scripts\customScripts.py")){throw 'Invalid Olex2 directory.'}
  if(!$prev -and (Test-Path -LiteralPath $dir)){throw 'Plugin directory in use.'}
  if(Get-Process olex2 -ErrorAction SilentlyContinue){throw 'Close Olex2 before installing.'}
 }
 # Resolve both startup edits before changing the engine or replacing its uninstall entry.
 if($Olex){
  $Olex=(Resolve-Path -LiteralPath $Olex).ProviderPath
  $switch=$prev -and $prev.Olex2 -ne $Olex
  $hadEntry=[IO.File]::ReadAllText("$Olex\etc\scripts\customScripts.py").Contains('# BEGIN XtalRefine startup')
  Set-Hook $Olex $false
  $undoNew=!$hadEntry
  if($switch){
   $restoreOld=Test-Path -LiteralPath "$($prev.Olex2)\etc\scripts\customScripts.py"
   if($restoreOld){$restoreOld=[IO.File]::ReadAllText("$($prev.Olex2)\etc\scripts\customScripts.py").Contains('# BEGIN XtalRefine startup')}
   Set-Hook $prev.Olex2 $true
   $undoOld=$restoreOld
  }
 }
 $flag=[int][bool]$Olex
 & "$PSHOME\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PSScriptRoot\gpu.ps1" -Root $Root -Action Commit -Plugin $flag
 if($LASTEXITCODE){throw 'Engine update failed.'}
 if($new -or $engine){
  Copy-Item -LiteralPath "$PSScriptRoot\Uninstall.exe" -Destination "$Root\Uninstall.exe" -Force
  Register $cli $Root 'XtalRefine GPU 1.0.5'
  $menu=Join-Path ([Environment]::GetFolderPath('Programs')) 'XtalRefine GPU 1.0.5'
  [void][IO.Directory]::CreateDirectory($menu)
  $lnk=(New-Object -ComObject WScript.Shell).CreateShortcut("$menu\XtalRefine CLI.lnk")
  $lnk.TargetPath=$env:ComSpec
  $lnk.Arguments='/D /K ".\XtalRefine.exe --help"'
  $lnk.WorkingDirectory=$Root
  $lnk.Save()
  if($engine -and $engine.DisplayName -match '^XtalRefine GPU (1\.0\.[34]|3\.3(\.\d+)?)$' -and $engine.DisplayName -ne 'XtalRefine GPU 1.0.5'){
   $oldMenu=Join-Path ([Environment]::GetFolderPath('Programs')) $engine.DisplayName
   if([IO.File]::Exists("$oldMenu\XtalRefine CLI.lnk")){[IO.File]::Delete("$oldMenu\XtalRefine CLI.lnk")}
   if([IO.Directory]::Exists($oldMenu) -and ![IO.Directory]::GetFileSystemEntries($oldMenu).Length){[IO.Directory]::Delete($oldMenu)}
  }
 }
 if(Test-Path -LiteralPath "$PSScriptRoot\tested.txt"){
  $selected=[IO.File]::ReadAllText("$PSScriptRoot\tested.txt")
  if($new -or $engine){Set-ItemProperty $cli CuBlasDirectory $selected}
  else{[IO.File]::WriteAllText("$Root\app\xtalrefine.cuda",$selected,[Text.Encoding]::UTF8)}
 }
 if($Olex){
  $old="$Root\OlexBridge32.previous-"+[Guid]::NewGuid().ToString('N')
  if(Test-Path -LiteralPath $dir){[IO.Directory]::Move($dir,$old)}
  try{
   Copy-Item -LiteralPath "$PSScriptRoot\bridge" -Destination $dir -Recurse
   [IO.File]::WriteAllText("$dir\output-style.txt",$OutputStyle,[Text.Encoding]::ASCII)
   Copy-Item -LiteralPath "$PSScriptRoot\Uninstall.exe" -Destination $dir
   if(!(Test-Path -LiteralPath "$dir\load_olex2.py")){throw 'Missing Olex2 loader.'}
  }catch{
   if(Test-Path -LiteralPath $dir){Remove-Item -LiteralPath $dir -Recurse -Force}
   if(Test-Path -LiteralPath $old){[IO.Directory]::Move($old,$dir)}
   throw
  }
  Register $key $dir 'XtalRefine for Olex2'
  Set-ItemProperty $key Engine $Root
  Set-ItemProperty $key Olex2 $Olex
  $undoNew=$false;$undoOld=$false
  if(Test-Path -LiteralPath $old){
   foreach($file in Get-ChildItem "$PSScriptRoot\bridge" -File -Recurse){
    $rel=$file.FullName.Substring(("$PSScriptRoot\bridge").Length)
    if([IO.File]::Exists("$old$rel")){[IO.File]::Delete("$old$rel")}
   }
   [IO.File]::Delete("$old\output-style.txt")
   [IO.File]::Delete("$old\Uninstall.exe")
   Get-ChildItem "$old\olex2\__pycache__\xtalrefine*.pyc" -ErrorAction SilentlyContinue | Remove-Item -Force
   foreach($path in @("$old\olex2\__pycache__","$old\olex2",$old)){
    if((Test-Path -LiteralPath $path) -and !(Get-ChildItem -LiteralPath $path -Force)){[IO.Directory]::Delete($path)}
   }
  }
 }
 exit 0
}catch{
 $failure=$_.Exception
 Add-Content -LiteralPath $log -Value $failure.ToString() -Encoding UTF8
 if($undoOld){try{Set-Hook $prev.Olex2 $false}catch{Add-Content $log $_.Exception.Message}}
 if($undoNew){try{Set-Hook $Olex $true}catch{Add-Content $log $_.Exception.Message}}
 if($failure.GetBaseException().NativeErrorCode -eq 1223){exit 23}
 exit 17
}
