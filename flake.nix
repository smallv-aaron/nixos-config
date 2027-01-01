{
  description = "NixOS configurations for Acer, Lenovo, Beelink, and the VPS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    flake-parts.url = "github:hercules-ci/flake-parts";

    import-tree.url = "github:denful/import-tree";

    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    # Disk layout for hosts installed with nixos-anywhere (the VPS).
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Prebuilt nix-index database, for comma and command-not-found.
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Noctalia desktop shell (Acer and Lenovo)
    noctalia.url = "github:noctalia-dev/noctalia";
    noctalia.inputs.nixpkgs.follows = "nixpkgs";

    claude-plugins-official = {
      url = "github:anthropics/claude-plugins-official";
      flake = false;
    };

    claude-elixir-phoenix = {
      url = "github:oliver-kriska/claude-elixir-phoenix";
      flake = false;
    };

    claude-marketplace-elixir = {
      url = "github:bradleygolden/claude-marketplace-elixir";
      flake = false;
    };

    elephant-goldfish-model = {
      url = "github:google/elephant-goldfish-model";
      flake = false;
    };

    modern-web-guidance = {
      url = "github:GoogleChrome/modern-web-guidance";
      flake = false;
    };

    openfilm = {
      url = "github:openfilm/openfilm";
      flake = false;
    };

    hallmark = {
      url = "github:Nutlope/hallmark";
      flake = false;
    };

    impeccable = {
      url = "github:pbakaus/impeccable";
      flake = false;
    };

    superpowers = {
      url = "github:obra/superpowers";
      flake = false;
    };

    # VoiceStudio desktop app (Acer). Keeps its own nixpkgs: the package
    # pins an Electron release from it.
    voicestudio.url = "github:debpalash/VoiceStudio";

    # Kinoklip video editor (Acer). Keeps its own nixpkgs: the package is
    # built against its nixpkgs-unstable Qt 6 and FFmpeg.
    kinoklip.url = "github:SeniorMatt/kinoklip/v0.19.0";

    voxtype = {
      url = "github:peteonrails/voxtype/v1.3.2";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Reports when upstream fixes for this config's workarounds land
    # (home/uptrail.nix).
    uptrail = {
      url = "github:smallv-aaron/uptrail";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./nix);
}
