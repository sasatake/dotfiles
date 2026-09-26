{ pkgs, lib, config, ... }:

{
  home.username = "akirasatake";
  home.homeDirectory = "/Users/akirasatake";
  home.stateVersion = "24.11";

  home.packages = with pkgs; [
    awscli2
    terraform
    go
    go-task
    jq
    lsd
    nodejs
    docker-client
    colima
    ghq
    fzf
    gh
    claude-code
  ];

  # PATH に Homebrew を追加 (nix を優先しつつ brew 製ツールも利用可能に)
  home.sessionPath = [ "/opt/homebrew/bin" ];

  # GUI アプリ (Orca などの IDE) は launchd の既定 PATH しか持たず
  # ~/.nix-profile/bin を参照しないため、/usr/local/bin に symlink を張る。
  # /usr/local/bin は akirasatake:admin 所有なので sudo 不要。
  # リンク先を nix store の実体ではなく ~/.nix-profile/bin にして、更新に追従させる。
  home.activation.linkNixBinsToUsrLocal =
    let
      binaries = [ "gh" ];
      srcDir = "${config.home.homeDirectory}/.nix-profile/bin";
      dstDir = "/usr/local/bin";
    in
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      for bin in ${lib.escapeShellArgs binaries}; do
        src="${srcDir}/$bin"
        dst="${dstDir}/$bin"

        if [[ ! -e "$src" ]]; then
          warnEcho "skip $dst: $src が見つかりません"
          continue
        fi

        if [[ -L "$dst" ]]; then
          if [[ "$(readlink "$dst")" == "$src" ]]; then
            continue
          fi
        elif [[ -e "$dst" ]]; then
          warnEcho "skip $dst: symlink ではない既存ファイルがあります"
          continue
        fi

        run ln -sfn $VERBOSE_ARG "$src" "$dst"
      done
    '';

  home.sessionVariables =
    let
      dotfiles = "${config.home.homeDirectory}/.ghq/github.com/sasatake/dotfiles";
    in
    {
      LANG = "ja_JP.UTF-8";
      LANGUAGE = "ja_JP:ja";

      # ls の配色
      LSCOLORS = "fxgxcxdxbxegedabagacad";

      # fzf
      FZF_DEFAULT_OPTS = "--height 40% --reverse --border";

      # brew 同期フック用 (zsh/init.zsh から参照)
      DOTFILES_REPO = dotfiles;
      BREW_FILE = "${dotfiles}/brew/Brewfile";
    };

  programs.zsh = {
    enable = true;
    dotDir = "${config.xdg.configHome}/zsh";

    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    # bindkey -e
    defaultKeymap = "emacs";

    history = {
      size = 10000;
      save = 10000;
      path = "${config.home.homeDirectory}/.config/zsh/.histfile";
      share = true;          # share_history
      extended = true;       # extended_history
      ignoreDups = true;     # hist_ignore_dups
      ignoreAllDups = true;  # hist_ignore_all_dups
      ignoreSpace = true;    # hist_ignore_space
    };

    shellAliases = {
      # lsd
      ls = "lsd";
      l = "ls -l";
      la = "ls -la";
      lt = "ls --tree";

      unix = "date +%s";
      eslint-prettier-init = "yarn add eslint eslint-config-airbnb-base eslint-config-prettier eslint-plugin-import eslint-plugin-prettier prettier --dev && cp ~/.dotfiles/etc/eslint/.eslintrc.js . && cp ~/.dotfiles/etc/prettier/.prettierrc .";
      dotfiles = "cd $DOTFILES_REPO";

      # VS Code
      c = "code ./";

      # ghq
      fg = ''cd "$(ghq root)/$(ghq list | fzf)" && code ./'';

      # terraform
      tf = "terraform";

      # psql (docker)
      psql = "docker run --rm -it --net=host postgres:13.6-alpine psql";
    };

    # zsh-users/zsh-completions を fpath に追加してから compinit
    completionInit = ''
      fpath+=("${pkgs.zsh-completions}/share/zsh/site-functions")
      autoload -Uz compinit && compinit
    '';

    # 残りのカスタム設定 (setopt / 関数 / brew 同期フック / 履歴 widget)
    initContent = builtins.readFile ./zsh/init.zsh;
  };

  # cd 強化 (旧 enhancd の置き換え): z でジャンプ / zi で fzf 選択
  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.starship.enable = true;

  # wezterm の設定 (wezterm.lua が keys.lua を require するため両方配置)
  xdg.configFile = {
    "wezterm/wezterm.lua".source = ./wezterm/wezterm.lua;
    "wezterm/keys.lua".source = ./wezterm/keys.lua;
  };

  programs.home-manager.enable = true;
}
