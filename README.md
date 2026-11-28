# Linux PC Setup Package

Linux の IT エンジニア向けに、**APT (Debian/Ubuntu)、DNF (Fedora)、pacman (Arch)** の公式に設定されたリポジトリからツールを導入するセットアップです。追加の第三者リポジトリや外部のインストールスクリプトは登録・実行しません。

## Quick start

```bash
git clone https://github.com/codetea-ping999/pc-setup-package-linux.git
cd pc-setup-package-linux

# 予定を確認（変更は行わない）
./install.sh --dry-run base dev

# 基本＋開発ツールを導入
./install.sh base dev

# 全プロファイルを導入（対話を省く場合のみ --yes）
./install.sh --yes all

# 別のマネージャーの計画も確認可能（実行はしない）
./install.sh --manager pacman --dry-run all
```

## Profiles

| Profile | 用途 | 例 |
| --- | --- | --- |
| `base` (default) | 基本 CLI | Git, curl, wget, jq, ripgrep, fd, unzip |
| `dev` | 開発 | Python, pip/pipx, Node.js, C/C++ tools, Git LFS |
| `cloud` | クラウド自動化 | AWS CLI, Ansible (ディストリビューションにより異なる) |
| `security` | 防御・管理 | Nmap, GnuPG, KeePassXC |
| `ai` | Python AI 開発基盤 | Python パッケージ環境・pipx（Arch では Ollama も） |

APT は `fd` が `fdfind` という名前で起動する場合があります。Linux の `ai` は **Ollama を全環境に導入するわけではありません**。Ubuntu/Debian/Fedora では、サポートされた公式導入方法を個別に確認してください。CUDA/ROCm、Docker Engine、GPU ドライバー、WSL の構成は対象外です。

## Options

- `--dry-run`: 変更なしでインストール予定を表示
- `--yes`: 各パッケージ管理ツールの確認に自動で同意（明示した場合だけ）
- `--manager apt|dnf|pacman`: 使用するパッケージ管理ツールを指定。省略時は利用可能なものを自動検出
- `base dev cloud security ai` または `all`: 対象プロファイル。省略時は `base` のみ

`packages/<manager>/<profile>.txt` にパッケージ名を1行に1つ書き、マニフェストを編集できます。重複は省略されます。

## Safety / limitations

- 実インストール時のみ、root でない場合は `sudo` を使用します。APT はパッケージ一覧を更新してからインストールします。
- 使用するリポジトリは事前に OS に設定済みのものだけです。削除、`autoremove`、OS 全体の更新、外部スクリプトの実行は行いません。
- 利用できるパッケージやバージョンはディストリビューションのリリース・リポジトリ設定によって異なります。1つでも取得に失敗した場合、パッケージ管理ツールのエラーを表示して停止します。
- セキュリティ関連ツールは自身が管理する環境や許可された対象にのみ使用してください。

GitHub Actions で Bash 構文と3種類すべてのマニフェストのドライランを検証します。実インストールはしません。
