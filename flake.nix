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
        # azure-cli
        curl
        direnv
      	gdal
        git
        jq
        minio-client
        neovim
        mypy
        ripgrep
        ruff
        python313
        python313Packages.uv
        python313Packages.pip
        python313Packages.sqlfmt
        python313Packages.virtualenv
        tree
        wget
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
        }
      ];
    };

    # Expose home configuration for standalone use if needed
    homeConfigurations.alexrichey = home-manager.lib.homeManagerConfiguration {
      pkgs = nixpkgs.legacyPackages.aarch64-darwin;
      modules = [ homeConfiguration ];
    };
  };
}
