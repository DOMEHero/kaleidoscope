# Boot and login behavior

The shared C core decides which set a gesture previews, how much of it is visible and whether the gesture commits. The platform adapters supply timing, randomness and input. Keep upstream checkouts intact. Prefer supported interfaces, then external extensions, then small build-time patches.

## Interaction

Start cursor drags on noninteractive space. Arm the camera after 300 ms of steady index pointing and show an indicator. Pause a running GRUB timeout on deliberate interaction and restart it afterward. Ordinary movement and menu navigation must not draw themes.

Render both themes live where feasible. Preserve each theme's own layout, animation, sound and controls through adapters. Use a snapshot when resources are constrained. Render previews without login side effects. Reveal the incoming side along a line perpendicular to the swipe. Reverse movement retracts it. Animate a release to completion or back to the original, and cancel on Escape or unexpected loss of tracking.

Boot and login use separate shuffle decks. Only complete sets share an ID across stages. The USB journal carries the boot deck. Linux keeps its login deck locally. Choosing a complete set at login updates the next USB selection. A standalone login preserves a standalone boot selection. If the previous boot selection was complete, a standalone login chooses a standalone boot theme when available.

## Login

The catalog supplies explicit links. A matching complete boot ID selects its SDDM theme and listed owner. A standalone boot draws uniformly from standalone SDDM themes and starts with no account. Without a readable handoff the same neutral rule applies. If only complete sets exist and no handoff is available, show the local appearance with no account.

An accepted swipe selects the incoming theme's listed owner or clears the account. A typed or selected user can change the appearance. Users without a theme keep the current appearance. A password is cleared on selection changes and blocks camera capture while present. Authentication remains with SDDM. See [ADR 0003](adr/0003-independent-themes.md).

## Hardware boundaries

Leave motherboard firmware, persistent EFI variables and the installed bootloader untouched. Develop on removable media. Keep keyboard navigation and cursor fallback independent of vision. Provide a camera disable option. Process frames in memory locally, never transmit or record them, and release the device before leaving each stage. Pre-boot video capture for 0bda:58c2 remains unproven.

## Delivery order

1. Local repositories, Nix flakes and the shared core.
2. Cursor-driven SDDM transitions.
3. Original SDDM theme adapters.
4. GRUB cursor input and rendering.
5. Shared persistence and login integration.
6. Linux camera tracking.
7. Pre-boot camera support, subject to available USB services.
8. NixOS integration.


## Integration boundaries

GRUB uses the loaded image device and requires a USB path. The SDDM preview accepts a mounted USB root as its only argument. The login package reads `KALEIDOSCOPE_STATE` as an explicit file path. Without an override each uses a separate file under `$XDG_STATE_HOME/kaleidoscope` on Linux. A missing external file disables boot synchronization. The local login deck remains independent.

The journal has a fixed header followed by two alternating 512-byte records. Each record has a sequence number, a selected set, a count, the remaining IDs and a CRC32. The reader chooses the newest intact record, filters obsolete IDs and restores the first set if necessary. The checksum detects damage. It cannot authenticate the contents. A person with the USB can influence the displayed appearance and preselected account. Authentication always belongs to SDDM.

The login build checks the configured account against SDDM's user model. Only the persistent login bar submits credentials to SDDM. Account and theme changes clear the field. During a pending login all screens stop accepting swipes. The preview keeps login disabled. A manually selected account without a matching set retains the current appearance for this session. Each greeter launch resolves the boot handoff again.

The opt-in module provides the Qt imports, device permissions and service configuration. A dedicated USB volume can supply the journal through a single-file bind mount. The host USB application chainloads the existing NixOS EFI loader. Building packages leaves the running system unchanged. See the [ASUS guide](guide.md) for activation boundaries and firmware limitations.
