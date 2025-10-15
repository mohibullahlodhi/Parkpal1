# ParkPal

This repository contains the ParkPal Flutter app.

Quick start

1. Install Flutter and required SDKs: https://flutter.dev
2. From project root run:

   flutter pub get
   flutter run

Firebase

This project uses Firebase. Ensure you have the appropriate `google-services.json` and `GoogleService-Info.plist` files configured for Android/iOS. Also initialize Firebase before running (the app already calls `Firebase.initializeApp()` in `main.dart`).

Contributing

- Make feature branches for non-trivial changes, e.g. `feature/add-parking-ui`.
- Commit small, focused changes and include meaningful commit messages.

How to push to your GitHub remote (PowerShell)

1. Initialize the repo if needed: `git init`
2. Create a branch and commit your changes:
   - `git checkout -b feature/add-parking-ui`
   - `git add .`
   - `git commit -m "Polish AddParkingSpot UI and add README/.gitignore"`
3. Add remote and push:
   - `git remote add origin https://github.com/mohibullahlodhi/Parkpal1.git`
   - `git push -u origin feature/add-parking-ui`

Security

Use Git Credential Manager or `gh auth login` to avoid embedding tokens in commands. Avoid storing PATs in shell history.
# parkpal1

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
