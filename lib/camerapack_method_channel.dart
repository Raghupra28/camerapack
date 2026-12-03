import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'camerapack_error_codes.dart';
import 'camerapack_platform_interface.dart';

/// An implementation of [CamerapackPlatform] that uses method channels.
class MethodChannelCamerapack extends CamerapackPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('imageCapture');

  /// Returns the saved image path, or null if the user cancelled.
  /// Any other failure is rethrown as a [PlatformException]; see
  /// [CamerapackErrorCodes] for the possible codes.
  @override
  Future<String?> captureImage({bool isfront = false, String? path}) async {
    try {
      return await methodChannel.invokeMethod<String>('onCameraClick', {
        'cameraPosition': isfront ? 'front' : 'back',
        'path': path,
      });
    } on PlatformException catch (e) {
      if (e.code == CamerapackErrorCodes.cameraCanceled) return null;
      rethrow;
    }
  }

  /// Returns the copied image path, or null if the user cancelled.
  /// Any other failure is rethrown as a [PlatformException].
  @override
  Future<String?> pickFromGallery() async {
    try {
      return await methodChannel.invokeMethod<String>('onGalleryClick');
    } on PlatformException catch (e) {
      if (e.code == CamerapackErrorCodes.pickingCanceled) return null;
      rethrow;
    }
  }
}
