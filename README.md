# dotfiles

[Nix Home Manager](https://nix-community.github.io/home-manager/) で管理する dotfiles リポジトリ。

- パッケージと各種設定ファイル (`~/.config/zsh`, `~/.config/wezterm` など) は home-manager が生成する
- GUI アプリ / VS Code 拡張は `brew/Brewfile` で管理する (`brew bundle`)

## セットアップ

```bash
# Nix (Determinate Nix) と Homebrew は事前にインストールしておく
ghq get sasatake/dotfiles
ln -s "$(ghq root)/github.com/sasatake/dotfiles" ~/.config/home-manager

cd "$(ghq root)/github.com/sasatake/dotfiles"
brew bundle --file=brew/Brewfile
nix run home-manager/master -- switch --flake .#akirasatake -b backup
```

2 回目以降は `home-manager` が PATH に入るので `task apply` だけで済む。

## 運用フロー

### 設定を変更する

```bash
task apply    # brew bundle + home-manager switch
task update   # flake input 更新 + apply
```

flake は git リポジトリ内にあるため、**新しく追加した `.nix` ファイルは `git add -N` してからでないと nix から見えない**。

### Brewfile

`brew install` / `brew uninstall` を実行すると `zsh/init.zsh` の precmd フックが
`brew bundle dump` → commit → push まで自動で行う。手動で書き出す場合は `task dump`。

`brew bundle` に `--cleanup` は付けないこと (dump 方向のフックと競合する)。

### Claude Code での編集時

1. `home.nix` などを編集する
2. `task apply` で反映する
3. 区切りのいいタイミングで `/commit` → `git push`
