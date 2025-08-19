```mermaid
sequenceDiagram
    actor ユーザー
    participant Windowsデスクトップ
    participant WSL2
    participant OracleLinux
    participant ansible-lint
    participant ansible-playbookディレクトリ

    ユーザー->>Windowsデスクトップ: `ansible-lint`ショートカットを実行
    Windowsデスクトップ->>WSL2: Linux環境でのコマンド実行を要求
    WSL2->>OracleLinux: `ansible-lint`コマンドを起動
    OracleLinux->>ansible-lint: `ansible-lint`プロセス開始
    ansible-lint->>OracleLinux: `ansible-playbook`ファイルを検索
    OracleLinux->>ansible-playbookディレクトリ: ファイル読み取り
    ansible-playbookディレクトリ-->>ansible-lint: ファイルを渡す
    ansible-lint->>ユーザー: Linterの結果を出力
```
