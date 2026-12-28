param($OutputFile)
$env:PSModulePath="$PSHOME\Modules"
$ErrorActionPreference='SilentlyContinue'
function Find-Olex {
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
 foreach($base in @($env:ProgramFiles,${env:ProgramFiles(x86)},"$env:LOCALAPPDATA\Programs",$env:LOCALAPPDATA,$env:USERPROFILE)){
  Get-ChildItem -LiteralPath $base -Directory -Filter 'Olex*' | ForEach-Object {$_.FullName; Get-ChildItem -LiteralPath $_.FullName -Directory -Filter 'Olex*' | ForEach-Object {$_.FullName}}
 }
}
$paths=@(Find-Olex | Where-Object {$_ -and (Test-Path -LiteralPath "$_\olex2.exe") -and (Test-Path -LiteralPath "$_\etc\scripts\customScripts.py")} | Sort-Object -Unique)
if($paths.Count -eq 1){[IO.File]::WriteAllText($OutputFile,$paths[0],[Text.Encoding]::Unicode)}
