param([string]$OutputFile)
# Bounded, read-only discovery. Never invoke an environment's Python or load candidate DLLs.
$ErrorActionPreference='SilentlyContinue'
$env:PSModulePath="$PSHOME\Modules"
$roots=New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
$dirs=New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
$envs=New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
$local=@([IO.DriveInfo]::GetDrives() | Where-Object DriveType -eq Fixed | ForEach-Object {$_.Name.Substring(0,2)})
function LocalPath($p){$p -and $p -match '^[a-zA-Z]:[\\/]' -and $p.Substring(0,2) -in $local}
function AddLib($p){
 if(!(LocalPath $p)){return}
 if([IO.File]::Exists("$p\cublas64_12.dll") -and [IO.File]::Exists("$p\cublasLt64_12.dll")){
  [void]$dirs.Add([IO.Path]::GetFullPath($p).TrimEnd('\'))
 }
}
function Prefix($p){
 if(!(LocalPath $p)){return}
 $p=[IO.Path]::GetFullPath($p).TrimEnd('\')
 if(!$roots.Add($p) -or ![IO.Directory]::Exists($p)){return}
 if([IO.Directory]::Exists("$p\conda-meta") -or [IO.File]::Exists("$p\pyvenv.cfg") -or [IO.File]::Exists("$p\python.exe")){[void]$envs.Add($p)}
 foreach($sub in @('XtalRefine\cublas-12.8.4.1','Library\bin','Lib\site-packages\torch\lib','Lib\site-packages\nvidia\cublas\bin','site-packages\torch\lib','site-packages\nvidia\cublas\bin','bin')){AddLib "$p\$sub"}
}
function Children($p,$pattern){
 if((LocalPath $p) -and [IO.Directory]::Exists($p)){
  Get-ChildItem -LiteralPath $p -Directory -Filter $pattern | Select-Object -First 150 | ForEach-Object {Prefix $_.FullName}
 }
}
foreach($d in @($env:XTR_CUDA_BIN,"$env:LOCALAPPDATA\XtalRefine\GPU-V3\cublas-12.8.4.1")+($env:PATH -split ';')){AddLib $d}
foreach($p in @($env:CONDA_PREFIX,$env:VIRTUAL_ENV,$env:CUDA_PATH)){Prefix $p}
Get-ChildItem Env:CUDA_PATH_V* | ForEach-Object {Prefix $_.Value}
Get-Content -LiteralPath "$env:USERPROFILE\.conda\environments.txt" -TotalCount 200 | ForEach-Object {Prefix $_.Trim()}
foreach($k in 'HKCU:\Software\Python\PythonCore','HKLM:\Software\Python\PythonCore'){
 Get-ChildItem $k | ForEach-Object {Prefix (Get-Item "$($_.PSPath)\InstallPath").GetValue('')}
}
foreach($p in @($env:USERPROFILE,$env:ProgramData,$env:LOCALAPPDATA,"$env:LOCALAPPDATA\Programs",$env:ProgramFiles)+$local){
 foreach($n in 'anaconda3','miniconda3','miniforge3','mambaforge','anaconda\anaconda3','conda'){
  Prefix "$p\$n"
  Children "$p\$n\envs" '*'
 }
}
Children "$env:ProgramFiles\NVIDIA GPU Computing Toolkit\CUDA" 'v12*'
Children "$env:APPDATA\Python" 'Python*'
Children "$env:LOCALAPPDATA\Programs\Python" 'Python*'
Children "$env:USERPROFILE\.conda\envs" '*'
Children "$env:USERPROFILE\.virtualenvs" '*'
$data=@{Libraries=@($dirs|Sort-Object);Environments=@($envs|Sort-Object)}
[IO.File]::WriteAllText($OutputFile,($data|ConvertTo-Json -Compress),[Text.Encoding]::UTF8)
