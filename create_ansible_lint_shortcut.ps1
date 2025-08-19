# スクリプトのパスを取得
$scriptPath = Resolve-Path ".\run_ansible_lint.ps1"
if (-not $scriptPath) {
    Write-Host "エラー: run_ansible_lint.ps1 が見つかりません。同じディレクトリに置いてください。" -ForegroundColor Red
    exit
}

# ショートカットの保存先を設定
$shortcutPath = [System.IO.Path]::Combine([System.Environment]::GetFolderPath("Desktop"), "Ansible-lint実行.lnk")

# ショートカットのターゲットを設定
$target = "C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe"
$arguments = "-NoExit -Command `"`"$scriptPath`"; exit`""

Write-Host "ショートカットを作成しています: $shortcutPath"

try {
    # WScript.Shell オブジェクトを作成
    $shell = New-Object -ComObject WScript.Shell

    # ショートカットオブジェクトを作成
    $shortcut = $shell.CreateShortcut($shortcutPath)
    $shortcut.TargetPath = $target
    $shortcut.Arguments = $arguments
    $shortcut.IconLocation = $target
    $shortcut.Description = "WSLでansible-lintを実行します"

    # ショートカットを保存
    $shortcut.Save()

    Write-Host "ショートカットがデスクトップに正常に作成されました。" -ForegroundColor Green
}
catch {
    Write-Host "エラー: ショートカットの作成中に問題が発生しました。" -ForegroundColor Red
    Write-Host $_.Exception.Message
}