# Kaleidoscope on the ASUS laptop

All commands below start in `~/Documents/kaleidoscope`. Builds run locally, offline, with the pinned source and cached dependencies. The USB build is unsigned and experimental. Keep the existing internal bootloader and a known working system generation available.

## Try the greeter separately

```bash
cd ~/Documents/kaleidoscope
preview=$(./build-local sddm-preview) && "$preview/bin/kaleidoscope-preview"
```

The preview has no working password, login or power actions. To skip the camera, prefix the launcher with `KALEIDOSCOPE_CAMERA=0`. To share the USB selection, pass the mount directory as its only argument, for example `"$preview/bin/kaleidoscope-preview" /run/media/tony/KALEIDO`. Use this while the drive is mounted normally, outside the optional system service.

1. Leave your hand out of view for the first half second while the background settles. Use steady lighting.
2. Hold your index finger upright for 300 ms. When the indicator is ready, sweep across the image. The divider follows your fingertip after a short initial movement.
3. Curl the finger while keeping your palm visible to release. Reveal at least 35% or flick forward to accept. Reverse the swipe before releasing to retract it. Losing tracking or pressing Escape cancels.
4. For cursor input, left-drag the background away from controls and the GRUB list. Arrow keys navigate GRUB without changing themes.

The camera uses the brightness channel of the 160×120 YUY2 stream on 0bda:58c2. It recognizes a finger-shaped silhouette. Other moving objects, low contrast or a tilted hand may confuse it. No separate infrared feed was identified. Frames stay in memory. Password entry and pending login pause capture on all greeter screens.

## Removable boot menu

Choose one ZIP. The two ASUS versions contain the same menu with different camera defaults. Extract its EFI folder to the root of an empty FAT USB drive. Do not extract to the internal EFI partition. The root should contain both files below.

- `EFI/BOOT/BOOTX64.EFI` contains the patched GRUB application, themes and menu.
- `EFI/BOOT/KALEIDO.DAT` is the writable 1,536-byte selection journal. Keep your existing file when updating or swapping variants.

Eject normally and choose the USB from the one-time boot menu. Secure Boot may reject the unsigned application. Leave firmware security settings intact. The **Start installed boot manager** entry looks for FAT UUID `8947-23EA` and hands off to `/EFI/NixOS-boot/grubx64.efi`. Expect the installed boot menu to appear next. The installed menu keeps its own appearance. If the loader moves or the USB fails, remove the USB and boot normally.

**About this preview** reports camera and journal status. Pre-boot capture requires firmware USB I/O with working synchronous isochronous transfers. Some implementations [return unsupported](https://github.com/tianocore/edk2/blob/master/MdeModulePkg/Bus/Pci/XhciDxe/Xhci.c#L1606-L1625). The adapter falls back on reported errors. A hung firmware call can stall the menu. Use the camera-off ZIP to bypass capture. A cursor also requires a firmware pointer protocol. Keyboard navigation remains available when those protocols are missing.

## Local build targets

| Command | Output |
| --- | --- |
| `./build-local vision` | Linux capture helper |
| `./build-local sddm-preview` | Standalone preview with one sample account |
| `./build-local sddm-theme` | Login-capable SDDM theme and Qt plugin |
| `./build-local grub-preview` | Demo USB with no OS entry |
| `./build-local nixos-usb` | ASUS USB with the installed boot manager entry |
| `./build-local integration` | Core, vision, SDDM packages, both portable USB builds and prepared flake source |
| `./build-local host-build` | Integration plus generated SDDM configuration, udev rules and state service for the local asus-laptop configuration |

Append `-no-camera` to either USB target to skip camera setup. Each USB output also includes a minimum 32 MiB FAT filesystem image without a partition table. Its FAT UUID is `4B41-4C35`. **Extracting a ZIP leaves your existing drive UUID unchanged.** Use `lsblk -o NAME,TRAN,FSTYPE,LABEL,UUID,MOUNTPOINTS` to identify the actual FAT UUID.

## Optional NixOS integration

The module is disabled by default. The build commands do not change the installed system. For a stable local flake input, save a prepared snapshot under a new directory. It includes the local artwork and pinned GRUB source reference needed by the build. Keep it local.

```bash
bundle=$(./build-local integration asus.json) &&
  mkdir "$HOME/Documents/kaleidoscope-prepared-catalog" &&
  cp -R --no-preserve=mode "$bundle/source/." "$HOME/Documents/kaleidoscope-prepared-catalog/"
```

Add the following input to the host flake when ready to deploy.

```nix
inputs.kaleidoscope.url = "path:/home/tony/Documents/kaleidoscope-prepared-catalog";
```

Include these two entries in the ASUS host's existing modules list. Use the USB's own FAT UUID for shared state. Leave the value null for Linux-local persistence.

```nix
inputs.kaleidoscope.nixosModules.default
{
  services.kaleidoscope = {
    enable = true;
    camera = true;
    stateVolumeUUID = null;
  };
}
```

Enabling the module selects the Kaleidoscope greeter and provides Qt dependencies. The camera rule grants the greeter group access to index 0 of the matching USB camera. The optional state service looks for the specified USB at startup, mounts the FAT volume behind a root-only directory and exposes only the journal to SDDM. Leave the drive attached until shutdown. An absent, already mounted or invalid volume means session-only state. The journal carries numeric theme IDs and the remaining shuffle deck. Treat it as untrusted input. It cannot authorize a login.

The base catalog keeps all five themes independent. A standalone boot selects a random standalone login appearance and leaves the account blank. The preview catalog adds VirtuaVerse for demo. To use a real account, create a catalog including asus.json and add the VirtuaVerse entry with the desired username. Build both stages with that file. The desktop and its installer stay in their own repository. See [configuration](../README.md).

To revert the greeter configuration, disable the module and return to the previous host configuration. The USB application is independent. This implementation has been compiled locally. Camera, boot, persistence and authentication behavior await hardware testing.
