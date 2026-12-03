import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:camerapack/camerapack_method_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final platform = MethodChannelCamerapack();
  const channel = MethodChannel('imageCapture');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  void mockHandler(Future<Object?> Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, handler);
  }

  test('captureImage returns the path', () async {
    mockHandler((call) async => '/tmp/photo.jpg');

    expect(await platform.captureImage(), '/tmp/photo.jpg');
  });

  test('captureImage returns null when the camera is cancelled', () async {
    mockHandler(
      (call) async => throw PlatformException(code: 'CAMERA_CANCELED'),
    );

    expect(await platform.captureImage(), isNull);
  });

  test('captureImage rethrows other errors', () async {
    mockHandler(
      (call) async =>
          throw PlatformException(code: 'CAPTURE_FAILED', message: 'x'),
    );

    expect(platform.captureImage(), throwsA(isA<PlatformException>()));
  });

  test('pickFromGallery returns null when cancelled', () async {
    mockHandler(
      (call) async => throw PlatformException(code: 'PICKING_CANCELED'),
    );

    expect(await platform.pickFromGallery(), isNull);
  });
}
