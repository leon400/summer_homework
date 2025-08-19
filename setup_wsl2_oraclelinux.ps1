# -----------------------------------------------------------------------------
# スクリプトの実行要件:
# - このスクリプトは管理者権限で実行する必要があります。
# - スクリプトと同じディレクトリに requirements.txt が必要です。
# -----------------------------------------------------------------------------

# =============================================================================
# グローバル変数とログ設定
# =============================================================================
$global:LogFile = "$(Get-Date -Format 'yyyyMMdd_HHmmss')_setup_wsl2_oraclelinux.log"

# =============================================================================
# 関数定義
# =============================================================================

function Write-Log {
    param(
        [string]$Message,
        [string]$Type = "INFO"
    )
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "[$timestamp] [$Type] $Message"
    Add-Content -Path $global:LogFile -Value $logEntry -Encoding UTF8    

    switch ($Type) {
        "INFO" { Write-Host "$Message" -ForegroundColor Yellow }
        "SUCCESS" { Write-Host "成功: $Message" -ForegroundColor Green }
        "ERROR" { Write-Host "エラー: $Message" -ForegroundColor Red }
        "COMMAND" { Write-Host "> $Message" -ForegroundColor Gray }
        default { Write-Host "$Message" }
    }
}

# =============================================================================
# メイン処理
# =============================================================================

Write-Log "----------------------------------------------------------------------" "INFO"
Write-Log "WSL2およびOracle Linuxのセットアップ補助スクリプトを開始します。" "INFO"
Write-Log "ログファイルは `$global:LogFile` に出力されます。" "INFO"
Write-Log "----------------------------------------------------------------------" "INFO"

# スクリプトが管理者権限で実行されているかを確認
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Log "このスクリプトは管理者権限で実行する必要があります。右クリックして「管理者として実行」を選択してください。" "ERROR"
    Start-Sleep -Seconds 10
    exit
}

Write-Log "このスクリプトは、WSL2および`ansible-lint`の実行環境を構築します。" "INFO"
Write-Log "以下のステップを実行します:" "INFO"
Write-Log "1. WSL2に必要なWindows機能の有効化と最新化" "INFO"
Write-Log "   ※ このステップで再起動が求められた場合は、手動で再起動後にスクリプトを再実行してください。" "INFO"
Write-Log "2. Oracle Linuxのインストールと初期設定" "INFO"
Write-Log "   ※ 新しいウィンドウが起動したら、セキュリティのため**Linux環境のユーザー名とパスワードを手動で設定**します。設定後は必ず`exit`と入力してウィンドウを閉じてください。" "INFO"
Write-Log "3. Python 3.9、pip、Git、およびAnsible関連モジュールのインストールとpipの最新化" "INFO"
Write-Log "4. デスクトップへの`ansible-lint`ショートカットの作成" "INFO"

$userConsent = Read-Host "続行しますか？ (Y/N)"
if ($userConsent -ne 'Y' -and $userConsent -ne 'y') {
    Write-Log "ユーザーにより中断されました。スクリプトを終了します。" "INFO"
    exit
}

# 現在のプロセスにのみ実行ポリシーを一時的に変更
Write-Log "PowerShellの実行ポリシーを一時的に変更します..." "INFO"
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force

# WSL2の動作に必要なWindows機能を有効化
Write-Log "WSL2のWindows機能を有効化します..." "INFO"
$rebootRequired = $false
$featuresToEnable = @("Microsoft-Windows-Subsystem-Linux", "VirtualMachinePlatform")

foreach ($feature in $featuresToEnable) {
    Write-Log " - $feature を有効化中..." "INFO"
    try {
        $cmd = "Enable-WindowsOptionalFeature -Online -FeatureName $feature -NoRestart"
        Write-Log $cmd "COMMAND"
        $result = Enable-WindowsOptionalFeature -Online -FeatureName $feature -NoRestart -ErrorAction Stop
        
        # RestartNeededプロパティをチェックして、再起動が必要か判断
        if ($result.RestartNeeded) {
            $rebootRequired = $true
            Write-Log "Windows機能 '$feature' の有効化に成功しました。再起動が必要です。" "SUCCESS"
        }
        else {
            Write-Log "Windows機能 '$feature' は既に有効化されているか、有効化に再起動は不要です。" "INFO"
        }
    }
    catch {
        # エラーが発生した場合、既に有効化されている可能性があるため警告として扱う
        Write-Log "Windows機能 '$feature' は既に有効化されているか、有効化に失敗しました。次のステップに進みます。" "INFO"
    }
}

# 再起動が必要な場合、ユーザーに再起動を促して終了
if ($rebootRequired) {
    Write-Log "Windows機能の有効化には再起動が必要です。手動で再起動し、再度このスクリプトを実行してください。" "INFO"
    Start-Sleep -Seconds 10
    exit
}

# Oracle Linuxディストリビューションをインストール
Write-Log "Oracle Linuxディストリビューションのインストールを開始します..." "INFO"
$distroName = "OracleLinux_8_10"
$cmd = "wsl.exe --list --quiet"
Write-Log $cmd "COMMAND"
$installedDistros = wsl.exe --list --quiet

