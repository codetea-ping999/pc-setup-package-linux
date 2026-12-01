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

# 用途別プリセットとパッケージ一覧
./install.sh --preset ai-lab --dry-run
./install.sh --preset fullstack
./install.sh --preset fullstack --list
```

## Profiles

| Profile | 用途 | 例 |
| --- | --- | --- |
| `base` (default) | 基本 CLI | Git, curl, wget, jq, ripgrep, fd, unzip |
| `dev` | 開発 | Python, pip/pipx, Node.js, C/C++ tools, Git LFS |
| `cloud` | クラウド自動化 | AWS CLI, Ansible (ディストリビューションにより異なる) |
| `security` | 防御・管理 | Nmap, GnuPG, KeePassXC |
| `ai` | Python AI 開発基盤 | Python パッケージ環境・pipx（Arch では Ollama も） |
| `shell` | モダンな CLI | bat, fzf, tmux, chezmoi（Arch では mise / Starship も） |

APT は `fd` が `fdfind` という名前で起動する場合があります。Linux の `ai` は **Ollama を全環境に導入するわけではありません**。Ubuntu/Debian/Fedora では、サポートされた公式導入方法を個別に確認してください。CUDA/ROCm、Docker Engine、GPU ドライバー、WSL の構成は対象外です。

### Presets

| Preset | 含まれるプロファイル | 想定用途 |
| --- | --- | --- |
| `minimal` | base | 基本 CLI 環境 |
| `fullstack` | base + dev + cloud + shell | Web/バックエンド・インフラ開発 |
| `ai-lab` | base + dev + ai + security + shell | ローカル AI・安全な検証環境 |

`--preset` と個別プロファイルは同時指定できません。`--list` はインストール予定のパッケージ名を表示するだけです。Ubuntu/Debian では `bat` が `batcat` という名前で起動する場合があります。

## Options

- `--dry-run`: 変更なしでインストール予定を表示
- `--yes`: 各パッケージ管理ツールの確認に自動で同意（明示した場合だけ）
- `--manager apt|dnf|pacman`: 使用するパッケージ管理ツールを指定。省略時は利用可能なものを自動検出
- `--preset minimal|fullstack|ai-lab`: 用途別のプロファイル選択
- `--list`: カタログ表示のみ（変更なし）
- `base dev cloud security ai shell` または `all`: 対象プロファイル。省略時は `base` のみ

`packages/<manager>/<profile>.txt` にパッケージ名を1行に1つ書き、マニフェストを編集できます。重複は省略されます。

## Safety / limitations

- 実インストール時のみ、root でない場合は `sudo` を使用します。APT はパッケージ一覧を更新してからインストールします。
- 使用するリポジトリは事前に OS に設定済みのものだけです。削除、`autoremove`、OS 全体の更新、外部スクリプトの実行は行いません。
- 利用できるパッケージやバージョンはディストリビューションのリリース・リポジトリ設定によって異なります。1つでも取得に失敗した場合、パッケージ管理ツールのエラーを表示して停止します。
- セキュリティ関連ツールは自身が管理する環境や許可された対象にのみ使用してください。

GitHub Actions で Bash 構文と3種類すべてのマニフェストのドライランを検証します。実インストールはしません。

## 参考にしたプロジェクト

- [chezmoi](https://www.chezmoi.io/) — 設定ファイルをパッケージ導入と分ける方針
- [urmzd/dotfiles](https://github.com/urmzd/dotfiles) — 用途別カタログ・再実行・事前計画の設計
- [geerlingguy/mac-dev-playbook](https://github.com/geerlingguy/mac-dev-playbook) — 再現可能なワークステーション構築と CI

設計思想を参考にした独立実装です。外部のスクリプトや設定のコピーはしていません。`shell` は dotfiles やプロンプト設定を自動適用しません。

## オプション扱いのパッケージ

`packages/<manager>/<profile>.txt` の行末に `optional` を付けると（例: `chezmoi optional`）、そのパッケージは「リポジトリに存在する場合だけ」導入されます。Ubuntu 24.04 の公式リポジトリにない `awscli` と `chezmoi` に使っています。見つからなかった場合は警告を出して飛ばし、ほかのパッケージの導入は続けます。別の方法（snap や公式インストーラー）で入れてください。現在は apt のみ、導入前に `apt-cache show` で確認します。
