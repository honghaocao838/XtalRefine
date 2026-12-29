param([string]$Root,[ValidateSet('Check','Download','Commit')][string]$Action,[int]$Plugin=1)
$env:PSModulePath="$PSHOME\Modules"
$ErrorActionPreference='Stop'
. "$PSScriptRoot\rebuild.ps1"
$stage="$PSScriptRoot\ready"
$log="$env:TEMP\XtalRefine-GPU.log"
$oldHash='092df2bc267e7d0e5b32aa789ad1ea470ddbd42e1f6922c07abc1ebd464c7625'
function Digest($f){
 $sha=[Security.Cryptography.SHA256]::Create()
 $stream=[IO.File]::OpenRead($f)
 try {return [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','').ToLowerInvariant()}
 finally {$stream.Dispose();$sha.Dispose()}
}
function Verify($dir,$expected){
 if((Digest "$dir\SHA256SUMS") -ne $expected){throw 'Unknown package manifest. Select the Windows x64 release.'}
 foreach($line in [IO.File]::ReadAllLines("$dir\SHA256SUMS")){
  $rel=$line.Substring(66)
  if((Digest "$dir\$rel") -ne $line.Substring(0,64)){throw "File check failed: $rel"}
 }
}
function UpgradeFiles($dir,$id){
 if($id -eq $manifestHash){return}
 $offset=if($id -eq $hash104){1299980}elseif($id -eq $hash103){1300000}elseif($id -eq $hash33){$from33}elseif($id -eq $oldHash){$from}elseif($id -eq $short335){1300000}elseif($id -eq $long335){$from335}else{$from331}
 $dll="$dir\app\XtalRefine.dll"
 $data=[IO.File]::ReadAllBytes($dll)
 $f=[IO.File]::Create($dll)
 try{
  $a=[IO.File]::ReadAllBytes("$PSScriptRoot\prefix.bin")
  $b=[IO.File]::ReadAllBytes("$PSScriptRoot\suffix.bin")
  $f.Write($a,0,$a.Length);$f.Write($data,$offset,$count);$f.Write($b,0,$b.Length)
 }finally{$f.Dispose()}
 [IO.File]::Copy("$PSScriptRoot\bridge\LICENSE.txt","$dir\LICENSE.txt",$true)
 foreach($rel in 'README.md','SHA256SUMS'){[IO.File]::Copy("$PSScriptRoot\$rel","$dir\$rel",$true)}
}
function Stage {
 if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}
 if(Test-Path -LiteralPath "$Root\XtalRefine.exe"){
  $id=Digest "$Root\SHA256SUMS"
  if($id -notin @($hash104,$hash103,$oldHash,$short335,$long335,$hash334,$hash333,$hash332,$hash332preview,$hash331,$hash33,$manifestHash)){throw 'Select a supported 1.0.3, 1.0.4, 3.1, 3.2 or 3.3 package.'}
  Verify $Root $id
  foreach($line in [IO.File]::ReadAllLines("$Root\SHA256SUMS")){
   $rel=$line.Substring(66)
   $dest="$stage\$rel"
   [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dest))
   [IO.File]::Copy("$Root\$rel",$dest)
  }
  [IO.File]::Copy("$Root\SHA256SUMS","$stage\SHA256SUMS")
  UpgradeFiles $stage $id
 }else{
  if(Test-Path -LiteralPath $Root){throw 'Select a new installation directory.'}
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  [IO.Compression.ZipFile]::ExtractToDirectory("$PSScriptRoot\engine.zip",$stage)
  Verify $stage $hash33
  UpgradeFiles $stage $hash33
 }
 Verify $stage $manifestHash
}
function RunEngine($option){
 $start=New-Object Diagnostics.ProcessStartInfo
 $start.FileName="$stage\XtalRefine.exe"
 $start.Arguments=if($option -eq '--gpu-check'){'--doctor'}else{$option}
 $start.WorkingDirectory=$stage
 $start.UseShellExecute=$false
 $start.CreateNoWindow=$true
 $start.RedirectStandardOutput=$true
 $start.StandardOutputEncoding=[Text.Encoding]::UTF8
 $start.StandardErrorEncoding=[Text.Encoding]::UTF8
 $start.RedirectStandardError=$true
 $start.EnvironmentVariables.Remove('XTR_INSTALL_CUBLAS_ROOT')
 if($option -eq '--install-cublas'){
  $start.EnvironmentVariables['XTR_INSTALL_CUBLAS_ROOT']=$env:XTR_SETUP_PARENT
 }elseif($env:XTR_SETUP_BIN){
  $start.EnvironmentVariables['XTR_CUDA_BIN']=$env:XTR_SETUP_BIN
  Add-Content -LiteralPath $log -Value ("Selected cuBLAS folder: "+$env:XTR_SETUP_BIN) -Encoding UTF8
 }elseif(!$env:XTR_CUDA_BIN -and (Test-Path -LiteralPath "$Root\cuda\cublas64_12.dll")){$start.EnvironmentVariables['XTR_CUDA_BIN']="$Root\cuda"}
 $p=[Diagnostics.Process]::Start($start)
 $out=$p.StandardOutput.ReadToEndAsync()
 $err=$p.StandardError.ReadToEndAsync()
 $p.WaitForExit()
 $text=$out.Result+$err.Result
 Add-Content -LiteralPath $log -Value $text -Encoding UTF8
 if($p.ExitCode -ne 0){
  if($option -eq '--gpu-check' -and $text -match 'cuBLAS 12 x64 is required'){
   if($env:XTR_CUDA_BIN){Write-Output 'Check XTR_CUDA_BIN. The specified folder overrides downloaded libraries.';exit 15}
   Write-Output 'cuBLAS 12';exit 12
  }
  if($option -eq '--install-cublas'){exit 13}
  Write-Output $text;exit 14
 }
 if($option -eq '--gpu-check'){
  if($text -notmatch 'XTR_MATH=(fp64|ozaki7) '){throw 'Unknown GPU mode.'}
  $mode=$Matches[1]
  if($text -notmatch 'P=1025 '){throw 'GPU arithmetic test incomplete.'}
  if($mode -eq 'fp64' -and $text -match '(?im)^cuBLAS: (.+?cublas64_12\.dll)\s*$'){
   $env:XTR_SETUP_BIN=[IO.Path]::GetDirectoryName($Matches[1])
  }
  if($env:XTR_SETUP_BIN -and $mode -eq 'fp64'){
   [IO.File]::WriteAllText("$PSScriptRoot\tested.txt",$env:XTR_SETUP_BIN,[Text.Encoding]::UTF8)
  }
  Write-Output $mode
 }
}
try {
 if($Action -ne 'Commit'){[IO.File]::Delete("$PSScriptRoot\tested.txt")}
 if($Action -eq 'Check'){
  Set-Content -LiteralPath $log -Value 'XtalRefine GPU 1.0.5' -Encoding UTF8
  Stage
  RunEngine '--gpu-check'
 }elseif($Action -eq 'Download'){
  Verify $stage $manifestHash
  if(!$env:XTR_SETUP_PARENT){throw 'Missing download destination.'}
  RunEngine '--install-cublas'
  $env:XTR_SETUP_BIN=Join-Path $env:XTR_SETUP_PARENT 'cublas-12.8.4.1' 
  RunEngine '--gpu-check'
 }else{
  Verify $stage $manifestHash
  if($Plugin -and (Get-Process olex2 -ErrorAction SilentlyContinue)){throw 'Close Olex2 before installing.'}
  if(Test-Path -LiteralPath "$Root\XtalRefine.exe"){
   $id=Digest "$Root\SHA256SUMS"
   if($id -eq $manifestHash){Verify $Root $manifestHash;exit 0}
   if($id -notin @($hash104,$hash103,$oldHash,$short335,$long335,$hash334,$hash333,$hash332,$hash332preview,$hash331,$hash33)){throw "Installation changed during setup."}
   Verify $Root $id
   $changed=@()
   $tag=[Guid]::NewGuid().ToString('N')
   try{
    foreach($rel in @('app\XtalRefine.dll','LICENSE.txt','README.md','SHA256SUMS')){
     $file="$Root\$rel"
     [IO.File]::Copy("$stage\$rel","$file.$tag.new")
     [IO.File]::Replace("$file.$tag.new",$file,"$file.$tag.bak")
     $changed+=$file
    }
    Verify $Root $manifestHash
   }catch{
    foreach($file in $changed){[IO.File]::Replace("$file.$tag.bak",$file,$null)}
    throw
   }finally{
    foreach($rel in @('app\XtalRefine.dll','LICENSE.txt','README.md','SHA256SUMS')){[IO.File]::Delete("$Root\$rel.$tag.new")}
   }
   foreach($file in $changed){[IO.File]::Delete("$file.$tag.bak")}
  }else{
   if(Test-Path -LiteralPath $Root){throw 'Destination in use.'}
   $temp="$Root.xtr-"+[Guid]::NewGuid().ToString('N')
   try{
    Copy-Item -LiteralPath $stage -Destination $temp -Recurse
    Verify $temp $manifestHash
    [IO.Directory]::Move($temp,$Root)
   }finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Recurse -Force}}
  }
 }
 exit 0
}catch{
 Add-Content -LiteralPath $log -Value $_.Exception.ToString() -Encoding UTF8
 Write-Output $_.Exception.Message
 exit 16
}
