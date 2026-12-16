
## [0.0.9] - 2026-12-16

### Added
- Added OSI-approved Apache License 2.0 (`LICENSE`).

---

## [0.0.8] - 2026-12-03

### Added
- Android: Camera UI rebuilt with Jetpack Compose, with logic moved into a ViewModel.
- Android: Capture and gallery errors now show a message instead of failing silently.
- iOS: Capture button turns grey while a photo is being taken, and repeated taps are ignored.
- Exported `CamerapackErrorCodes` constants for the native error codes.

### Fixed
- Android: Front-camera photos are mirrored exactly once, so the saved image matches the preview.
- Android: All EXIF orientation values are now handled, and a crash on undecodable images is fixed.
- iOS: Front-camera photos now match the mirrored preview, keeping the original resolution and file size.
- iOS: Fixed the camera view not recovering after switching between front and back cameras.
- iOS: Photos are now captured as JPEG, so the saved `.jpg` is a real JPEG and not HEIC.

### Changed
- Android: Removed the unused `RECORD_AUDIO` permission request.
- Android: Replaced the XML layout, DataBinding, AppCompat, Material and ConstraintLayout dependencies with Compose and updated AndroidX libraries.
- iOS: Camera UI updated to match Android (full-screen preview, ring-style capture button, gallery on the left, flip on the right).
- Example app migrated from `package:flutter/material.dart` to `package:material_ui`.
- Updated README.md with full usage examples, error codes, and clearer documentation.
- Code cleanup and refactoring.


---

## [0.0.7] - 2026-01-19
### Added

- iOS: Added persistent button visibility when switching between front and back cameras.

- iOS: Improved flash toggle functionality for rear camera.

- iOS: Enhanced UI layout handling for dynamic orientation and device rotation.

- Android & iOS: Optimized image capture flow with smoother transition between camera states.

### Fixed

- Fixed issue where camera control buttons disappeared after flipping the camera.

- Fixed minor layout inconsistencies in CameraViewController.

- General stability and performance improvements across both platforms.

### Changed

- Updated README.md with full usage examples and clearer documentation.

- Code cleanup and UI refactoring for improved maintainability.

---

## [0.0.6] - 2025-05-26
### Changed
- Updated Readme.

---

## [0.0.5] - 2025-05-26
### Added
- iOS: Support for image capture without compression.
- iOS: Integration with `UIImagePickerController` for optional gallery capture fallback.
- iOS: `onImageCaptured` callback now returns uncompressed image file path.

### Changed
- iOS: Internal image saving logic refactored to use `imageData.write(to:)` for full-quality preservation.

---

## [0.0.4] - 2025-04-30
### Added
- Flash toggle support for native camera screens on both Android and iOS.
- Automatically updates the flash icon based on current flash state.

### Changed
- Internal refactoring for better flash control and UI feedback.

---

## [0.0.3] - 2025-04-18
### Added
- iOS support for picking images from the gallery.
- Improved camera preview UI for better user experience on both Android and iOS.

### Fixed
- Minor bug fixes and performance improvements.
- Fixed an issue where the camera feed was not displaying properly on certain devices.

---

## [0.0.2] - 2025-04-15
### Added
- Initial implementation of the `camerapack` plugin.
- Support for capturing photos using native Android and iOS cameras.
- Support for flipping between front and back cameras.
- Gallery image picker support on Android.

### Fixed
- Updated plugin metadata (description, license, homepage).

---

## [0.0.1] - 2025-04-10
### Added
- Initial release of the `camerapack` plugin with basic camera functionality (Android and iOS).
