# Mi Band 9 for iOS

iOS companion app for Xiaomi Smart Band 9, built with SwiftUI, MapKit and CoreBluetooth.

## Build a TrollStore IPA

1. Open **Actions → Build TrollStore IPA**.
2. Select the `main` branch and run the workflow manually.
3. Download the `BandNav-TrollStore-IPA` artifact.
4. Extract `BandNav-TrollStore.ipa` from GitHub's artifact ZIP and install it with TrollStore.

The workflow builds for iOS 16.0 or later, disables Xcode code signing, packages the app under `Payload/MiBand.app`, validates the IPA archive structure, and uploads the IPA as an artifact. It does not require an Apple Developer certificate, provisioning profile, or signing secrets.

**Important:** a successful build and valid IPA archive do not by themselves prove installation or runtime behavior on a physical iPhone. Confirm installation with TrollStore on the target device.

## ECC Shin — repository-wide development rules

This repository uses **ECC Shin Universal** as its mandatory development process.

- Read [AGENTS.md](AGENTS.md) before any repository work.
- The authoritative rules are stored in [ECC-SHIN/](ECC-SHIN/).
- GitHub Copilot must follow [.github/copilot-instructions.md](.github/copilot-instructions.md).
- The original distribution archive `ECC-SHIN-UNIVERSAL-COMPLETE.zip` is retained unchanged.
- The one-time extraction workflow has been removed; do not reinstall or regenerate the rules directory through CI.

All changes require the approvals and verification described by ECC Shin. Do not run builds or workflows without separate user authorization.
