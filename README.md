# Phrasebook

A silent quick-input launcher for Mac. Drive it with a cheap Bluetooth HID ring (FiKavi or any TikTok-style remote) or with a global hotkey when the ring is not in reach. Hit the hotkey, scroll with the ring, paste at the cursor.

Built for the moments you cannot talk: baby sleeping on you, partner on a call, a quiet room. Three sources of phrases:

1. Top phrases extracted from your Wispr Flow SQLite database (last 30 days)
2. Manually authored snippets organized in groups
3. A "Bữa Cơm" group of Southern Vietnamese phrases for talking with your in-laws, with optional audio playback through AirPods

## Run it

```bash
git clone https://github.com/th3quietloop/phrasebook-mac.git
cd phrasebook-mac
xcodegen generate
open Phrasebook.xcodeproj
```

Build and run in Xcode 16. Requires macOS 14 or newer. Swift 6 with strict concurrency.

If you do not have xcodegen, `brew install xcodegen` first.

## First run

1. Phrasebook lives in the menu bar. Click the icon to see the menu.
2. Press `Cmd + Option + Space` to summon the overlay (configurable in Settings → Hotkey).
3. Grant Accessibility access when prompted. The app will not be able to read ring keystrokes or paste at the cursor without it.
4. Pair your TikTok ring as a Bluetooth keyboard in System Settings.

## Controls

| Action | Keyboard | Ring |
| --- | --- | --- |
| Scroll up | Up arrow | Volume Up |
| Scroll down | Down arrow | Volume Down |
| Paste selected | Return | Camera Shutter (or F15 if your ring is in F15 mode) |
| Play audio (Bữa Cơm only) | Long-press Return for 250ms | Long-press Shutter for 250ms |
| Dismiss | Escape | (open another way and walk away) |

While the overlay is open, the system volume keys are intercepted. They go back to controlling system volume the moment the overlay closes.

## Wispr Flow import

Settings → Wispr Import → "Import top phrases from Wispr Flow."

Phrasebook looks for a sqlite file in:
- `~/Library/Application Support/Wispr Flow/`
- `~/Library/Application Support/WisprFlow/`
- `~/Library/Application Support/Wispr/`

It picks the most likely transcripts table by column name (text, transcript, content, body, message, asr, result), pulls everything from the last 30 days, tokenizes, drops a stopword list, computes 1, 2, 3-gram frequencies, and shows the top 100. Tick the ones you want, hit Import. They land in a "From Wispr" group.

If the database is not where Phrasebook looked, the UI shows you exactly which paths it tried.

## Bữa Cơm starter set

The app ships with 25 Southern Vietnamese phrases for dinner-table conversation:

1. Con chào Mẹ — Hi Mom
2. Con chào Ba — Hi Dad
3. Cảm ơn Mẹ — Thank you Mom
4. Cảm ơn Ba — Thank you Dad
5. Ngon quá — Very tasty
6. Con no rồi — I am full
7. Cho con xin một chút — Can I have a little
8. Mẹ ăn cơm chưa — Have you eaten yet, Mom
9. Mời Mẹ ăn cơm — Please eat, Mom
10. Mời Ba ăn cơm — Please eat, Dad
11. Để con phụ — Let me help
12. Để con rửa chén — Let me wash the dishes
13. Cho con thêm một chút — A little more please
14. Con thương Mẹ — I love you, Mom
15. Con thương Ba — I love you, Dad
16. Mẹ nấu ngon quá — Mom cooks so well
17. Cho con miếng nữa — Another piece please
18. Con xin lỗi — I am sorry
19. Dạ — Yes (polite)
20. Dạ không — No (polite)
21. Mẹ uống nước không — Want some water, Mom
22. Để con lấy — Let me get it
23. Em bé đang ngủ — The baby is sleeping
24. Con dìa rồi — I am back
25. Hẹn gặp lại Mẹ — See you again, Mom

The bundled `.m4a` files are empty placeholders. Record real audio in Settings → Bữa Cơm.

## Tech notes and decisions

- Swift 6 strict concurrency throughout. `@preconcurrency` imports for CoreGraphics, CoreFoundation, and AppKit at the seams where C and Objective-C types like `CGEvent`, `CFMachPort`, and `NSEvent` cross actor boundaries.
- The overlay is an `NSPanel` subclass with `.nonactivatingPanel` and `.statusBar` level so the focused app keeps its cursor focus. Pasting uses `CGEvent` to synthesize Cmd-V at the system tap.
- The ring listener is a `CGEventTap` on the session level. While the overlay is visible, it consumes Volume Up, Volume Down, and the shutter so the system does not also process them. When the overlay hides, the consume flag flips off and volume keys go back to normal.
- Long-press detection runs in the listener: if the shutter is held 250ms or longer before release, the long-press handler fires and plays audio instead of pasting.
- The phrase database is a single SQLite file at `~/Library/Application Support/Phrasebook/phrasebook.sqlite`, accessed via GRDB.swift.
- Hotkey registration uses [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts) by Sindre Sorhus.

## Calls and tradeoffs made during the build

- **Open-source ring HID library not used.** A `CGEventTap` on the main session is enough to receive whatever the OS-paired ring is already sending as a generic HID keyboard. No custom IOKit pairing or Core Bluetooth handshake.
- **Volume keys are intercepted only while the overlay is visible.** When you dismiss it, the consume flag flips back. This was the cleanest way to keep system volume working everywhere else without a privileged daemon.
- **App is a `LSUIElement`.** Menu bar only, no Dock icon, no main window. Settings are opened on demand and the activation policy switches to `.regular` while open, then back to `.accessory`.
- **App is not sandboxed.** A sandboxed app cannot read another app's `Application Support` directory, which kills Wispr import. App also needs to listen to global keystrokes via `CGEventTap`, which sandbox does not allow.
- **Code signing is ad-hoc.** Set your team in Xcode if you want hardened runtime + notarization for distribution. The unsigned debug build runs fine for personal use.
- **Audio files ship empty.** Record your own in Settings → Bữa Cơm. Empty `.m4a` files are detected at runtime (file size below 1KB) and the UI shows "Record your own" instead of a play button.
- **Anthropic "Polish" button** mentioned in the brief is not wired up in v1. It will live on the phrase editor card and call Claude with a preferred-voice prompt. Adding it later is one button + one network call.
- **Bữa Cơm romanization** is a rough Anglophone phonetic guide, not IPA and not Vietnamese pinyin. Russell will replace it with his own pronunciations alongside the audio.

## File layout

```
Phrasebook/
├── PhrasebookApp.swift
├── AppDelegate.swift
├── Info.plist
├── Phrasebook.entitlements
├── MenuBar/
│   └── StatusMenuController.swift
├── Overlay/
│   ├── OverlayPanel.swift
│   ├── OverlayWindowController.swift
│   ├── PhraseGridView.swift
│   └── PhraseRow.swift
├── Input/
│   ├── HotkeyManager.swift
│   ├── RingListener.swift
│   └── KeyMapper.swift
├── Phrases/
│   ├── Phrase.swift
│   ├── PhraseGroup.swift
│   ├── PhraseStore.swift
│   ├── BuaComSeed.swift
│   └── WisprImporter.swift
├── Audio/
│   └── PhrasePlayer.swift
├── Insertion/
│   └── TextInserter.swift
├── Settings/
│   ├── SettingsWindow.swift
│   ├── PhraseEditor.swift
│   └── ImportView.swift
└── Resources/
    ├── Assets.xcassets
    └── BuaComAudio/        (25 empty .m4a placeholders)
```

## License

MIT. See LICENSE.
