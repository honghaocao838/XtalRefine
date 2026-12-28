param([string]$Root,[string]$Olex)
$ErrorActionPreference='Stop'
$env:PSModulePath="$PSHOME\Modules"
$reg='HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall'
$cli="$reg\XtalRefinePortable31"
$key="$reg\XtalRefineOlex32"
$log="$env:TEMP\XtalRefine-GPU.log"
function Register($k,$dir,$title){
 if(!(Test-Path $k)){New-Item $k | Out-Null}
 foreach($pair in @{DisplayName=$title;DisplayVersion='3.3.4';InstallLocation=$dir;UninstallString=('"'+$dir+'\Uninstall.exe"')}.GetEnumerator()){
  Set-ItemProperty $k $pair.Key $pair.Value
 }
}
try{
 $new=!(Test-Path -LiteralPath "$Root\XtalRefine.exe")
 $prev=Get-ItemProperty $key -ErrorAction SilentlyContinue
 $engine=Get-ItemProperty $cli -ErrorAction SilentlyContinue
 if($engine -and $engine.InstallLocation -ne $Root){throw 'Another engine is registered.'}
 if($prev -and ($prev.Engine -ne $Root -or $prev.Olex2 -ne $Olex)){throw 'Remove the existing add-on before changing folders.'}
 $dir="$Root\OlexBridge32"
 if($Olex){
  if(!(Test-Path -LiteralPath "$Olex\olex2.exe") -or !(Test-Path -LiteralPath "$Olex\etc\scripts\customScripts.py")){throw 'Invalid Olex2 directory.'}
  if(!$prev -and (Test-Path -LiteralPath $dir)){throw 'Plugin directory in use.'}
  if(Get-Process olex2 -ErrorAction SilentlyContinue){throw 'Close Olex2 before installing.'}
 }
 $flag=[int][bool]$Olex
 & "$PSHOME\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$PSScriptRoot\gpu.ps1" -Root $Root -Action Commit -Plugin $flag
 if($LASTEXITCODE){throw 'Engine update failed.'}
 if($new){
  Copy-Item -LiteralPath "$PSScriptRoot\Uninstall.exe" -Destination $Root
  Register $cli $Root 'XtalRefine GPU 3.3.4'
  $menu=Join-Path ([Environment]::GetFolderPath('Programs')) 'XtalRefine GPU 3.3.4'
  [void][IO.Directory]::CreateDirectory($menu)
  $lnk=(New-Object -ComObject WScript.Shell).CreateShortcut("$menu\XtalRefine CLI.lnk")
  $lnk.TargetPath=$env:ComSpec
  $lnk.Arguments='/D /K ".\XtalRefine.exe --help"'
  $lnk.WorkingDirectory=$Root
  $lnk.Save()
 }elseif($engine){
  Set-ItemProperty $cli DisplayName 'XtalRefine GPU 3.3.4'
  Set-ItemProperty $cli DisplayVersion '3.3.4'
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
   Copy-Item -LiteralPath "$PSScriptRoot\Uninstall.exe" -Destination $dir
   $lines=& "$PSHOME\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$dir\manage.ps1" -Olex $Olex
   $rc=$LASTEXITCODE
   Add-Content -LiteralPath $log -Value $lines -Encoding UTF8
   if($rc){throw 'Olex2 startup entry could not be installed.'}
  }catch{
   if(Test-Path -LiteralPath $dir){Remove-Item -LiteralPath $dir -Recurse -Force}
   if(Test-Path -LiteralPath $old){[IO.Directory]::Move($old,$dir)}
   throw
  }
  Register $key $dir 'XtalRefine for Olex2'
  Set-ItemProperty $key Engine $Root
  Set-ItemProperty $key Olex2 $Olex
  if(Test-Path -LiteralPath $old){
   foreach($file in Get-ChildItem "$PSScriptRoot\bridge" -File -Recurse){
    $rel=$file.FullName.Substring(("$PSScriptRoot\bridge").Length)
    if([IO.File]::Exists("$old$rel")){[IO.File]::Delete("$old$rel")}
   }
   [IO.File]::Delete("$old\Uninstall.exe")
   Get-ChildItem "$old\olex2\__pycache__\xtalrefine*.pyc" -ErrorAction SilentlyContinue | Remove-Item -Force
   foreach($path in @("$old\olex2\__pycache__","$old\olex2",$old)){
    if((Test-Path -LiteralPath $path) -and !(Get-ChildItem -LiteralPath $path -Force)){[IO.Directory]::Delete($path)}
   }
  }
 }
 exit 0
}catch{Add-Content -LiteralPath $log -Value $_.Exception.ToString() -Encoding UTF8;exit 17}
