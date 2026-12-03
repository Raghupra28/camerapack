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
  String? imagePath;

  final _camerapack = Camerapack();

  bool isLoading = false;

  // MARK: - Capture Image

  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  Future<void> _captureImage() async {
    if (isLoading) return;

    setState(() {
      isLoading = true;
    });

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

      // iOS permission is requested natively by Swift.
      final path = await _camerapack.captureImage(
        isfront: false,
      );

      if (!mounted) return;

      if (path != null) {
        setState(() {
          imagePath = path;
        });
      }
    } on PlatformException catch (e) {
      if (!mounted) return;

      if (e.code != 'CAMERA_CANCELED') {
        _showMessage(e.message ?? 'Unable to capture image');
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Camera error: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // MARK: - Pick Gallery Image

  Future<void> _pickImageFromGallery() async {
    if (isLoading) return;

    setState(() {
      isLoading = true;
    });

    try {
      final path = await _camerapack.pickFromGallery();

      if (!mounted) return;

      if (path != null) {
        setState(() {
          imagePath = path;
        });
      }
    } on PlatformException catch (e) {
      if (!mounted) return;

      if (e.code != 'PICKING_CANCELED') {
        _showMessage(e.message ?? 'Unable to select image');
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Gallery error: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // MARK: - Show Message

  void _showMessage(String message) {
    _messengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  // MARK: - UI

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey, // add this
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
        ),
        useMaterial3: true,
      ),
      home: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Camerapack Example',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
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
                  // Image Preview

                  Container(
                    width: double.infinity,
                    height: 300,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: imagePath != null && File(imagePath!).existsSync()
                        ? Image.file(
                            File(imagePath!),
                            fit: BoxFit.contain,
                          )
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.image_outlined,
                                size: 80,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 12),
                              Text(
                                'No image selected',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                  ),

                  const SizedBox(height: 30),

                  // Capture Button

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

                  // Gallery Button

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
