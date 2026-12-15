# Face ID

The system's check that the person holding the device is its owner, by face (Face ID), fingerprint (Touch ID) or, as a fallback, the device passcode.

**SwiftUI:** LocalAuthentication's `LAContext` (`canEvaluatePolicy(_:error:)`, `evaluatePolicy(_:localizedReason:)`, `biometryType`), called from a button's action or a `.task`; Keychain items protected with `SecAccessControlCreateWithFlags` (`.biometryCurrentSet`, `.userPresence`). **UIKit:** the same framework. **Roles:** none: the system draws the Face ID prompt; your screen keeps its own colours behind it.

## When to use
- To protect something sensitive that's already on the device, at the moment it's used: revealing a stored printer API key, or (if the reader turns it on) controlling a printer remotely. Ask only when the reader is about to see or do that thing.
- Offer it as an option in Settings, explained by a footer (convention 10), not as a wall at launch. Thingforge has no account and nothing to lock by default (D-24).
- Prefer protecting the Keychain item itself (`SecAccessControl`) over a yes-or-no gate: then the secret can't be read without the check.
- Always offer the passcode as a fallback (`.deviceOwnerAuthentication`), so people without Face ID set up, or wearing a mask, can still get in.
- Never call it "Face ID" when the device has Touch ID or Optic ID: read `biometryType` and name the right one, or say "unlock".
- Not for confirming destructive actions (use a confirmation dialog) or for anything the printer itself must check.

## How it works
- The app declares why it uses Face ID in `NSFaceIDUsageDescription` (Info.plist). iOS asks the reader once whether the app may use Face ID.
- `canEvaluatePolicy` says whether biometrics (or the passcode) are available; `biometryType` says which (`.faceID`, `.touchID`, `.opticID`, `.none`).
- `evaluatePolicy` shows the system prompt with your reason ("Show the printer's API key"), scans, and returns success or an error (cancelled, fallback chosen, locked out, not enrolled).
- With `.deviceOwnerAuthentication`, failed or unavailable biometrics fall back to the passcode inside the same prompt. With `.deviceOwnerAuthenticationWithBiometrics`, you get an error and must offer your own fallback (`localizedFallbackTitle`).
- A Keychain item with `.biometryCurrentSet` asks for Face ID when read and becomes unreadable if enrolled faces change.
- **What the system draws:** the Face ID glyph animation and its small prompt near the top of the screen; Touch ID shows a centred alert. Never draw your own glyph or prompt.
- **iPhone and iPad:** iPads have Face ID or Touch ID (in the top button); `biometryType` tells you which. The prompt appears over the window that asked.

## How it appears and leaves
- The Face ID prompt fades and scales in near the Dynamic Island, the glyph spins while scanning, then turns into a check (success) or shakes (failure) and fades out.
- Don't show a spinner or a sheet of your own around it; keep the screen as it was and reveal the protected thing when it succeeds.
- **Haptic:** the system plays a success or failure haptic.
- **Reduce Motion:** the glyph's spin and shake become simple fades.

## Accessibility
- VoiceOver announces the prompt and its reason; keep the reason a short sentence that says what will be shown or done.
- People who can't use Face ID (or have Require Attention off) still get the passcode fallback; never lock them out.
- The button that triggers the check has a plain label ("Show API Key"), not "Authenticate".
- Dynamic Type and contrast are handled by the system prompt.

## SwiftUI and UIKit
Revealing a stored API key after Face ID, with the passcode as a fallback and the right name for the sensor:

```swift
import LocalAuthentication
import SwiftUI

struct RevealAPIKeyExample: View {
    @State private var revealed = false
    @State private var message: String?

    private var unlockName: String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
        switch context.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        default: return "Passcode"
        }
    }

    var body: some View {
        Form {
            Section {
                LabeledContent("API key", value: revealed ? "stored-key" : "••••••••")
                if !revealed {
                    Button("Show API Key with \(unlockName)") {
                        Task { await reveal() }
                    }
                }
            } footer: {
                if let message { Text(message) }
            }
        }
    }

    private func reveal() async {
        let context = LAContext()
        context.localizedCancelTitle = "Not Now"
        do {
            revealed = try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Show the printer's API key")
        } catch let error as LAError where error.code == .userCancel {
            message = nil
        } catch {
            message = "Couldn't unlock. Try again."
        }
    }
}
```

Protecting the Keychain item itself, so it can't be read without Face ID or the passcode:

```swift
import Foundation
import LocalAuthentication
import Security

enum ProtectedPrinterKey {
    static func save(_ key: Data, account: String) -> OSStatus {
        guard let access = SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, .userPresence, nil) else {
            return errSecParam
        }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "app.thingforge.printer",
            kSecAttrAccount as String: account,
            kSecAttrAccessControl as String: access,
            kSecValueData as String: key,
        ]
        SecItemDelete(query as CFDictionary)
        return SecItemAdd(query as CFDictionary, nil)
    }

    static func read(account: String) -> Data? {
        let context = LAContext()
        context.localizedReason = "Connect to your printer"
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "app.thingforge.printer",
            kSecAttrAccount as String: account,
            kSecUseAuthenticationContext as String: context,
            kSecReturnData as String: true,
        ]
        var result: CFTypeRef?
        return SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess ? result as? Data : nil
    }
}
```
