# EchoLog Production Checklist

## Release Identity

- Set Android `applicationId` in `android/app/build.gradle.kts`
- Set iOS/macOS bundle identifiers in platform project files
- Confirm app name and icon assets for each platform

## Security and Privacy

- Publish a privacy policy that explains notification data handling
- Verify no notification payload logs are enabled in release builds
- Keep signing keys and credentials out of version control

## Build and Signing

- Configure `android/key.properties` from `android/key.properties.example`
- Verify upload keystore path and alias
- Generate Android release artifact:
  - `flutter build appbundle --release`
- Generate iOS release artifact from Xcode with distribution signing

## Validation

- Run static checks:
  - `flutter analyze`
  - `flutter test`
- Perform manual QA on at least one physical Android device
- Validate notification listener onboarding and OEM battery/autostart flows

## Release Operations

- Update version in `pubspec.yaml`
- Tag release in git
- Publish release notes and known limitations
