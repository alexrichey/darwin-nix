{
  description = "Example nix-darwin system flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = inputs@{ self, nix-darwin, nixpkgs, home-manager }:
  let
    configuration = { pkgs, ... }: {
      # List packages installed in system profile. To search by name, run:
      # $ nix-env -qaP | grep wget
      environment.systemPackages =
        [ pkgs.vim
        ];

      # Necessary for using flakes on this system.
      nix.settings.experimental-features = "nix-command flakes";

      # Enable alternative shell support in nix-darwin.
      # programs.fish.enable = true;

      # Set Git commit hash for darwin-version.
      system.configurationRevision = self.rev or self.dirtyRev or null;

      # Used for backwards compatibility, please read the changelog before changing.
      # $ darwin-rebuild changelog
      system.stateVersion = 6;

      # The platform the configuration will be used on.
      nixpkgs.hostPlatform = "aarch64-darwin";

      # Set primary user for homebrew and other user-specific features
      system.primaryUser = "alexrichey";

      # Enable Homebrew management
      homebrew = {
        enable = true;
        onActivation.cleanup = "uninstall"; # Remove formulae not listed here
        brews = [
          "azure-cli"
          "beads"
        ];
        # You can also add casks here if needed:
        # casks = [
        #   "some-app"
        # ];
      };

      # Enable home-manager
      users.users.alexrichey = {
        name = "alexrichey";
        home = "/Users/alexrichey";
      };
    };

    homeConfiguration = { pkgs, ... }: {
      # Home Manager needs a bit of information about you and the
      # paths it should manage.
      home.username = "alexrichey";
      home.homeDirectory = "/Users/alexrichey";

      # This value determines the Home Manager release that your
      # configuration is compatible with. This helps avoid breakage
      # when a new Home Manager release introduces backwards
      # incompatible changes.
      home.stateVersion = "24.05";

      # Let Home Manager install and manage itself.
      programs.home-manager.enable = true;

      # Example home manager configurations
      # You can add your personal packages and configurations here
      home.packages = with pkgs; [
        # Add packages you want installed in your user profile
        # azure-cli # Install from pip. Otherwise this will cause you great pain.
        curl
        direnv
        emacs
      	gdal
        git
        github-copilot-cli
        graphviz
        jq
        minio-client
        neovim
        ripgrep
        postgresql
        tree
        wget
        # Python
        mypy
        python313
        python313Packages.uv
        python313Packages.pip
        python313Packages.pytest
        python313Packages.sqlfmt
        python313Packages.virtualenv
        pyright
        ruff
        # Note: QGIS not available for Apple Silicon via Nix
        # Use MacPorts or manual installation instead
      ];

      # Example program configurations
      programs.git = {
        enable = true;
        settings.user.name = "Alex Richey";
        settings.user.email = "arichey@planning.nyc.gov";
      };

      programs.zsh = {
        enable = true;
        enableCompletion = true;
        autosuggestion.enable = true;
        syntaxHighlighting.enable = true;
        
        # Auto-navigate to data-engineering on new shells
        initExtra = ''
          # Add Homebrew to PATH first
          export PATH="/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"
          
          # Then run brew shellenv to set up the full environment
          if [[ -f "/opt/homebrew/bin/brew" ]]; then
            eval "$(/opt/homebrew/bin/brew shellenv)"
          fi
          
          # Set neovim as default editor
          export EDITOR="nvim"
          export VISUAL="nvim"
          
          # Set beads directory
          export BD_DB="$HOME/dev/.beads"
          
          # Auto-cd to data-engineering if it exists and we're in home directory
          if [[ $PWD == $HOME ]] && [[ -d "$HOME/dev/data-engineering" ]]; then
            cd "$HOME/dev/data-engineering"
            # Activate .venv if it exists
            if [[ -f ".mvenv/bin/activate" ]]; then
              source .mvenv/bin/activate
            fi
          fi
        '';
        
        shellAliases = {
          # Common shortcuts
          ll = "ls -la";
          la = "ls -la";
          l = "ls -l";
          
          # Directory navigation
          ".." = "cd ..";
          "..." = "cd ../..";
          
          # Neovim
          vim = "nvim";
          v = "nvim";
          
          # Docker shortcuts
          devcont = "docker exec -it devcontainer bash";
          
         # vcontainerbashts
          nixrebuild = "darwin-rebuild switch --flake ~/.config/nix#alex";
          nixconf = "cd ~/.config/nix && nvim flake.nix";
        };
      };

      # Enable direnv integration
      programs.direnv = {
        enable = true;
        enableZshIntegration = true;
        nix-direnv.enable = true;
      };
    };
  in
  {
    # Build darwin flake using:
    # $ darwin-rebuild build --flake .alexrichey
    darwinConfigurations.alexrichey = nix-darwin.lib.darwinSystem {
      modules = [ 
        configuration 
        home-manager.darwinModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.users.alexrichey = homeConfiguration;
          # Allow unfree packages
          nixpkgs.config.allowUnfree = true;
        }
      ];
    };

    # Expose home configuration for standalone use if needed
    homeConfigurations.alexrichey = home-manager.lib.homeManagerConfiguration {
      pkgs = nixpkgs.legacyPackages.aarch64-darwin;
      modules = [ 
        homeConfiguration 
        {
          # Allow unfree packages for home-manager
          nixpkgs.config.allowUnfree = true;
        }
      ];
    };
  };
}
