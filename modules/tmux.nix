{
  pkgs,
  lib,
  config,
  ...
}: let
  cfg = config.programs.tmux;
  c = cfg.palette;
  ansiDefaults = {
    base00 = "black";
    base01 = "black";
    base02 = "brightblack";
    base03 = "brightblack";
    base04 = "white";
    base05 = "white";
    base06 = "brightwhite";
    base07 = "brightwhite";
    base08 = "red";
    base09 = "brightred";
    base0A = "yellow";
    base0B = "green";
    base0C = "cyan";
    base0D = "blue";
    base0E = "magenta";
    base0F = "brightred";
  };
in {
  options.programs.tmux.palette = lib.mkOption {
    type = lib.types.submodule {
      freeformType = lib.types.attrsOf lib.types.anything;
      options = lib.mapAttrs (name: default:
        lib.mkOption {
          type = lib.types.strMatching "#[0-9a-fA-F]{6}|[a-z]+[0-9]*";
          inherit default;
          description = "tmux colour for base16 slot ${name}.";
        })
      ansiDefaults;
    };
    default = {};
    description = ''
      Base16 palette for the status bar, pane borders and mode indicator.
      Defaults to the terminal's ANSI colours, so the terminal theme shows
      through. Accepts a base16 attrset with `#` prefixes, e.g.
      `config.lib.stylix.colors.withHashtag`.
    '';
  };

  config = lib.mkIf cfg.enable {
    programs.tmux = {
      prefix = lib.mkDefault "C-a";
      keyMode = lib.mkDefault "vi";
      mouse = lib.mkDefault true;
      baseIndex = lib.mkDefault 1;
      escapeTime = lib.mkDefault 0;
      focusEvents = lib.mkDefault true;
      historyLimit = lib.mkDefault 50000;
      terminal = lib.mkDefault "tmux-256color";
      sensibleOnTop = lib.mkDefault true;

      plugins = with pkgs.tmuxPlugins; [
        vim-tmux-navigator
        tmux-which-key
        tmux-fzf
      ];

      extraConfig = lib.mkMerge [
        ''
          set -ga terminal-overrides ",*:Tc"
          set -ga terminal-overrides ",*:RGB"

          # Extended keys (kitty/CSI-u) so terminals can distinguish C-S-j from C-j, etc.
          set -s extended-keys on
          set -as terminal-features 'xterm*:extkeys'

          set -gq allow-passthrough on

          set -g renumber-windows on

          bind v split-window -h -c "#{pane_current_path}"
          bind s split-window -v -c "#{pane_current_path}"
          unbind '"'
          unbind %
          unbind '|'
          unbind '-'

          bind C-s choose-tree -Zs

          bind c new-window -c "#{pane_current_path}"

          bind-key -T copy-mode-vi v send-keys -X begin-selection
          bind-key -T copy-mode-vi y send-keys -X copy-pipe-and-cancel

          # Copies reach the system clipboard via OSC 52 through the outer terminal (kitty, WezTerm), over SSH and WSL alike.
          # `on` accepts OSC 52 from pane programs (remote tmux/nvim over SSH); `*:clipboard` lets a nested tmux (TERM tmux-*) emit it too.
          set -s set-clipboard on
          set -as terminal-features ',*:clipboard'

          bind r source-file ~/.config/tmux/tmux.conf \; display "reloaded"

          # tmux-fzf (default binding: prefix + F)
          TMUX_FZF_LAUNCH_KEY="F"

          set -g pane-border-status top

          # Pane-number overlay (prefix+q) — 2s flash
          set -g display-panes-time 2000
        ''
        # mkAfter so the palette wins over other extraConfig themes (e.g. stylix's source-file)
        (lib.mkAfter ''
          set -g pane-border-style "fg=${c.base04}"
          set -g pane-active-border-style "fg=${c.base0D}"
          set -g pane-border-format "#[align=right]#{?pane_active,#[bg=${c.base02}#,fg=${c.base07}#,bold],#[bg=${c.base01}#,fg=${c.base04}]} #P: #{pane_current_command} #[bg=default]"

          set -g display-panes-colour "${c.base04}"
          set -g display-panes-active-colour "${c.base0D}"

          # status-left shows the first active mode (SYNC, PREFIX, COPY, ZOOM), else the session name ("TMUX" for session 0)
          set -g status-style "bg=${c.base01},fg=${c.base05}"
          set -g status-left "#{?pane_synchronized,#[fg=${c.base00}#,bg=${c.base08}#,bold] SYNC ,#{?client_prefix,#[fg=${c.base00}#,bg=${c.base0A}#,bold] PREFIX ,#{?pane_in_mode,#[fg=${c.base00}#,bg=${c.base0E}#,bold] COPY ,#{?window_zoomed_flag,#[fg=${c.base00}#,bg=${c.base0C}#,bold] ZOOM ,#[fg=${c.base05}#,bg=${c.base02}] #{?#{==:#S,0},TMUX, #S }}}}}"
          set -g status-left-length 30
          set -g status-right "#[fg=${c.base05},bg=${c.base02}] %H:%M "
          set -g status-right-length 80
          set -g window-status-separator ""
          set -g window-status-format "#[fg=${c.base04},bg=${c.base01}] #I #W "
          set -g window-status-current-format "#[fg=${c.base00},bg=${c.base0D},bold] #I #W "

          set -g mode-style "bg=${c.base02},fg=${c.base05}"
          set -g message-style "bg=${c.base01},fg=${c.base05}"
          set -g message-command-style "bg=${c.base01},fg=${c.base0D}"
        '')
      ];
    };
  };
}
