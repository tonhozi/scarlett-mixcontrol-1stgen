# Scarlett 18i8 local source review

Reviewed on December 6, 2026, for the connected Scarlett 18i8 1st Gen
(`1235:8014`) on Apple silicon macOS 27.2.1.

Upstream: <https://github.com/MarecekW/scarlett-mixcontrol-1stgen>

Reviewed upstream commit: `114f2b3d1e4d2f5b8b7846e7dc3e1f5124a4ca8e`.

Fork: <https://github.com/tonhozi/scarlett-mixcontrol-1stgen>.

## Source and build review

The Swift package has no third-party package dependencies, binary targets,
build plugins, or package-manager install hooks. The app links Apple system
frameworks and Swift runtime libraries. The packaging scripts build locally,
assemble files under `build/`, generate the icon, and sign with a local ad-hoc
signature. They do not require root, install a driver, disable SIP, or change
Gatekeeper settings.

The source review covered the package manifest, build/release scripts and
workflow, application startup, update and login-item behavior, file access,
USB transport, device profiles, protocol commands, state restoration,
presets, and UI call sites that reach those operations. No credential access,
shell execution in the app, telemetry, firmware updater, or suspicious payload
was identified. This is a source review and limited hardware smoke test, not
a guarantee that every control is correct or a formal security certification.

Upstream's only network client checks public GitHub release metadata. This
fork removes that network request. Launch-at-login registration exists but is
only requested by an explicit Settings toggle; it was not enabled.

## Findings and changes in this fork

1. **Automatic restoration could overwrite a live mix.** Startup and reconnect
   no longer reapply saved routes, mixer gains, source assignments, or the
   compact-model pinned DAW layout. Hardware reads supply the mixer display;
   saved names and valid link metadata may be restored without USB writes.
2. **Hardware writes need a default boundary.** Each USB device handle starts
   with a locked, thread-safe write gate. The GUI opens with hardware controls locked. Enabling controls allows future user edits and does not replay saved
   settings. A reconnect creates a newly locked handle. Snapshot import is
   also blocked while controls are locked.
3. **Concurrent USB access was uncoordinated.** Reads and writes now share a
   per-device transfer lock. Locking controls waits for an in-flight write
   and blocks queued writes that have not acquired the gate.
4. **An exposed monitor-mono command has a documented firmware-hang risk.**
   The transport rejects that command even if the write gate is enabled.
5. **The CLI included unsafe diagnostic writes and 8i6-specific labels.**
   The CLI in this fork contains only read-only diagnostics. In particular,
   `test-route`, `probe-output`, setters, and flash-save commands are absent.
   Upstream's `test-route` would target Phones 2 L on an 18i8, not S/PDIF L:
   <https://github.com/MarecekW/scarlett-mixcontrol-1stgen/issues/14>.
6. **Gain encoding could trap on invalid numeric input.** Non-finite gains
   now encode as silence, and very large finite gains are clamped before
   conversion to an integer. Sample-rate writes accept only the four rates
   advertised by this device family.
7. **Read lengths were assumed instead of checked.** The transport now checks
   actual transfer lengths. The attached 18i8 returned a one-byte matrix
   source selector; that getter now requests one byte rather than treating a
   padded second byte as device data.
8. **The original bundle identifier shared upstream preferences.** This build
   uses `dev.tonhozi.ScarlettMixControl`, keeping its preferences separate.

## Verification

- `swift test`: **15 tests passed**, zero failures. Eleven existing device
  profile tests plus four regression tests cover the write gate and gain
  conversion boundaries. Tests do not send USB writes.
- Release GUI and diagnostic CLI compiled locally with Apple Swift 6.4.2.
- `codesign --verify --deep --strict`: passed for the assembled app.
- `otool -L`: only Apple frameworks and system/Swift runtime libraries.
- GUI process launched successfully from `build/Scarlett MixControl.app`.
- The running app had no open network sockets when checked.
- Read-only diagnostics received replies for 18 matrix source selectors,
  144 matrix gain cells, six analog output gain/mute stages, clock, rate,
  sync status, and master mute. Live input and mix meters returned data.
- The unit reported internal clock, 48,000 Hz, and locked sync.
- Raw before/after launch snapshots were **identical** for those readable
  settings. Files are local-only under `build/audit/`.
- Negative CLI checks rejected `test-route`, `probe-output all`,
  `set-route spdif-l daw1`, `save`, and `audit-state --enable-writes`.
- Visual GUI inspection passed after the Mac was unlocked: the window shows
  Scarlett 18i8 1st Gen, Connected via USB, clock locked, firmware descriptor
  1100, and a locked hardware-access icon. Editing, reset, and flash-save controls are
  disabled. The app was left on the Mixer page with hardware writes locked.

No hardware edit, flash save, firmware update, audio-device default change,
or login-item registration was performed. The app remains in its default
read-only mode.

## Limits and unresolved behavior

The snapshots establish that the readable fields did not change during this
launch. They do not establish audible correctness, routing correctness, or
full MixControl feature parity. Output and USB capture routing readback is
not treated as trustworthy by this fork and is excluded from the comparison.

The 18i8 profile currently exposes 14 USB capture destinations, while the
Linux first-generation driver models 18. The attached Mac also reports 14
inputs. This review did not resolve the discrepancy or change capture
configuration. The app's reset recipe is consequently not a validated
restoration of this unit's factory configuration.

There is also an unresolved protocol cross-check: the Linux driver's matrix
gain control selector is `0x00`, whereas this application's gain reads and
writes use `0x01`. Receiving a USB reply does not prove that a write would
produce the intended gain. No matrix write was used to resolve this.

Linux reference:
<https://github.com/torvalds/linux/blob/master/sound/usb/mixer_scarlett.c>.

Upstream reports further 18i8 behavior requiring validation:

- Mono/stereo behavior after choosing Keep settings:
  <https://github.com/MarecekW/scarlett-mixcontrol-1stgen/issues/16>.
- Missing capture inputs and pad/monitor controls:
  <https://github.com/MarecekW/scarlett-mixcontrol-1stgen/issues/17>.
- Channel mute/solo affects multiple mixes in the current design:
  <https://github.com/MarecekW/scarlett-mixcontrol-1stgen/issues/23>.

The current result is suitable for read-only observation. Full hardware
control, factory reset, snapshot restoration, and flash persistence require
separate functional validation before relying on them for a session.

## Reproduce

```sh
swift test
./scripts/make-app.sh
swift build -c release --product scarlett-cli
mkdir -p build/audit
.build/release/scarlett-cli audit-state > build/audit/before-launch.json
open "build/Scarlett MixControl.app"
.build/release/scarlett-cli audit-state > build/audit/after-launch.json
diff -u build/audit/before-launch.json build/audit/after-launch.json
```

The executable SHA-256 from the initial audited build, before the interface redesign:
`43e60ab6ba93c09ad144c7120c19a3436ca5a8c4f587b686738f715583526233`.
