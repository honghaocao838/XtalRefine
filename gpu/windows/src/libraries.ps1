function IsPythonEnv($p){
 return ([IO.Directory]::Exists("$p\conda-meta") -or [IO.File]::Exists("$p\pyvenv.cfg") -or [IO.File]::Exists("$p\python.exe"))
}
function HasPair($p){
 return ([IO.File]::Exists("$p\cublas64_12.dll") -and [IO.File]::Exists("$p\cublasLt64_12.dll"))
}
function SelectRuntime($path){
 if(!(HasPair $path)){
  [void][Windows.Forms.MessageBox]::Show($form,(L '请选择同时含有 cublas64_12.dll 和 cublasLt64_12.dll 的目录。' 'Choose the folder containing both cublas64_12.dll and cublasLt64_12.dll.'),'cuBLAS 12')
  return
 }
 $script:library=$path
 StartCheck
}
function DialogWindow($caption){
 $win=New-Object Windows.Forms.Form
 $win.StartPosition='CenterParent';$win.Text=$caption
 $win.FormBorderStyle='FixedDialog';$win.MinimizeBox=$false;$win.MaximizeBox=$false
 $win.ShowIcon=$false;$win.ShowInTaskbar=$false;$win.BackColor=C $white
 $win.ClientSize=New-Object Drawing.Size((D 656),(D 390))
 return $win
}
function ChooseResult{
 $win=DialogWindow (L '选择本机运行库' 'Select a local runtime')
 $label=L '找到的 cuBLAS 12 目录' 'Detected cuBLAS 12 folders'
 $null=Box Label $win 24 16 605 38 ($label+'    '+$script:matchesFound.Count) 14 $ink $true
 $null=Box Label $win 25 58 608 45 (L '以下目录包含两份所需的 DLL。选择可信的目录后，安装程序会在 GPU 上测试这组文件。' 'Both required DLLs were found. Choose a trusted folder to test the pair on your GPU.') 9.5 $muted
 $list=Box ListBox $win 26 113 604 133
 $list.IntegralHeight=$false;$list.HorizontalScrollbar=$true
 foreach($lib in $script:matchesFound){[void]$list.Items.Add($lib)}
 $chosen=Box Label $win 26 253 604 57 '' 9 $muted
 $list.Add_SelectedIndexChanged({$chosen.Text=[string]$list.SelectedItem})
 $test=Box Button $win 444 323 186 42 (L '使用并测试' 'Test this folder') 10 $white $true
 $test.BackColor=C $teal
 $test.Add_Click({if($list.SelectedItem){$win.Tag=[string]$list.SelectedItem;$win.DialogResult='OK'}})
 $leave=Box Button $win 327 323 100 42 (L '取消' 'Cancel') 10 $muted
 $leave.DialogResult='Cancel';$win.CancelButton=$leave
 if($list.Items.Count){$list.SelectedIndex=0}
 if($win.ShowDialog($form) -eq 'OK'){SelectRuntime $win.Tag}
 $win.Dispose()
}
function ChooseDestination{
 $win=DialogWindow (L '下载 cuBLAS' 'Download cuBLAS')
 $null=Box Label $win 24 16 609 39 'NVIDIA cuBLAS 12.8.4.1    ·    568 MB' 14 $ink $true
 $null=Box Label $win 25 58 608 49 (L '从 PyPI 下载 cuBLAS 和 cuBLASLt。可选择 Conda 或 Python 环境，文件放在独立子目录，不修改环境中的 Python 包。' 'Download cuBLAS and cuBLASLt from PyPI. Choose a Conda or Python environment to use a separate subfolder without changing Python packages.') 9.5 $muted
 $dest=Box ComboBox $win 26 123 451 35
 $dest.DropDownStyle='DropDownList'
 $dest.DropDownWidth=D 590
 [void]$dest.Items.Add((L '当前用户（默认）' 'Current user (default)'))
 foreach($p in $script:knownEnvs){if($p){[void]$dest.Items.Add($p)}}
 $browse=Box Button $win 488 118 142 35 (L '选择环境…' 'Browse…') 9.5 $teal
 $where=Box Panel $win 26 171 604 85
 $where.BackColor=C $light
 $null=Box Label $where 12 3 574 25 (L '保存位置' 'Destination') 9 $teal $true
 $target=Box Label $where 12 28 574 53 '' 9 $ink
 $dest.Add_SelectedIndexChanged({
  $win.Tag=if($dest.SelectedIndex -eq 0){"$env:LOCALAPPDATA\XtalRefine\GPU-V3"}else{Join-Path ([string]$dest.SelectedItem) 'XtalRefine'}
  $target.Text=Join-Path $win.Tag 'cublas-12.8.4.1'
 })
 $dest.SelectedIndex=0
 $browse.Add_Click({
  $d=New-Object Windows.Forms.FolderBrowserDialog
  $d.Description=L '选择环境根目录，例如包含 conda-meta 或 pyvenv.cfg 的目录。' 'Choose the environment root containing conda-meta or pyvenv.cfg.'
  $d.ShowNewFolderButton=$false
  if($d.ShowDialog($win) -eq 'OK'){
   $p=$d.SelectedPath
   if(!(IsPythonEnv $p)){
    [void][Windows.Forms.MessageBox]::Show($win,(L '未识别为 Python 环境，请选择环境根目录。' 'Choose the root folder of a Python environment.'),'XtalRefine')
   }else{
    if(!$dest.Items.Contains($p)){[void]$dest.Items.Add($p)}
    $dest.SelectedItem=$p
   }
  }
  $d.Dispose()
 })
 $null=Box Label $win 26 263 604 46 (L '请先阅读 NVIDIA 许可条款。下载后会校验 SHA-256 并复测 GPU。' 'Review the NVIDIA terms first. Setup checks the SHA-256 and retests the GPU.') 9 $muted
 $legal=Box Button $win 26 323 165 42 (L 'NVIDIA 许可条款' 'NVIDIA terms') 9 $teal
 $legal.Add_Click({Start-Process 'https://docs.nvidia.com/cuda/eula/index.html'})
 $leave=Box Button $win 327 323 100 42 (L '取消' 'Cancel') 10 $muted
 $leave.DialogResult='Cancel';$win.CancelButton=$leave
 $download=Box Button $win 444 323 186 42 (L '确认下载' 'Confirm download') 10 $white $true
 $download.BackColor=C $teal
 $download.DialogResult='OK'
 $ok=$win.ShowDialog($form) -eq 'OK'
 if($ok){$script:parentDir=[string]$win.Tag}
 $win.Dispose()
 return $ok
}
function ShowLibraryButtons($visible){
 $scan.Visible=$visible;$manual.Visible=$visible
}
function FindLibraries{
 $script:nextAction=''
 $state.Text=L '正在查找本机运行库…' 'Looking for local libraries…'
 $state.ForeColor=C $teal
 $note.Text=L '检查 CUDA、Conda、Python 和 PyTorch 常用目录。只列出路径，不加载 DLL。' 'Checking common CUDA, Conda, Python and PyTorch locations. No DLLs are loaded during the search.'
 ShowLibraryButtons $false
 $retry.Visible=$false
 BeginTask 'Scan';Busy $true
}
