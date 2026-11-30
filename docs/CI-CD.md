# CI and CD

## Continuous integration

`.github/workflows/ios-ci.yml` runs for pushes to `main` and pull requests targeting `main`. It runs on GitHub's `xcode-27` macOS runner and explicitly selects Xcode 27.1. The job caches Swift package data, resolves package dependencies, builds the app for the iOS Simulator, runs the unit and UI test targets, then boots a simulator, installs and launches the app, and captures a screenshot. The screenshot is uploaded as the `aislecue-launch-evidence` workflow artifact. CI does not use signing secrets, so pull requests can run without release credentials.

The project currently has no Swift packages or CocoaPods dependencies. The package-resolution and cache steps are retained so new Swift packages can be added without restructuring CI. The app's minimum deployment target is iOS 26.0; CI passes `IPHONEOS_DEPLOYMENT_TARGET=26.0` to align the test targets with the app while building and testing.

## TestFlight delivery

`.github/workflows/testflight.yml` runs when a `v*` tag is pushed and can also be started with **Actions → TestFlight delivery → Run workflow**. Use version tags such as `v1.0.1`. Tag releases use the version from the tag; manual runs accept a `marketing_version` input (default `1.0`). The workflow uses the GitHub run number and attempt for a unique build number.

The workflow uses Apple's built-in `xcodebuild` to archive and export the app, then Apple's `xcrun altool` to upload the IPA to App Store Connect/TestFlight. This avoids adding a third-party signing or upload dependency. It imports the distribution certificate into a temporary keychain, installs the App Store provisioning profile, and writes the API key only to temporary runner storage. A final `if: always()` cleanup step deletes the temporary keychain, key files, and installed provisioning profile, including after a failed archive or upload.

The app currently has bundle identifier `com.organizationName.Untitled20`. Before releasing, make sure that exact identifier is registered as an App ID and is the identifier in the App Store Connect app record and provisioning profile. If you use a different identifier, change it in the Xcode project and regenerate the matching profile before running this workflow. The profile must be an App Store distribution profile for this app and team.

## GitHub Actions secrets

Add these under the repository's **Settings → Secrets and variables → Actions → New repository secret**. The workflows read credentials only from these secret names; never commit the raw files or values.

| Secret | Expected format | How to create it |
| --- | --- | --- |
| `APPLE_TEAM_ID` | Apple Developer Team ID (typically 10 uppercase letters/numbers). | Find it in Apple Developer account membership details or App Store Connect account information. |
| `IOS_DISTRIBUTION_CERTIFICATE_P12_BASE64` | One-line Base64 encoding of an Apple Distribution `.p12` containing the certificate and private key. | In Apple Developer, create/download an Apple Distribution certificate; export the certificate and private key from Keychain Access as a password-protected `.p12`, Base64-encode it on macOS, remove line breaks, and save the result as the secret. |
| `IOS_DISTRIBUTION_CERTIFICATE_PASSWORD` | The password used when exporting that `.p12`. | Set this when exporting the certificate from Keychain Access and enter the same value as the secret. |
| `IOS_PROVISIONING_PROFILE_BASE64` | One-line Base64 encoding of an App Store distribution `.mobileprovision` profile. | In Apple Developer → Certificates, Identifiers & Profiles → Profiles, create/download an App Store distribution profile for the app's registered bundle identifier and the distribution certificate. Base64-encode the profile on macOS, remove line breaks, and save the result as the secret. |
| `APP_STORE_CONNECT_API_KEY_ID` | App Store Connect API key ID. | In App Store Connect → Users and Access → Integrations → App Store Connect API, create a key with a role that can upload builds (App Manager is suitable) and copy its Key ID. |
| `APP_STORE_CONNECT_ISSUER_ID` | UUID issuer ID shown with the App Store Connect API keys. | Copy the Issuer ID from the same Integrations page. |
| `APP_STORE_CONNECT_API_KEY_BASE64` | One-line Base64 encoding of the downloaded `.p8` private key. | Download the `.p8` when creating the App Store Connect API key (Apple only offers the download once), Base64-encode it on macOS, remove line breaks, and save the result as the secret. |

The certificate, profile, and API key must all belong to the same Apple Developer team. Do not put the certificate password or API private key in workflow YAML, the repository, or a pull request.

## Manual setup

1. Enable GitHub Actions for the public repository if Actions are disabled in repository or account settings. GitHub-hosted macOS runners must be permitted; CI uses the standard `xcode-27` runner label.
2. Enroll in the Apple Developer Program, register the app's bundle identifier, create the distribution certificate and matching App Store provisioning profile, and create the App Store Connect app record.
3. Create the App Store Connect API key and add all seven secrets listed above in repository settings.
4. Push a `vMAJOR.MINOR` or `vMAJOR.MINOR.PATCH` tag to upload a tagged release, or manually dispatch the workflow with the desired marketing version.

No signing credentials are needed for CI or pull requests. A TestFlight release cannot complete until the Apple signing assets, API key, app record, and GitHub Actions secrets are configured.