if ($installedDistros -contains $distroName) {
    Write-Log "$distroName はすでにインストールされています。次のステップに進みます。" "INFO"
}
else {
    # WSL2を最新版に更新する
    Write-Log "WSL2を最新版に更新します..." "INFO"
    try {
        $cmd = "wsl.exe --update"
        Write-Log $cmd "COMMAND"
        Start-Process -FilePath wsl.exe -ArgumentList "--update" -Wait
        Write-Log "WSL2の更新が完了しました。" "SUCCESS"
    }
    catch {
        Write-Log "WSL2の更新に失敗しました。`wsl --update`コマンドを手動で実行してみてください。" "ERROR"
        exit
    }

    Write-Log "アカウントとパスワード設定のためのウィンドウが起動します。設定完了までお待ちください。" "INFO"
    try {
        $cmd = "wsl.exe --install -d $distroName"
        Write-Log $cmd "COMMAND"
        Start-Process -FilePath wsl.exe -ArgumentList "--install -d $distroName" -Wait
        Write-Log "$distroName のインストールが完了しました。" "SUCCESS"
    }
    catch {
        Write-Log "$distroName のインストールに失敗しました。`wsl --install -d $distroName`コマンドを手動で実行してみてください。" "ERROR"
        exit
    }
}

# WSL内のLinux環境のセットアップ
Write-Log "WSL内のLinux環境のセットアップを開始します..." "INFO"

# python39とgitをインストール
Write-Log "python39とgitをインストールします..." "INFO"
try {
    $cmd = "wsl.exe -d $distroName -u root -- dnf install -y python39 git"
    Write-Log $cmd "COMMAND"
    wsl.exe -d $distroName -u root -- dnf install -y python39 git
    # -ErrorAction Stop は削除
    Write-Log "python39とgitのインストールに成功しました。" "SUCCESS"
}
catch {
    Write-Log "python39とgitのインストールに失敗しました。Oracle Linux環境を確認してください。" "ERROR"
    exit
}

# pipを最新版に更新する
Write-Log "pipを最新版に更新します..." "INFO"
try {
    $cmd = "wsl.exe -d $distroName -u root -- python3.9 -m pip install --upgrade pip"
    Write-Log $cmd "COMMAND"
    wsl.exe -d $distroName -u root -- python3.9 -m pip install --upgrade pip
    Write-Log "pipの更新に成功しました。" "SUCCESS"
}
catch {
    Write-Log "pipの更新に失敗しました。`python3 -m pip install --upgrade pip`コマンドを再度実行してください。" "ERROR"
    exit
}

# requirements.txtの場所を取得し、WSLパスに変換
Write-Log "requirements.txtの存在を確認します..." "INFO"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$requirementsFile = Join-Path -Path $scriptDir -ChildPath "requirements.txt"

if (-not (Test-Path $requirementsFile)) {
    Write-Log "requirements.txtファイルが見つかりません。スクリプトと同じディレクトリに配置してください。" "ERROR"
    exit
}
$wslRequirementsPath = $requirementsFile.Replace('C:', '/mnt/c').Replace('\', '/').Replace('\\', '/')

# pip3でrequirements.txtをインストール
Write-Log "requirements.txtに記載されたモジュールをインストールします..." "INFO"
try {
    $cmd = "wsl.exe -d $distroName -u root -- pip3.9 install -r $wslRequirementsPath"
    Write-Log $cmd "COMMAND"
    wsl.exe -d $distroName -u root -- pip3.9 install -r $wslRequirementsPath
    # -ErrorAction Stopは削除
    Write-Log "pip3でのモジュールインストールに成功しました。" "SUCCESS"
}
catch {
    Write-Log "pip3でのモジュールインストールに失敗しました。requirements.txtの内容を確認してください。" "ERROR"
    exit
}

# ショートカット作成スクリプトの実行
Write-Log "Windowsからansible-lintを実行させるショートカットを作成します..." "INFO"
$shortcutScriptPath = Join-Path -Path $scriptDir -ChildPath "create_ansible_lint_shortcut.ps1"
if (Test-Path $shortcutScriptPath) {
    try {
        $cmd = "powershell.exe -ExecutionPolicy Bypass -File `"$shortcutScriptPath`""
        Write-Log $cmd "COMMAND"
        powershell.exe -ExecutionPolicy Bypass -File "$shortcutScriptPath"
        Write-Log "ショートカットの作成スクリプトを実行しました。" "SUCCESS"
    }
    catch {
        Write-Log "ショートカットの作成スクリプトの実行に失敗しました。`create_ansible_lint_shortcut.ps1` を手動で実行してください。" "ERROR"
    }
}
else {
    Write-Log "`create_ansible_lint_shortcut.ps1` が見つかりませんでした。ショートカットの作成はスキップします。" "INFO"
}

Write-Log "すべてのセットアップ補助ステップが完了しました。" "SUCCESS"
Write-Log "デスクトップに「ansible-lint実行」というショートカットが作成されてます。こちらから実行してください。" "INFO"
