{ packages, ... }:
{ config, lib, pkgs, ... }:
let
  cfg = config.services.kaleidoscope;
  dm = config.services.displayManager.sddm;
  usb = cfg.stateVolumeUUID != null;
  root = "/run/kaleidoscope";
  state = "${root}/KALEIDO.DAT";
  theme = packages.sddm-theme;
  greeterEnv = [
    "KALEIDOSCOPE_CAMERA=${if cfg.camera then "1" else "0"}"
    "QML_IMPORT_PATH=${theme}/qml"
  ] ++ lib.optional usb "KALEIDOSCOPE_STATE=${state}"
    ++ lib.optional (dm.wayland.enable && dm.wayland.compositor == "kwin")
      "QT_WAYLAND_SHELL_INTEGRATION=layer-shell";
in {
  options.services.kaleidoscope = {
    enable = lib.mkEnableOption "Kaleidoscope on the existing SDDM greeter";
    camera = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable local fingertip tracking in SDDM and the generated USB application.";
    };
    stateVolumeUUID = lib.mkOption {
      type = lib.types.nullOr (lib.types.strMatching "[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}");
      default = null;
      description = "FAT UUID of the dedicated removable drive. Null keeps greeter state local.";
    };
  };
  config = lib.mkIf cfg.enable {
    assertions = [
      { assertion = dm.enable; message = "Kaleidoscope requires an enabled SDDM service."; }
    ];
    # Keep the host bootloader, firmware variables, PAM and session list intact.
    system.build.kaleidoscopeUSB = if cfg.camera then packages.usb else packages.usb-no-camera;
    system.build.kaleidoscope = packages.integration;
    services.displayManager.sddm = {
      theme = lib.mkForce "kaleidoscope";
      extraPackages = [ theme pkgs.qt6.qtmultimedia pkgs.qt6.qtvirtualkeyboard pkgs.qt6.qtsvg ];
      settings.General.GreeterEnvironment = lib.concatStringsSep "," greeterEnv;
    };
    environment.systemPackages = [ theme ];
    users.groups.kaleidoscope-camera = lib.mkIf cfg.camera {};
    users.users.sddm.extraGroups = lib.optional cfg.camera "kaleidoscope-camera";
    services.udev.extraRules = lib.optionalString cfg.camera ''
      SUBSYSTEM=="video4linux", KERNEL=="video[0-9]*", ATTRS{idVendor}=="0bda", ATTRS{idProduct}=="58c2", ATTR{index}=="0", GROUP="kaleidoscope-camera", MODE="0660"
    '';
    systemd.services.display-manager = lib.mkIf usb {
      wants = [ "kaleidoscope-state.service" ];
      after = [ "kaleidoscope-state.service" ];
    };
    # The private parent stays root-only. Expose only the preallocated file
    # through a bind mount, never the EFI executable or the rest of the drive.
    systemd.services.kaleidoscope-state = lib.mkIf usb {
      description = "Expose the Kaleidoscope USB journal to SDDM";
      path = [ pkgs.coreutils pkgs.util-linux pkgs.gnugrep pkgs.systemd ];
      serviceConfig = { Type = "oneshot"; RemainAfterExit = true; TimeoutStartSec = "6s"; };
      script = ''
        set -eu
        dev=/dev/disk/by-uuid/${lib.toUpper cfg.stateVolumeUUID}
        for n in 1 2 3 4 5 6 7 8; do [ ! -b "$dev" ] || break; sleep 0.25; done
        [ -b "$dev" ] || exit 0
        udevadm info --query=property --property=ID_BUS --value --name="$dev" | grep -qx usb || exit 0
        if findmnt -rn -S "$(readlink -f "$dev")" >/dev/null; then exit 0; fi
        install -d -m 0755 ${root}
        install -d -m 0700 ${root}/private
        install -d -m 0700 ${root}/private/usb
        mount -t vfat -o "nodev,nosuid,noexec,uid=$(id -u sddm),umask=077" "$dev" ${root}/private/usb
        trap 'umount ${root}/private/usb' EXIT
        src=${root}/private/usb/EFI/BOOT/KALEIDO.DAT
        [ -f "$src" ] && [ "$(stat -c %s "$src")" = 1536 ] || exit 0
        [ "$(head -c 13 "$src")" = KALEIDOSCOPE5 ] || exit 0
        touch ${state}
        mount --bind "$src" ${state}
        trap - EXIT
      '';
      preStop = ''
        if mountpoint -q ${state}; then umount ${state}; fi
        if mountpoint -q ${root}/private/usb; then umount ${root}/private/usb; fi
      '';
    };
  };
}
