{
  description = "Kaleidoscope boot and login integration";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    core.url = "path:./core";
    core.inputs.nixpkgs.follows = "nixpkgs";
    grub-extension.url = "path:./grub-extension";
    sddm-extension.url = "path:./sddm-extension";
    vision.url = "path:./vision";
  };
  outputs = { self, nixpkgs, core, grub-extension, sddm-extension, vision, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      host = import ./modules/catalog.nix;
      packages = self.packages.${system};
      mkUSB = bootHost: camera: pkgs.callPackage (grub-extension.outPath + "/preview.nix") {
        inherit bootHost camera;
        grubSource = packages.grub-source;
        catalog = host;
        visionSrc = vision.outPath;
        coreSrc = core.outPath;
        path = nixpkgs.outPath;
      };
      mkTheme = preview: pkgs.callPackage (sddm-extension.outPath + "/preview.nix") {
        inherit preview;
        catalog = host;
        inherit (packages) vision core;
      };
    in {
      lib = {
        catalog = host;
        sources = { grub = grub-extension.outPath; sddm = sddm-extension.outPath; vision = vision.outPath; };
      };
      nixosModules.default = import ./modules/nixos.nix { inherit packages; catalog = host; };
      packages.${system} = {
        default = packages.core;
        grub-source = pkgs.fetchgit {
          name = "source";
          url = "https://gitlab.freedesktop.org/gnu-grub/grub.git";
          rev = "da9f41c0794718c7294c523bdf5ed65c77a617fe";
          hash = "sha256-xCJk8Ughx3qYXoUll0UUCujes2ckAtxScIyriVLVZMg=";
          fetchSubmodules = false;
        };
        core = core.packages.${system}.default;
        vision = pkgs.callPackage (vision.outPath + "/default.nix") {};
        grub-preview = mkUSB false true;
        grub-preview-no-camera = mkUSB false false;
        usb = mkUSB (host.loader != null) true;
        usb-no-camera = mkUSB (host.loader != null) false;
        nixos-usb = packages.usb;
        nixos-usb-no-camera = packages.usb-no-camera;
        sddm-theme = mkTheme false;
        sddm-preview = mkTheme true;
        integration = pkgs.linkFarm "kaleidoscope-integration" {
          inherit (packages) core vision sddm-theme sddm-preview usb usb-no-camera nixos-usb nixos-usb-no-camera;
          source = self.outPath;
        };
      };
      devShells.${system}.default = core.devShells.${system}.default;
    };
}
