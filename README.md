# NoDisTelegram — Distraction-Free OLED & Fast-Download Tweak for Telegram (iOS)

**NoDisTelegram** is a customized, open-source fork of [TGExtra](https://github.com/waruhachi/TGExtra) tailored for sideloaded **Telegram 13.3 for iOS** (arm64, iOS 15.0+, no jailbreak required). It compiles with pure Objective-C/Logos runtime swizzling (`internal` generator, zero CydiaSubstrate dependency).

---

## Custom Features Added

### Permanently Enabled Focus Controls
- **Block Global Channel Search:** Intercepts `contacts.search`, `channels.getChannelRecommendations`, and `channels.searchPosts` at the MTProto layer and returns empty TL responses—blocking global channel discovery completely **without touching any channels or chats you have already joined**.
- **Remove Mini Apps:** Blocks `bots.getPopularAppBots` and hides the **Apps / Mini Apps** search filter tab.

### Configurable in Settings (Misc Section)
- **OLED Dark Mode (`#000000`):** Turns Telegram's Night / Night Blue dark surfaces into true pure `#000000` black (ON by default).
- **Fast Download (No Premium):** Prioritizes `upload.getFile` and `upload.getCdnFile` MTProto requests and raises `NSURLSessionConfiguration.HTTPMaximumConnectionsPerHost` to `12` (ON by default).
- **Accent Color Picker:** Customize Telegram's accent color across 10 presets (**Default**, **Blue**, **Purple**, **Pink**, **Red**, **Orange**, **Green**, **Teal**, **Gold**, **Monochrome**).
- **Custom OLED Settings Header:** Monochrome cursive orbital starlight header (`Dharmtej`) with Credits and Disclaimer removed.

### Sideloading Fixes
- **App Group Container Fallback:** Hooks `NSFileManager -containerURLForSecurityApplicationGroupIdentifier:` so sideloaded builds never stall on a blank black screen.
- **Reliable Settings Triggers (iOS 15–27):** Scene-aware window hooks let you open Settings from anywhere in Telegram via:
  - **2-finger double-tap**
  - **3-finger long press**
  - **Shake your iPhone**

---

## Building from Source (macOS + Theos)

### Prerequisites
- macOS (Apple Silicon / arm64) with Xcode Command Line Tools (`clang`, `install_name_tool`, `codesign`, `python3`)
- [Theos](https://theos.dev/) with `iPhoneOS16.2.sdk` (or newer iOS SDK)
- `ipapatch` (`zxPluginsInject.dylib`) for sideloading compatibility
- A **decrypted** Telegram `.ipa` (tested on `ph.telegra.Telegraph-13.3-Decrypted.ipa`)

### 1. Compile `TGExtra.dylib`
```bash
export THEOS=/path/to/theos
make clean
make ARCHS=arm64 TARGET=iphone:clang:16.2:15.0 TARGET_CODESIGN=codesign TARGET_CODESIGN_FLAGS="-f -s -"
```

### 2. Inject into a Decrypted Telegram IPA
```bash
mkdir -p work && unzip -q ph.telegra.Telegraph-13.3-Decrypted.ipa -d work
APP="work/Payload/Telegram.app"

# Remove Watch bundle (incompatible with iPhone-only signing certs)
rm -rf "$APP/Watch"

# Embed TGExtra.dylib and localization bundle
mkdir -p "$APP/Frameworks"
cp .theos/obj/debug/TGExtra.dylib "$APP/Frameworks/TGExtra.dylib"
install_name_tool -id "@rpath/TGExtra.dylib" "$APP/Frameworks/TGExtra.dylib"
codesign -f -s - "$APP/Frameworks/TGExtra.dylib"
cp -R TGExtra.bundle "$APP/TGExtra.bundle"

# Inject @rpath/TGExtra.dylib into the main Telegram binary
insert_dylib --inplace --weak "@rpath/TGExtra.dylib" "$APP/Telegram"
codesign -f -s - "$APP/Telegram"

# Repack and apply ipapatch (fixes sideloaded launch black screen)
(cd work && zip -qr ../NoDisTelegram.ipa Payload)
ipapatch --input ../NoDisTelegram.ipa --inplace --noconfirm
```

---

## Sideloading Installation

1. Sign `NoDisTelegram.ipa` using your preferred signer (FlareStore, Feather, ESign, KravaSign, AltStore, or SideStore).
2. Install on your iPhone and log in normally.
3. Open **Settings** via **2-finger double-tap**, **3-finger long press**, or **shake**, customize **OLED Dark Mode**, **Fast Download**, or **Accent Color** under **Misc**, and tap the top-right **Apply** checkmark to restart Telegram.

---

## Disclaimer

Based on [waruhachi/TGExtra](https://github.com/waruhachi/TGExtra). Provided for personal customization and educational purposes. No decrypted `.ipa` files or copyrighted binaries are included in this repository.
