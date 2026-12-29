param([string]$Olex,[switch]$Remove)
$env:PSModulePath="$PSHOME\Modules"
$ErrorActionPreference='Stop'
try {
 $path=(Resolve-Path -LiteralPath $Olex).ProviderPath
 if(Get-Process olex2 -ErrorAction SilentlyContinue){throw 'Close Olex2 and retry.'}
 if(!$Remove){
  $root=Split-Path -LiteralPath $PSScriptRoot
  foreach($pair in @(
    @('XtalRefine.exe','680a4cb1aeb7e18260a2baf609398402c4caaae6d7735b01d4fe5b2d6acf8c4e'),
    @('app\XtalRefine.dll','d1eb93d1169ae58497b6231a8dd55f23f5cde809486e836eb3d2a825e7e77141'))){
    $sha=[Security.Cryptography.SHA256]::Create()
    $stream=[IO.File]::OpenRead((Join-Path $root $pair[0]))
    try { $digest=[BitConverter]::ToString($sha.ComputeHash($stream)).Replace("-","") } finally { $stream.Dispose(); $sha.Dispose() }
    if($digest -ne $pair[1]){throw 'GPU engine verification failed.'}
  }
  $exe=Join-Path $root 'XtalRefine.exe'
  $v=& $exe --version
  if($LASTEXITCODE -ne 0 -or $v -ne 'XtalRefine 1.0.4'){throw 'Engine version mismatch.'}
  & $exe --verify-package
  if($LASTEXITCODE -ne 0){throw 'Engine verification failed.'}
 }
 & "$PSScriptRoot\install_olex2.ps1" -Olex2Directory $path -Uninstall:$Remove
 exit 0
} catch {Write-Output $_.Exception.Message; exit 1}
