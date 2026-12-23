# Kaleidoscope

Swipe with a cursor or fingertip to reroll the current GRUB or SDDM theme. The incoming appearance is random. The boot menu, greeter and desktop can come from different repositories.

## Configure themes

Edit [kaleidoscope.json](kaleidoscope.json) or pass a different JSON file as the second argument to `build-local`. Paths refer to directories containing `theme.txt` or `Main.qml`. Use absolute paths, local checkouts, Nix store directories or paths relative to the declaring file.

```json
{
  "themes": [
    {
      "id": 4,
      "grub": "complete-set/virtuaverse/grub/themes/virtuaverse",
      "sddm": "complete-set/virtuaverse/sddm",
      "account": "demo"
    },
    { "id": 1, "grub": ".grub-themes/space-isolation/1920x1080" },
    { "id": 101, "sddm": ".sddm-themes/sddm-astronaut-theme", "adapter": "Astronaut" },
    { "id": 104, "sddm": "/opt/themes/another-login", "account": "alex" }
  ]
}
```

| Action | Result |
| --- | --- |
| Boot with VirtuaVerse | Its SDDM theme opens with demo selected if that user is listed. |
| Boot with Space Isolation | Randomly show Astronaut or another-login. Leave the account empty even if the drawn theme has an owner. |
| Select or type alex and press Enter | Show another-login and select alex. |
| Swipe to another-login | Select alex when the gesture commits. |
| Swipe to Astronaut | Clear the account. |
| Select a user without a theme | Keep the current appearance and use that account. |
| Cancel a swipe | Keep the current appearance, account and remaining choices. |

A complete set needs both paths and an account. Give unrelated themes distinct entries even if they come from the same repository. A standalone GRUB theme needs at least one standalone SDDM choice. Each listed account may own one login theme. Each stage supports up to 124 themes. Keep IDs globally unique, positive and stable across both builds. Do not reuse an old ID for unrelated artwork.

The optional `include` key points to another JSON file. Entries are appended to its themes. When the optional complete-set/virtuaverse checkout is present, the default previews use [preview.json](preview.json), which adds VirtuaVerse to the base file with the example account demo. [asus.json](asus.json) adds the laptop's existing EFI loader to the base file. To deploy VirtuaVerse, put its row in your own catalog with a real SDDM username. Use the same catalog for both stages. The login package reads available users from SDDM. Preview shows the configured names only.

## Local builds

```bash
./build-local grub-preview
preview=$(./build-local sddm-preview)
"$preview/bin/kaleidoscope-preview" /run/media/tony/KALEIDO
```

The last line launches the preview with an example USB mount directory. Omit the directory for standalone use. Camera tracking is optional. Hold an upright index finger still for 300 ms, sweep, then curl to release. Drag with the left mouse button as a fallback. Escape cancels.

`./build-local integration my-config.json` packages both stages and a prepared flake. `./build-local usb my-config.json` builds just the removable application. The optional loader field follows asus.json and requires the destination FAT UUID and EFI path. Omitting it produces a menu without an OS entry. The preview always excludes the boot manager. The optional NixOS module handles Qt imports, camera permissions and the USB state file. See [deployment](docs/guide.md).

## Boundaries

- Desktop repositories install their own environments, sessions and dotfiles. Kaleidoscope never runs a theme repository's installer or creates users.
- `prepare.py` compiles local JSON and copies the selected theme directories. Only use trusted sources. QML runs in the greeter process. Generic themes serve as visual layers with a shared account and password bar. Interactive controls and custom QML dependencies may need a dedicated adapter. The supplied adapters are Astronaut and MineSDDM.
- `core` implements gesture and selection rules. `vision` provides the local tracker. `sddm-extension` supplies a wrapper theme and native Qt plugin. `grub-extension` applies a small patch to a disposable copy of the pinned GRUB source from the Nix store. Use official [GNU GRUB](https://gitlab.freedesktop.org/gnu-grub/grub) and [SDDM](https://github.com/sddm/sddm) sources for upgrades. Nixpkgs supplies the SDDM package with its distribution patches. The installed bootloader stays intact.
- The portable catalog has no distro or desktop dependencies. The included build recipe uses Nix on x86-64 Linux and cached inputs. The four independent component repositories are required for the full build. Neither upstream checkout is needed. If the pinned GRUB source is missing after garbage collection or on a new machine, run `./build-local grub-source` once with network access. The parent Git repository alone excludes them and the artwork.

See [architecture](docs/architecture.md) and [glossary](GLOSSARY.md).
