# Repository-wide AI and contributor instructions

## Mandatory ECC Shin rules

The authoritative ECC Shin Universal rules are maintained in `ECC-SHIN/`, extracted without editing their contents from `ECC-SHIN-UNIVERSAL-COMPLETE.zip`.

Before planning, reviewing, or changing any project file:

1. Read `ECC-SHIN/README.md`.
2. Read `ECC-SHIN/ECC-UNIVERSAL-MASTER-INSTRUCTIONS.md` in full.
3. Read the applicable documents under `ECC-SHIN/CORE/`, especially principles, execution, permissions, project management, security, and verification.
4. Follow any additional applicable installation, testing, source, and VANTA guidance in the extracted package.
5. If the extracted rules are missing, incomplete, or conflict, stop and report the exact issue rather than inventing replacement rules.

ECC Shin documents are the source of truth. Do not paraphrase them as a substitute for reading them. Keep the original ZIP in the repository as the immutable distribution source.

## Project-specific operating constraints

- Repository: `Truongpink/mi-band`; work on `main` only. Do not create branches.
- Ask the user for approval before each source/configuration change. Do not treat approval for one change as blanket approval for later changes.
- Inspect the actual repository state and relevant files before proposing or applying a change.
- Prefer the smallest change that satisfies the approved requirement. Avoid unnecessary dependencies and speculative refactors.
- Preserve existing working behavior, especially the iOS navigation, CoreBluetooth, Xiaomi protocol/authentication, and TrollStore IPA packaging paths.
- Do not run GitHub Actions, build, sign, release, flash, or OTA operations unless the user separately and explicitly authorizes that operation. Workflow files may be authored or updated without running them.
- Never commit credentials, provisioning profiles, private keys, Xiaomi auth keys, or other secrets.
- Report what was inspected, changed, verified, and what remains untested. Never claim a build or device test succeeded unless it actually ran and passed.

## Platform context

This repository targets an iOS application for Xiaomi Smart Band 9. Maintain the declared iOS deployment target and verify API availability before introducing platform-specific APIs. iOS public APIs do not provide general access to read another app's notifications; do not promise that behavior.

## GitHub link and attachment inspection

When a user shares a GitHub URL, identify and fetch the linked resource using the authorized GitHub connection. For Issues and Pull Requests, inspect relevant comments/reviews and extract attachment URLs. Attempt attachment retrieval using the exact attachment URL together with the exact source permalink. Open image bytes before claiming visual inspection; do not claim video inspection unless playback or frame extraction actually occurred. Distinguish REFERENCE FOUND, DOWNLOADED, VISUALLY INSPECTED, VIDEO INSPECTED, BLOCKED, and NOT TESTED. Follow `ECC-SHIN/CORE/GITHUB-LINKS-AND-ATTACHMENTS.md`; do not ask for a re-upload until the supported GitHub retrieval path has been attempted.
