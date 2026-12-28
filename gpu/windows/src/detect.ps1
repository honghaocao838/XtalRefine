param($OutputFile)
$env:PSModulePath="$PSHOME\Modules"
$ErrorActionPreference='SilentlyContinue'
function Find-Olex {
 Get-Process olex2 | ForEach-Object {if($_.Path){Split-Path -LiteralPath $_.Path}}
 $shell = New-Object -ComObject WScript.Shell
 foreach($key in 'DesktopDirectory','CommonDesktopDirectory','Programs','CommonPrograms'){
  $folder=[Environment]::GetFolderPath($key)
  if(!$folder){continue}
  foreach($link in Get-ChildItem -LiteralPath $folder -Filter '*olex*.lnk' -Recurse -File){
   $target=$shell.CreateShortcut($link.FullName).TargetPath
   if($target -like '*\olex2.exe'){Split-Path -LiteralPath $target}
  }
 }
 foreach($key in 'HKCU:\Software','HKLM:\Software','HKLM:\Software\WOW6432Node'){
  Get-ItemProperty "$key\Microsoft\Windows\CurrentVersion\Uninstall\*" | Where-Object DisplayName -Like '*Olex2*' | ForEach-Object {$_.InstallLocation}
 }
 foreach($drive in [IO.DriveInfo]::GetDrives()){
  if($drive.DriveType -ne 'Fixed' -or !$drive.IsReady){continue}
  foreach($name in 'Program Files','Program Files (x86)',''){
   $base=Join-Path $drive.RootDirectory.FullName $name
   Get-ChildItem -LiteralPath $base -Directory -Filter 'Olex*' | ForEach-Object {$_.FullName}
  }
 }
 foreach($base in @($env:ProgramFiles,${env:ProgramFiles(x86)},"$env:LOCALAPPDATA\Programs",$env:LOCALAPPDATA,$env:USERPROFILE)){
  Get-ChildItem -LiteralPath $base -Directory -Filter 'Olex*' | ForEach-Object {$_.FullName; Get-ChildItem -LiteralPath $_.FullName -Directory -Filter 'Olex*' | ForEach-Object {$_.FullName}}
 }
}
$paths=@(Find-Olex | Where-Object {$_ -and (Test-Path -LiteralPath "$_\olex2.exe") -and (Test-Path -LiteralPath "$_\etc\scripts\customScripts.py")} | Sort-Object -Unique)
[IO.File]::WriteAllLines($OutputFile,[string[]]$paths,[Text.Encoding]::Unicode)
