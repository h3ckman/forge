# tools/design

One script, `check_system.py` (MPL-2.0), for Thingforge's design system ([`design/systems/`](../../design/systems/README.md), D-63):

```bash
python3 tools/design/check_system.py            # all three checks
python3 tools/design/check_system.py swift --only buttons,toggles
```

- **swift:** every SwiftUI and UIKit block in `design/systems/ios/` type-checks against the iOS 27.2 SDK.
- **tokens:** every value in `design/tokens/ios/` names its public source (the HIG or the SDK), and its aliases resolve.
- **clean:** nothing from Apple's UI kit is in git: no kit files, renders, kit-style names or kit-sourced values.

It needs Xcode with the iOS 27.2 SDK and the system Python 3. In a sandboxed shell, `swiftc` needs `-disable-sandbox` for SwiftUI's macros; the script passes it.
