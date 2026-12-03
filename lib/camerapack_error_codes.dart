/// Error codes that the native side can send as [PlatformException.code].
class CamerapackErrorCodes {
  CamerapackErrorCodes._();

  // User cancelled (the plugin returns null for these two)
  static const cameraCanceled = 'CAMERA_CANCELED';
  static const pickingCanceled = 'PICKING_CANCELED';

  // Failures
  static const captureFailed = 'CAPTURE_FAILED'; // iOS
  static const pickingFailed = 'PICKING_FAILED'; // iOS
  static const fileSaveFailed = 'FILE_SAVE_FAILED'; // iOS
  static const filePathError = 'FILE_PATH_ERROR'; // Android
  static const alreadyActive = 'ALREADY_ACTIVE'; // iOS
  static const invalidArguments = 'INVALID_ARGUMENTS'; // iOS
  static const invalidPosition = 'INVALID_POSITION'; // iOS
  static const viewControllerUnavailable = 'VIEW_CONTROLLER_UNAVAILABLE'; // iOS
}
