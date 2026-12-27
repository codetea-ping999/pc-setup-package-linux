# Linux PC Setup Package

Preview a tool list for Debian/Ubuntu, Fedora or Arch using the matching package catalog.

Debian・Ubuntu、Fedora、Arch 向けのツールをパッケージ管理ツール別に確認できます。

![Linux setup diagram / 説明図 — Bash · APT · DNF · pacman](docs/setup.svg)

## Preview / 導入前の確認

Use Git and Bash. Review the [script](install.sh) and [catalog](packages/). The last two commands preview `base` + `dev` and list the `fullstack` preset without installing packages.

[スクリプト](install.sh)と[一覧](packages/)を確認してください。末尾の2行は基本・開発ツールの導入予定と `fullstack` の内容を表示するだけです。

```bash
git clone https://github.com/codetea-ping999/pc-setup-package-linux.git
cd pc-setup-package-linux
./install.sh --dry-run base dev
./install.sh --preset fullstack --list
```

## Install / 実際のインストール

Bash detects apt-get, dnf or pacman in that order. Override detection with e.g. `--manager apt`. Installation uses configured repositories and requires root or sudo. APT refreshes its index and checks optional entries only during installation. Only the pacman AI list includes Ollama. GPU drivers and WSL setup are separate.

実際の導入には root または sudo が必要です。APT の optional 項目は導入時に確認します。Ollama を含むのは pacman のみです。

**Apply the first preview only / 最初に確認した基本・開発ツールを導入**

```bash
./install.sh base dev
```

## Selection / 選び方

The default is `base`. Choose individual profiles or one preset. `all` selects all six profiles. Use `--yes` to skip manager prompts only after review. A preview reads local files and cannot confirm package availability.

省略時は `base` のみです。個別指定とプリセットは併用できません。`all` は全6種類です。プレビューでは配布状況まで確認できません。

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

| Preset | Profiles / 含まれるプロファイル | 想定用途 |
| --- | --- | --- |
| `minimal` | base | 基本 CLI 環境 |
| `fullstack` | base + dev + cloud + shell | Web/バックエンド・インフラ開発 |
| `ai-lab` | base + dev + ai + security + shell | ローカル AI・検証用ツール |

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

`packages/<manager>/<profile>.txt` の行末に `optional` を付けると（例: `chezmoi optional`）、そのパッケージは「リポジトリに存在する場合だけ」導入されます。Ubuntu 24.04 の公式リポジトリで取得できない場合がある `awscli` と `chezmoi` に使っています。見つからなかった場合は警告を出して飛ばし、ほかのパッケージの導入は続けます。別の方法（snap や公式インストーラー）で入れてください。現在は apt のみ、導入前に `apt-cache show` で確認します。
