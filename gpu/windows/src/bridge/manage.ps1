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
    @('app\XtalRefine.dll','58e643d41db338cbba31ef0e4207cc1087481193b4817987cb8b6696506d2186'))){
    $sha=[Security.Cryptography.SHA256]::Create()
    $stream=[IO.File]::OpenRead((Join-Path $root $pair[0]))
    try { $digest=[BitConverter]::ToString($sha.ComputeHash($stream)).Replace("-","") } finally { $stream.Dispose(); $sha.Dispose() }
    if($digest -ne $pair[1]){throw 'GPU 3.3 engine verification failed.'}
  }
  $exe=Join-Path $root 'XtalRefine.exe'
  $v=& $exe --version
  if($LASTEXITCODE -ne 0 -or $v -ne 'XtalRefine 0.14.0-beta.1+gpu.3.3.5'){throw 'Engine version mismatch.'}
  & $exe --verify-package
  if($LASTEXITCODE -ne 0){throw 'Engine verification failed.'}
 }
 & "$PSScriptRoot\install_olex2.ps1" -Olex2Directory $path -Uninstall:$Remove
 exit 0
} catch {Write-Output $_.Exception.Message; exit 1}
