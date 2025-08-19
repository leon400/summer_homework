# run_ansible_lint.ps1

# --- 1. GUIでディレクトリを選択 ---
Add-Type -AssemblyName System.Windows.Forms

# 設定ファイルのパスを定義
$settingsFile = "$($PSScriptRoot)\last_selected_dir.txt"
$initialDirectory = ""

# 前回選択したディレクトリを読み込む
if (Test-Path $settingsFile) {
    $initialDirectory = Get-Content -Path $settingsFile
}

$folderBrowser = New-Object System.Windows.Forms.FolderBrowserDialog
$folderBrowser.Description = "Ansible Playbookの作業ディレクトリを選択してください"
$folderBrowser.SelectedPath = $initialDirectory

if ($folderBrowser.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
    $selectedPath = $folderBrowser.SelectedPath
    
    # 新しいパスを保存
    $selectedPath | Set-Content -Path $settingsFile
} else {
    Write-Host "ディレクトリが選択されませんでした。スクリプトを終了します。"
    exit
}

$wslPath = $selectedPath.Replace("C:", "/mnt/c").Replace("\", "/")
Write-Host "選択されたディレクトリ: $wslPath"

# --- 2. Ansible-lintの実行 (teeを使用) ---
$logFileName = "ansible_lint_$(Get-Date -f yyyyMMdd_HHmmss).log"
$logFilePath = "$wslPath/$logFileName"

Write-Host "Ansible-lintを実行しています..."
Write-Host "ログファイルは $logFilePath に出力されます。"

wsl.exe --cd "$wslPath" -d OracleLinux_8_10 /bin/bash -c "ansible-lint -p -t yaml vars group_vars host_vars 2>/dev/null | tee >(sed 's/\x1b\[[0-9;]*m//g' > '$logFilePath')"

Write-Host "--- 実行が完了しました ---"

# --- 3. ユーザーがキーを押すまで待機 ---
Write-Host "任意のキーを押すとウィンドウが閉じます..."
$null = Read-Host