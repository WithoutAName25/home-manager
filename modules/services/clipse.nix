{
  pkgs,
  config,
  lib,
  ...
}:
let
  cfg = config.services.clipse;
  jsonFormat = pkgs.formats.json { };
in
{
  meta.maintainers = [ lib.hm.maintainers.dsoverlord ];

  options.services.clipse = {
    enable = lib.mkEnableOption "Enable clipse clipboard manager";

    package = lib.mkPackageOption pkgs "clipse" { nullable = true; };

    systemdTarget = lib.mkOption {
      type = lib.types.str;
      default = "graphical-session.target";
      example = "sway-session.target";
      description = ''
        The systemd target that will automatically start the clipse service.

        When setting this value to `"sway-session.target"`,
        make sure to also enable {option}`wayland.windowManager.sway.systemd.enable`,
        otherwise the service may never be started.
      '';
    };

    allowDuplicates = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether identical clipboard entries are allowed to appear more than once in history.";
    };

    historySize = lib.mkOption {
      type = lib.types.int;
      default = 100;
      description = "Maximum number of clipboard entries stored in history.";
    };

    deleteAfter = lib.mkOption {
      type = lib.types.int;
      default = 0;
      description = "Time (in seconds) after which entries are automatically deleted; `0` disables auto-deletion.";
    };

    pollInterval = lib.mkOption {
      type = lib.types.int;
      default = 50;
      description = "Clipboard polling interval in milliseconds (x11/Darwin).";
    };

    maxEntryLength = lib.mkOption {
      type = lib.types.int;
      default = 65;
      description = "Maximum number of characters shown per clipboard entry.";
    };

    keyBindings = lib.mkOption {
      type = jsonFormat.type;

      default = { };

      example = lib.literalExpression ''
        {
          choose = "enter";
          clearSelected = "S";
          down = "down";
          end = "end";
          filter = "/";
          forceQuit = "Q";
          home = "home";
          more = "?";
          nextPage = "right";
          prevPage = "left";
          preview = "space";
          quit = "esc";
          remove = "backspace";
          selectDown = "shift+down";
          selectSingle = "s";
          selectUp = "shift+up";
          togglePin = "p";
          togglePinned = "tab";
          up = "up";
          yankFilter = "ctrl+s";
        }
      '';

      description = "Custom keybind definitions.";
    };

    imageDisplay = {
      type = lib.mkOption {
        type = lib.types.enum [
          "basic"
          "kitty"
          "sixel"
        ];
        default = "basic";
        description = "Rendering mode used for displaying images.";
      };

      scaleX = lib.mkOption {
        type = lib.types.int;
        default = 9;
        description = "Horizontal scaling factor for images.";
      };

      scaleY = lib.mkOption {
        type = lib.types.int;
        default = 9;
        description = "Vertical scaling factor for images.";
      };

      heightCut = lib.mkOption {
        type = lib.types.int;
        default = 2;
        description = "Number of rows trimmed from image height.";
      };
    };

    excludedApps = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "1Password"
        "Bitwarden"
        "KeePassXC"
        "LastPass"
        "Dashlane"
        "Password Safe"
        "Keychain Access"
      ];
      description = "List of App/Window names from which to exclude any copied data.";
    };

    autoPaste = {
      enabled = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Enables automatic pasting after selecting an entry.";
      };

      keybind = lib.mkOption {
        type = lib.types.str;
        default = "ctrl+v";
        example = "cmd+v";
        description = "Key combination used to trigger paste.";
      };

      buffer = lib.mkOption {
        type = lib.types.int;
        default = 10;
        description = "Delay buffer (in milliseconds) before auto-paste executes.";
      };
    };

    enableMouse = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enables mouse interaction in the UI.";
    };

    enableDescription = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Shows additional descriptive text for clipboard entries.";
    };

    theme = lib.mkOption {
      type = jsonFormat.type;

      default = {
        UseCustom = false;
      };

      example = lib.literalExpression ''
        {
          UseCustom = true;
          TitleFore = "#ffffff";
          TitleBack = "#6F4CBC";
          TitleInfo = "#3498db";
          NormalTitle = "#ffffff";
          DimmedTitle = "#808080";
          SelectedTitle = "#FF69B4";
          NormalDesc = "#808080";
          DimmedDesc = "#808080";
          SelectedDesc = "#FF69B4";
          StatusMsg = "#2ecc71";
          PinIndicatorColor = "#FFD700";
          SelectedBorder = "#3498db";
          SelectedDescBorder = "#3498db";
          FilteredMatch = "#ffffff";
          FilterPrompt = "#2ecc71";
          FilterInfo = "#3498db";
          FilterText = "#ffffff";
          FilterCursor = "#FFD700";
          HelpKey = "#999999";
          HelpDesc = "#808080";
          PageActiveDot = "#3498db";
          PageInactiveDot = "#808080";
          DividerDot = "#3498db";
          PreviewedText = "#ffffff";
          PreviewBorder = "#3498db";
        }
      '';

      description = ''
        Configuration written to
        {file}`$XDG_CONFIG_HOME/clipse/custom_theme.json`.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      (lib.hm.assertions.assertPlatform "services.clipse" pkgs lib.platforms.linux)
    ];

    home.packages = lib.mkIf (cfg.package != null) [ cfg.package ];

    xdg.configFile."clipse/config.json".source = jsonFormat.generate "settings" {
      allowDuplicates = cfg.allowDuplicates;
      historyFile = "clipboard_history.json";
      maxHistory = cfg.historySize;
      deleteAfter = cfg.deleteAfter;
      logFile = "clipse.log";
      pollInterval = cfg.pollInterval;
      maxEntryLength = cfg.maxEntryLength;
      themeFile = "custom_theme.json";
      tempDir = "tmp_files";
      keyBindings = cfg.keyBindings;
      imageDisplay = cfg.imageDisplay;
      excludedApps = cfg.excludedApps;
      autoPaste = cfg.autoPaste;
      enableMouse = cfg.enableMouse;
      enableDescription = cfg.enableDescription;
    };

    xdg.configFile."clipse/custom_theme.json".source = jsonFormat.generate "theme" cfg.theme;

    systemd.user.services.clipse = lib.mkIf (cfg.package != null) {
      Unit = {
        Description = "Clipse listener";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };

      Service = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${cfg.package}/bin/clipse -listen";
      };

      Install = {
        WantedBy = [ cfg.systemdTarget ];
      };
    };
  };
}
