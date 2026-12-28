# Read the same target table that ships with the engine.
$script:targets=@{}
$script:gpuRows=@(foreach($line in [IO.File]::ReadAllLines("$PSScriptRoot\README.md")){
 if($line -match '^\|\s*([^|]+)\|\s*([^|]+)\|\s*sm_(\d+)\s*\|\s*([^|]+)\|$'){
  $item=[pscustomobject]@{Card=$Matches[1].Trim();Arch=$Matches[2].Trim();SM=$Matches[3];Mode=$Matches[4].Trim()}
  $script:targets[$item.SM]=$item
  $item
 }
})
$script:activeSM=''
function DescribeDevice([string]$raw,[int]$probeCode){
 $script:activeSM=''
 $intro.Text=L '需要兼容的 NVIDIA 显卡。安装前会运行 GPU 计算测试。' 'A compatible NVIDIA GPU is required. Setup tests GPU arithmetic before installation.'
 if($raw -notmatch 'Selected CUDA GPU #\d+ ([^\r\n]+?) \(sm_(\d+)\)'){return}
 $name=$Matches[1].Trim() -replace '^NVIDIA (GeForce )?',''
 $script:activeSM=$Matches[2]
 $row=$script:targets[$script:activeSM]
 if(!$row){return}
 $arch=$row.Arch
 $sm='sm_'+$row.SM
 if([int]$row.SM -lt 80){
  $intro.Text=L "${name}（$arch 架构，$sm）不支持 Ozaki-7，回退到 GPU FP64。" "$name uses $arch ($sm). This build uses GPU FP64 because Ozaki-7 requires sm_80 or newer."
 }elseif($env:XTR_MATH -eq 'fp64'){
  $intro.Text=L "$name 采用 $arch 架构（$sm）。XTR_MATH 已指定 GPU FP64。" "$name uses $arch ($sm). XTR_MATH selects GPU FP64."
 }elseif($probeCode -eq 10){
  $intro.Text=L "$name 采用 $arch 架构（$sm）。每个线程块可用的共享内存不足 84 KiB，回退到 GPU FP64。" "$name uses $arch ($sm). Shared memory is below 84 KiB per block, so the engine uses GPU FP64."
 }elseif($probeCode -eq 0){
  $intro.Text=L "$name 采用 $arch 架构（$sm），支持本版的 Ozaki-7。" "$name uses $arch ($sm) and supports Ozaki-7 in this build."
 }
}
function ShowGpuGuide{
 $win=DialogWindow (L '显卡支持与 cuBLAS' 'GPU support and cuBLAS')
 $win.ClientSize=New-Object Drawing.Size((D 736),(D 566))
 $null=Box Label $win 24 11 688 36 (L '显卡与计算模式' 'GPU architectures and modes') 15 $ink $true
 $null=Box Label $win 25 48 686 32 (L '下表列出已编译的 CUDA 内核。浅绿色标出本机显卡对应的架构，能否使用以实测为准。' 'Compiled CUDA targets are listed below. The detected architecture is highlighted. Run the GPU test to confirm support.') 9 $muted
 $columns=@(0,258,423,555,686)
 for($i=0;$i -le $script:gpuRows.Count;$i++){
  $band=Box Panel $win 25 (87+25*$i) 686 25
  $color=$ink
  $mark=$false
  if(!$i){
   $vals=@((L '代表显卡' 'Example GPUs'),(L '核心架构' 'Architecture'),(L '编译目标' 'CUDA target'),(L '默认模式' 'Default mode'))
   $band.BackColor=C $navy;$color=$white
  }else{
   $r=$script:gpuRows[$i-1]
   $vals=@($r.Card,$r.Arch,('sm_'+$r.SM),$r.Mode)
   $mark=$r.SM -eq $script:activeSM
   $band.BackColor=if($mark){C '#D7F2EB'}elseif($i%2){C $light}else{C $white}
   if($mark){$color=$teal}
  }
  for($k=0;$k -lt 4;$k++){
   $null=Box Label $band ($columns[$k]+8) 0 ($columns[$k+1]-$columns[$k]-10) 25 $vals[$k] 9 $color ($mark -or !$i)
  }
 }
 $null=Box Label $win 25 392 686 42 (L 'Ozaki-7 需要 sm_80 或更高的已编译目标，且每个线程块可申请至少 84 KiB 共享内存。条件不足时使用原生 GPU FP64。' 'Ozaki-7 requires a listed target of sm_80 or newer and at least 84 KiB of opt-in shared memory per block. Other supported GPUs use native FP64.') 9 $muted
 $null=Box Label $win 25 437 686 26 (L '什么是 cuBLAS？' 'What is cuBLAS?') 10 $teal $true
 $null=Box Label $win 25 464 686 46 (L 'cuBLAS 是 NVIDIA 的 GPU 线性代数库。XtalRefine 用它进行双精度矩阵计算。配套的 cuBLASLt 用于矩阵乘法。已有可用库时无需下载。' 'cuBLAS is the NVIDIA GPU linear algebra library. XtalRefine uses it for double-precision matrix operations. cuBLASLt handles matrix multiplication. You can reuse an existing installation.') 9.5 $ink
 $docs=Box Button $win 25 518 172 34 (L 'NVIDIA 官方文档' 'NVIDIA documentation') 9 $teal
 $docs.Add_Click({Start-Process 'https://docs.nvidia.com/cuda/cublas/index.html'})
 $close=Box Button $win 590 518 121 34 (L '关闭' 'Close') 9.5 $white $true
 $close.BackColor=C $teal;$close.DialogResult='OK';$win.CancelButton=$close
 [void]$win.ShowDialog($form)
 $win.Dispose()
}
