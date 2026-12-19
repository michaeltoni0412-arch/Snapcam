# SnapCam

A small native iOS camera app built with SwiftUI and AVFoundation.

## Features
- Take photos
- Record video with microphone audio when permission is granted
- Switch between front and back cameras
- Save captures to the Photos library

## Build an unsigned IPA with GitHub Actions
1. Create a GitHub repository named `SnapCam`.
2. Upload the contents of this project to the repository root (including the `.github` folder).
3. Open the repository's **Actions** tab.
4. If prompted, enable GitHub Actions.
5. Run **Build SnapCam IPA** using **Run workflow**, or push a commit to `main`.
6. When the workflow completes, open its run and download the `SnapCam-unsigned-IPA` artifact.
7. Import the IPA into your signing tool and sign it with a certificate you are authorized to use.

The workflow creates an **unsigned** IPA. It does not include a certificate or bypass Apple's signing rules.
