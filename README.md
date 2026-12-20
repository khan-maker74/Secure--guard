# Secure Guard — iPhone starter

This is the first local SwiftUI version of a personal security dashboard.

## Included
- Email account security checklist
- Apple Passwords security checklist (does not collect passwords)
- WhatsApp linked-device and two-step verification checklist
- iPhone privacy and update checklist
- Dark-web exposure guidance
- On-device saved check statuses
- Local notification when you mark a check as needing attention

## Important limitations
This starter is not a background monitoring service. It cannot inspect WhatsApp messages, read other apps' data, access saved passwords, or continuously scan the dark web. iOS sandboxing prevents ordinary apps from doing those things. Actual breach monitoring needs a reputable breach-data provider and a privacy-preserving integration; real-time email/account sign-in monitoring needs supported provider APIs and your explicit authorization.

## Build on iPhone
You need a Mac with Xcode to compile and install a native SwiftUI app:
1. Create a new iOS App project in Xcode named `PersonalSecurityMonitor`.
2. Choose SwiftUI and Swift.
3. Replace the generated app source with `PersonalSecurityMonitor.swift`.
4. Set the deployment target to iOS 17 or later.
5. Run on your own iPhone from Xcode.

The app requests notification permission when first opened. No account credentials are requested or transmitted.
