param([string]$Root,[int]$Quiet)
$ErrorActionPreference='Stop'
$env:PSModulePath="$PSHOME\Modules"
$log="$env:TEMP\XtalRefine-uninstall.log"
$reg='HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall'
try{
 $cli=Get-ItemProperty "$reg\XtalRefinePortable31" -ErrorAction SilentlyContinue
 $addon=Get-ItemProperty "$reg\XtalRefineOlex32" -ErrorAction SilentlyContinue
 $full=$cli -and $cli.InstallLocation -eq $Root
 if(!$full -and (!$addon -or $addon.InstallLocation -ne $Root)){throw 'Unknown uninstall location.'}
 if($full){
  if(!(Test-Path -LiteralPath "$Root\SHA256SUMS") -and !(Test-Path -LiteralPath "$Root\app\XtalRefine.dll")){throw 'Engine folder could not be verified.'}
  foreach($name in 'app\XtalRefine.dll','XtalRefine.exe','.dotnet\dotnet.exe'){
   if([IO.File]::Exists("$Root\$name")){
    $file=[IO.File]::Open("$Root\$name",'Open','Read','None')
    $file.Dispose()
   }
  }
 }
 if($addon -and (!$full -or $addon.Engine -eq $Root)){
  if($addon.InstallLocation -ne "$($addon.Engine)\OlexBridge32" -or !$addon.Olex2){throw 'Invalid Olex2 add-on registration.'}
  if(Get-Process olex2 -ErrorAction SilentlyContinue){throw 'Close Olex2 before removing its add-on.'}
  $lines=& "$PSScriptRoot\install_olex2.ps1" -BridgeDirectory $addon.InstallLocation -Olex2Directory $addon.Olex2 -Uninstall -AllowElevation:(!$Quiet)
  if($lines){Add-Content -LiteralPath $log -Value $lines -Encoding UTF8}
 }
 if($full){
  $programs=[Environment]::GetFolderPath('Programs')
  foreach($menu in Get-ChildItem -LiteralPath $programs -Directory -Filter 'XtalRefine GPU *'){
   $path=Join-Path $menu.FullName 'XtalRefine CLI.lnk'
   if(![IO.File]::Exists($path)){continue}
   $shortcut=(New-Object -ComObject WScript.Shell).CreateShortcut($path)
   if($shortcut.WorkingDirectory -eq $Root){
    [IO.File]::Delete($path)
    if(![IO.Directory]::GetFileSystemEntries($menu.FullName).Length){[IO.Directory]::Delete($menu.FullName)}
   }
  }
 }
 exit 0
}catch{
 Add-Content -LiteralPath $log -Value $_.Exception.ToString() -Encoding UTF8
 exit 1
}
