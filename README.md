# Claude Code Status Float

A macOS menu bar app that shows Claude Code session status as a compact floating window. Detects whether Claude Code is actively running or waiting, and displays the current session duration.

## What It Does

- Sits in the macOS menu bar as `CC`
- Shows a 90×56px floating status capsule
- Color-coded by status (Gemini-inspired palette): Running (blue), Waiting (yellow), Thinking (purple), Done (green)
- Displays session status and elapsed time
- Detects status from process probing, session files, and Accessibility window titles
- All observations stay local — no terminal output is stored

## Run

```bash
swift run ClaudeCodeStatusFloat
```

The app appears in the macOS menu bar as `CC`. Use the menu to show or hide the floating panel, request Accessibility permission, toggle launch at login, or quit.

When rebuilding during development, quit the existing `CC` menu bar app before running again so macOS does not show an older executable.

## Checks

This local Command Line Tools install does not expose XCTest/Swift Testing, so the core behavior checks are packaged as a small executable:

```bash
swift run ClaudeCodeStatusCoreChecks
```

The checks cover offline detection, waiting-word detection, stale detection, missing Accessibility permission, and status duration handling.

## Notes

- macOS-only.
- Requires Swift 6.0+.
- Accessibility permission is used for window titles and app/window status only.
- If Claude Code is running but Accessibility is not granted, the panel still reports an active process and asks for permission to improve project/window details.
- Screen Recording permission is not requested.
- Launch at Login works when the executable is run from an app bundle; direct `swift run` development launches may not be registerable by macOS.
- All file paths are derived from `NSHomeDirectory()`, so the app automatically adapts to the current user.

## License

MIT
