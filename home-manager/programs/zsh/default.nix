{config, osConfig, ...}: {
  programs.zsh = {
    enable = true;

    dotDir = config.home.homeDirectory;

    history = {
      ignoreSpace = true;
      save = 10000;
      size = 10000;
      share = true;
    };

    oh-my-zsh = {
      enable = true;
    };

    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting = {
      enable = true;
    };

    shellAliases = {
      # nix
      nixswitch = "sudo nixos-rebuild switch --flake ~/.config/noonix/#${osConfig.networking.hostName}";
      nixboot = "sudo nixos-rebuild boot --flake ~/.config/noonix/#${osConfig.networking.hostName}";
      nixtest = "sudo nixos-rebuild test --flake ~/.config/noonix/#${osConfig.networking.hostName}";
      # tmux
      tml = "tmux ls";
      tma = "tmux attach -t";
      tms = "tmux new -s";
      # git
      ga = "git add";
      gc = "git checkout";
      gd = "git diff";
      gl = "git log";
      gs = "git status";
      gcl = "git clone";
      gcb = "git checkout -b";
      gpl = "git pull origin $(git_current_branch)";
      gpu = "git push origin $(git_current_branch)";
      gac = "git add . && git commit -m";
      ghash = "git rev-parse --short HEAD | tr -d '\\n' | wl-copy";
      # docker
      docker = "sudo docker";
      dsh = "sudo -v && docker exec -it $(docker ps | fzf | awk '{print $1;}') sh";
      dash = "sudo -v && docker exec -it $(docker ps | fzf | awk '{print $1;}') bash";
      dkill = "sudo -v && docker kill $(docker ps | fzf | awk '{print $1;}')";
      # QoL
      cat = "bat";
      catc = "bat -pp";
      rg = "rg --colors=match:fg:blue";
      md = "mkdir";
      k = "kubectl";
      uvr = "uv run";
      nopytype = "echo '{\"typeCheckingMode\": \"basic\"}' > pyrightconfig.json";
      semgrep = "docker run -e SEMGREP_SEND_METRICS=off -v $HOME/.semgrep:/root/.semgrep -v .:/src --rm semgrep/semgrep semgrep";
      httpmock = "docker run --rm -v \"$(pwd)\":/mocks -e HTTPMOCK_DISABLE_ACCESS_LOG=false -e RUST_LOG=debug -p 5050:5050 httpmock/httpmock -m '/mocks'";
    };

    initContent = ''
      # Make bat handle -h and --help flags. Makes it more readable and enables paging
      alias -g -- -h='-h 2>&1 | bat --language=help --style=plain'
      alias -g -- --help='--help 2>&1 | bat --language=help --style=plain'

      cdd() {
        mkdir "$1" && cd $_
      }

      obs() {
        cd ~/docs/vaults && nvim knowitall/index.md && cd -
      }

      gacp() {
        git add . && git commit -m "$*" && git push origin $(git_current_branch)
      }

      weather() {
        curl "wttr.in/$1?M"
      }

      dict() {
        SDCV_PAGER="w3m -T text/html -dump" sdcv "$@"
      }

      nixsearch() {
        nix search nixpkgs "$1$"
      }

      hs() {
        history | rg "$*"
      }
    '';

    envExtra = ''
      # Make bat manpager
      export MANPAGER="sh -c 'col -bx | bat -l man -p'"
      export MANROFFOPT="-c"
      export TERM=xterm-256color
      export GOPATH=$HOME/.go
      export GOBIN=$GOPATH/bin
      export PATH=$PATH:$GOBIN
      export STARDICT_DATA_DIR="$HOME/docs/ordabok/islensk-ordabok/"
    '';
  };
}
