
import Flutter
import UIKit
import Photos

public class CamerapackPlugin: NSObject,
        FlutterPlugin,
        UIImagePickerControllerDelegate,
        UINavigationControllerDelegate {

    private weak var controller: FlutterViewController?
    private var activeResult: FlutterResult?

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: "imageCapture",
            binaryMessenger: registrar.messenger()
        )

        let instance = CamerapackPlugin()
        instance.controller = registrar.viewController() as? FlutterViewController

        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    public func handle(
        _ call: FlutterMethodCall,
        result: @escaping FlutterResult
    ) {
        DispatchQueue.main.async {
            guard self.activeResult == nil else {
                result(FlutterError(
                    code: "ALREADY_ACTIVE",
                    message: "Another image operation is in progress",
                    details: nil
                ))
                return
            }

            guard let controller = self.controller else {
                result(FlutterError(
                    code: "VIEW_CONTROLLER_UNAVAILABLE",
                    message: "Flutter view controller is unavailable",
                    details: nil
                ))
                return
            }

            switch call.method {

            case "onCameraClick":

                guard let args = call.arguments as? [String: Any],
                      let position = args["cameraPosition"] as? String else {
                    result(FlutterError(
                        code: "INVALID_ARGUMENTS",
                        message: "Missing cameraPosition",
                        details: nil
                    ))
                    return
                }

                guard position == "front" || position == "back" else {
                    result(FlutterError(
                        code: "INVALID_POSITION",
                        message: "cameraPosition must be front or back",
                        details: nil
                    ))
                    return
                }

                let cameraVC = CameraViewController()
                cameraVC.modalPresentationStyle = .fullScreen
                cameraVC.cameraPosition =
                        position == "front" ? .front : .back

                cameraVC.preloadedPath = args["path"] as? String

                self.activeResult = result

                cameraVC.onImageCaptured = { [weak self] path in
                    self?.complete(with: path)
                }

                cameraVC.onCameraCancelled = { [weak self] in
                    self?.complete(with: FlutterError(
                        code: "CAMERA_CANCELED",
                        message: "Camera operation was canceled",
                        details: nil
                    ))
                }

                cameraVC.onCaptureError = { [weak self] message in
                    self?.complete(with: FlutterError(
                        code: "CAPTURE_FAILED",
                        message: message,
                        details: nil
                    ))
                }

                controller.present(cameraVC, animated: true)

            case "onGalleryClick":

                self.activeResult = result

                let picker = UIImagePickerController()
                picker.sourceType = .photoLibrary
                picker.allowsEditing = false
                picker.delegate = self

                controller.present(picker, animated: true)

            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    private func complete(with value: Any?) {
        DispatchQueue.main.async {
            guard let result = self.activeResult else { return }

            self.activeResult = nil
            result(value)
        }
    }

    // MARK: - Gallery Delegate

    public func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info:
        [UIImagePickerController.InfoKey: Any]
    ) {
        guard let image = info[.originalImage] as? UIImage,
              let data = image.jpegData(compressionQuality: 0.95) else {
            picker.dismiss(animated: true) {
                self.complete(with: FlutterError(
                    code: "PICKING_FAILED",
                    message: "Unable to read selected image",
                    details: nil
                ))
            }
            return
        }

        let filename = UUID().uuidString + ".jpg"
        let fileURL = FileManager.default.temporaryDirectory
        .appendingPathComponent(filename)

        do {
            try data.write(to: fileURL, options: .atomic)

            picker.dismiss(animated: true) {
                self.complete(with: fileURL.path)
            }
        } catch {
            picker.dismiss(animated: true) {
                self.complete(with: FlutterError(
                    code: "FILE_SAVE_FAILED",
                    message: error.localizedDescription,
                    details: nil
                ))
            }
        }
    }

    public func imagePickerControllerDidCancel(
        _ picker: UIImagePickerController
    ) {
        picker.dismiss(animated: true) {
            self.complete(with: FlutterError(
                code: "PICKING_CANCELED",
                message: "Image selection was canceled",
                details: nil
            ))
        }
    }
}
