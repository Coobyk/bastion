<img src="assets/icon.svg" width="64" height="64" alt="">

# Bastion

A desktop and Android GUI for managing SSH hosts and keys, written in
[Blood](https://blood-lang.org). The desktop interface is a native BloodUI
component tree (no web view); Android renders the same screens through
`pkg/ui`'s native Android surface.

Bastion carries its own built-in Blood backend: it parses and edits OpenSSH
config (`~/.ssh/config` + `~/.ssh/bast/config`), keeps host metadata in
`~/.config/bast/state.json`, manages keys, tunnels, and doctor checks directly.
No separate CLI, `ssh`, or `ssh-keygen` install is required: the SSH-2 client
(curve25519-sha256, ed25519 host keys, aes128-gcm, publickey auth, exec) and the
Ed25519 key generator are built in.

## Features

- **Hosts** — search, filter hidden hosts, sort (Smart / Label / Recent /
  Group), browse every host from `~/.ssh/config`, and inspect the full detail
  panel (hostname, user, port, auth, identity files, proxy jump, group, tags,
  environment, notes, source, managed flags). Actions: Connect (in-app native
  SSH session), Add, Edit, Favorite/Unfavorite, Hide/Unhide, Promote to
  Bast-managed, Forget known host, Delete.
- **Keys** — list keys with algorithm, fingerprint, comment, paths, managed
  status, and the hosts that reference them. Actions: generate ed25519/RSA,
  import, comment, install on host, export, promote, show public key, delete.
- **Tunnels** — named local/remote/socks forwards: add, list, remove (forwarding itself is not yet available in the built-in engine).
- **Doctor** — checks `~/.ssh` permissions, config Include, missing identity
  files, and keys, with one-click fixes.

## Requirements

- [Blood](https://github.com/anomalyco/blood) 0.0.23 (`blood --version`)
- Clang 16+ (Blood's C backend)

## Build and run

```sh
export PATH="$HOME/.blood/bin:$PATH"
export BLOOD_CC="$PWD/tools/bloodcc"   # drops -fno-gnu-inline-asm for pkg/ui
blood check
blood test
blood build bastion.main -o bastion
./bastion
```

`tools/bloodcc` is the small Clang wrapper needed because `pkg/ui`'s Linux C
sources use GNU inline assembly (`_deplibs` sections), which the compiler
driver disables by default. Override the compiler with `BLOOD_CLANG` if needed.

## CI and installers

`.github/workflows/ci.yml` builds Bastion on Linux, Windows and Android and uploads the
artifacts for every push and pull request:

| Platform | Artifact |
| --- | --- |
| Linux x86_64 | `bastion-linux-x86_64.tar.gz` |
| Windows x86_64 | `bastion-windows-x86_64-setup.exe` (Inno Setup), `bastion-windows-x86_64.msi` (WiX) |
| Android arm64 | `bastion-android-arm64.apk` |

Packaging sources live in `packaging/` (`packaging/windows/bastion.iss`,
`packaging/windows/bastion.wxs`, `packaging/macos/Info.plist`).

Pushing a `v*` tag publishes a GitHub Release with every artifact plus a
`SHA256SUMS.txt`:

```sh
git tag v0.1.0
git push origin v0.1.0
```

## Android

The Android port lives in the `android_app` workspace member (`blood` +
`ui.android` NativeActivity host). It runs the same Bastion interface in one
`libapp.so`, packaged as an arm64 APK with an adaptive launcher icon.

```sh
# libapp.so for arm64-v8a (needs ANDROID_NDK_HOME pointing at NDK r27+)
blood build bastion_android.android_main --emit cdylib --target android-arm64 -o android_app/libapp.so
# package + sign a debug APK (needs Android build-tools 35, platform 35 and a JDK)
./android_app/build_apk.sh android_app/libapp.so bastion-android-arm64.apk
```

The icon source is [assets/icon.svg](assets/icon.svg) (violet shield, terminal
prompt). Android uses an adaptive icon in `android_app/res/`, with PNG mipmaps
for older launchers.

## Layout

- `src/main.blood` — native window loop (BloodUI `NativeWindow` + input dispatch)
- `src/state.blood` — app state, messages, update logic, focus/input helpers
- `src/view.blood` — the whole desktop UI as a [BloodUI](https://github.com/Mail-0/BloodUI) `Div` tree
- `src/view_ui.blood` — retained `pkg/ui` view used by the Android member
- `src/local.blood` — built-in backend (SSH config, keys, tunnels, doctor)
- `src/ssh.blood`, `src/keys.blood` — native SSH-2 client and ed25519 keys
- `src/model.blood` — JSON parsing for hosts, keys, and doctor output
- `src/theme.blood` — palettes (bast.sh midnight + lavender)
- `src/model_tests.blood`, `src/ui_tests.blood`, `src/e2e_tests.blood` — parser, render, and end-to-end tests

Created in [T3 Code](https://t3.codes).
