# 📸 camerapack

`camerapack` is a Flutter plugin that opens a **native camera screen** (iOS and Android), captures a photo with the **front or back camera**, and returns the **image file path** to Flutter. It can also pick an image from the **gallery**.

![Camera UI](https://raw.githubusercontent.com/Raghupra28/camerapack/master/assets/camera_ui.png)

## 🚀 Features

- 📷 Launch a native camera screen (Android & iOS)
- 🔄 Switch between front and back cameras
- ⚡ Flash toggle on the back camera (Android & iOS)
- 🪞 Front-camera photos match the mirrored preview
- 📁 Returns the image file path to Flutter
- 🖼 Pick images from the gallery
- 🧭 Full-screen camera UI (Jetpack Compose on Android)
- 🔌 Communication through Flutter platform channels

## 📱 Platform Support

| Platform | Support |
|----------|---------|
| Android  | ✅       |
| iOS      | ✅       |

## 🔧 Installation

```yaml
dependencies:
  camerapack: ^0.0.8
```

```bash
flutter pub get
```

## 🛠 Usage

```dart
import 'package:camerapack/camerapack.dart';
```

### 📷 Capture an Image

```dart
final camerapack = Camerapack();

try {
  // isfront: true = front camera, false = back camera
  final String? path = await camerapack.captureImage(isfront: false);

  if (path != null) {
    // Use the image path (display, upload, etc.)
  }
  // path == null means the user closed the camera
} on PlatformException catch (e) {
  debugPrint('Capture failed: ${e.code} - ${e.message}');
}
```

### 🖼 Pick an Image from Gallery

```dart
try {
  final String? path = await camerapack.pickFromGallery();

  if (path != null) {
    // Use the image path
  }
  // path == null means the user closed the gallery
} on PlatformException catch (e) {
  debugPrint('Gallery failed: ${e.code} - ${e.message}');
}
```

> 💡 The returned file is stored in a temporary or cache directory. Copy it to a permanent location if you need to keep it.

## ⚠️ Error Handling

If the user cancels the camera or the gallery, the plugin returns `null` and does not throw. Every other failure is thrown as a `PlatformException`.

| Code | Platform | Meaning |
|------|----------|---------|
| `CAMERA_CANCELED` | Android, iOS | User closed the camera (the plugin returns `null`) |
| `PICKING_CANCELED` | Android, iOS | User closed the gallery picker (the plugin returns `null`) |
| `CAPTURE_FAILED` | iOS | Camera setup or capture failed, including denied camera permission |
| `PICKING_FAILED` | iOS | The selected gallery image could not be read |
| `FILE_SAVE_FAILED` | iOS | The selected gallery image could not be saved |
| `FILE_PATH_ERROR` | Android | The selected gallery image could not be copied |
| `ALREADY_ACTIVE` | iOS | Another camera or gallery operation is already running |
| `INVALID_ARGUMENTS`, `INVALID_POSITION`, `VIEW_CONTROLLER_UNAVAILABLE` | iOS | Invalid call arguments or no available view controller |

> 💡 On Android, a denied camera permission closes the camera screen, so the plugin returns `null`. On iOS it throws `CAPTURE_FAILED`.

## 🧪 Full Flutter Example

Add the example's dependencies:

```bash
flutter pub add material_ui permission_handler
```

`permission_handler` is optional, because the camera screen also asks for the camera permission itself.

> 💡 `package:flutter/material.dart` is deprecated since Flutter 3.47 in favor of `package:material_ui/material_ui.dart`. On older Flutter versions, use the old import instead.

```dart
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:camerapack/camerapack.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _camerapack = Camerapack();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  String? imagePath;
  bool isLoading = false;

  // Capture image
  Future<void> _captureImage() async {
    if (isLoading) return;
    setState(() => isLoading = true);

    try {
      // Android camera permission
      if (Platform.isAndroid) {
        final status = await Permission.camera.request();
        if (!status.isGranted) {
          throw PlatformException(
            code: 'CAMERA_PERMISSION_DENIED',
            message: 'Camera permission is required.',
          );
        }
      }

      // iOS permission is requested natively.
      final path = await _camerapack.captureImage(isfront: false);

      if (!mounted) return;
      if (path != null) {
        setState(() => imagePath = path);
      }
    } on PlatformException catch (e) {
      if (mounted) _showMessage(e.message ?? 'Unable to capture image');
    } catch (e) {
      if (mounted) _showMessage('Camera error: $e');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // Pick gallery image
  Future<void> _pickImageFromGallery() async {
    if (isLoading) return;
    setState(() => isLoading = true);

    try {
      final path = await _camerapack.pickFromGallery();

      if (!mounted) return;
      if (path != null) {
        setState(() => imagePath = path);
      }
    } on PlatformException catch (e) {
      if (mounted) _showMessage(e.message ?? 'Unable to select image');
    } catch (e) {
      if (mounted) _showMessage('Gallery error: $e');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // Show message
  void _showMessage(String message) {
    _messengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Camerapack Example',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: Colors.deepPurple,
          foregroundColor: Colors.white,
        ),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Image preview
                  Container(
                    width: double.infinity,
                    height: 300,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: imagePath != null && File(imagePath!).existsSync()
                        ? Image.file(File(imagePath!), fit: BoxFit.contain)
                        : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.image_outlined,
                            size: 80, color: Colors.grey),
                        SizedBox(height: 12),
                        Text(
                          'No image selected',
                          style: TextStyle(
                              color: Colors.grey, fontSize: 16),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Capture button
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: isLoading ? null : _captureImage,
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Open Camera'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Gallery button
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: OutlinedButton.icon(
                      onPressed: isLoading ? null : _pickImageFromGallery,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Open Gallery'),
                    ),
                  ),

                  const SizedBox(height: 20),

                  if (isLoading) const CircularProgressIndicator(),

                  if (imagePath != null) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Image selected successfully!',
                      style: TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

This example will:

- Request the camera permission on Android
- Launch the native camera screen (back camera)
- Capture a photo and return the file path
- Let the user pick an image from the gallery
- Display the selected image and show errors in a snackbar

## 📂 iOS Configuration

Add these keys to your `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>We need camera access to take photos</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>We need access to your photo library</string>
```

> 💡 These keys explain to the user why your app needs access. Make sure the descriptions match your app's functionality.

> 📱 The iOS simulator has no camera, so test on a real device.

## 📂 Android Configuration

Add the camera permission to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.CAMERA"/>
```

Make sure `minSdkVersion` is at least `21` in `android/app/build.gradle`:

```gradle
defaultConfig {
    minSdkVersion 21
}
```

## 🧑‍💻 Contributing

Pull requests are welcome.
For major changes, please open an issue first to discuss what you'd like to change.

## 📄 License

This plugin is licensed under the [Apache 2.0 License](LICENSE).