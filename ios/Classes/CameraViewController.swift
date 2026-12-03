import UIKit
import AVFoundation
import Photos
import ImageIO

class CameraViewController: UIViewController {

    // MARK: - Camera Properties

    private let sessionQueue = DispatchQueue(label: "com.camerapack.camera.session")

    private let captureSession = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()

    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var currentInput: AVCaptureDeviceInput?
    private var currentDevice: AVCaptureDevice?

    // MARK: - UI Elements

    private let captureButton = UIButton(type: .custom)
    private let captureInner = UIView()
    private let backButton = UIButton(type: .system)
    private let flashButton = UIButton(type: .system)
    private let flipButton = UIButton(type: .system)
    private let galleryButton = UIButton(type: .system)

    // MARK: - Variables

    var cameraPosition: AVCaptureDevice.Position = .back
    var preloadedPath: String?

    var onImageCaptured: ((String) -> Void)?
    var onCameraCancelled: (() -> Void)?
    var onCaptureError: ((String) -> Void)?

    private var flashEnabled = false
    private var isFinished = false
    private var isCapturing = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupUI()
        checkCameraPermission()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if !isBeingDismissed && !isMovingFromParent { return }
        sessionQueue.async {
            if self.captureSession.isRunning { self.captureSession.stopRunning() }
        }
    }

    override var prefersStatusBarHidden: Bool { true }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Permissions

    private func checkCameraPermission() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            setupCamera()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted { self.setupCamera() }
                    else { self.showPermissionDeniedAlert() }
                }
            }
        case .denied, .restricted:
            showPermissionDeniedAlert()
        @unknown default:
            showPermissionDeniedAlert()
        }
    }

    private func showPermissionDeniedAlert() {
        let alert = UIAlertController(
            title: "Camera Permission Required",
            message: "Please enable camera access in Settings.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Settings", style: .default) { _ in
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            UIApplication.shared.open(url)
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in
            self.finishWithError("Camera permission was denied")
        })
        present(alert, animated: true)
    }

    // MARK: - UI Setup (same layout as the Android screen)

    private func setupUI() {

        // Capture button: white ring with a white inner circle
        captureButton.backgroundColor = .clear
        captureButton.layer.cornerRadius = 36
        captureButton.layer.borderWidth = 4
        captureButton.layer.borderColor = UIColor.white.cgColor
        captureButton.translatesAutoresizingMaskIntoConstraints = false
        captureButton.addTarget(self, action: #selector(capturePhoto), for: .touchUpInside)
        view.addSubview(captureButton)

        captureInner.backgroundColor = .white
        captureInner.layer.cornerRadius = 28
        captureInner.isUserInteractionEnabled = false
        captureInner.translatesAutoresizingMaskIntoConstraints = false
        captureButton.addSubview(captureInner)

        NSLayoutConstraint.activate([
            captureButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            captureButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -24),
            captureButton.widthAnchor.constraint(equalToConstant: 72),
            captureButton.heightAnchor.constraint(equalToConstant: 72),

            captureInner.centerXAnchor.constraint(equalTo: captureButton.centerXAnchor),
            captureInner.centerYAnchor.constraint(equalTo: captureButton.centerYAnchor),
            captureInner.widthAnchor.constraint(equalToConstant: 56),
            captureInner.heightAnchor.constraint(equalToConstant: 56)
        ])

        // Gallery: far left of the bottom row
        configureButton(galleryButton, image: "photo.on.rectangle", action: #selector(openGallery))
        NSLayoutConstraint.activate([
            galleryButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            galleryButton.centerYAnchor.constraint(equalTo: captureButton.centerYAnchor)
        ])

        // Flip: far right of the bottom row
        configureButton(flipButton, image: "arrow.triangle.2.circlepath.camera", action: #selector(flipCamera))
        NSLayoutConstraint.activate([
            flipButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
            flipButton.centerYAnchor.constraint(equalTo: captureButton.centerYAnchor)
        ])

        // Back: top left
        configureButton(backButton, image: "chevron.left", action: #selector(dismissSelf))
        NSLayoutConstraint.activate([
            backButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            backButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16)
        ])

        // Flash: top right
        configureButton(flashButton, image: "bolt.slash.fill", action: #selector(toggleFlash))
        NSLayoutConstraint.activate([
            flashButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            flashButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16)
        ])

        updateButtonVisibility()
    }

    private func configureButton(_ button: UIButton, image: String, action: Selector) {
        let config = UIImage.SymbolConfiguration(pointSize: 22, weight: .regular)
        button.setImage(UIImage(systemName: image, withConfiguration: config), for: .normal)
        button.tintColor = .white
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: action, for: .touchUpInside)
        view.addSubview(button)
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: 44),
            button.heightAnchor.constraint(equalToConstant: 44)
        ])
    }

    private func setCapturing(_ capturing: Bool) {
        isCapturing = capturing
        captureButton.isEnabled = !capturing
        captureInner.backgroundColor = capturing ? .gray : .white
    }

    // MARK: - Camera Setup

    private func setupCamera() {
        sessionQueue.async {
            self.captureSession.beginConfiguration()
            self.captureSession.sessionPreset = .photo

            defer { self.captureSession.commitConfiguration() }

            if let oldInput = self.currentInput {
                self.captureSession.removeInput(oldInput)
            }

            guard let camera = AVCaptureDevice.default(
                .builtInWideAngleCamera, for: .video, position: self.cameraPosition
            ) else {
                DispatchQueue.main.async { self.finishWithError("Camera device not available") }
                return
            }

            do {
                let input = try AVCaptureDeviceInput(device: camera)

                guard self.captureSession.canAddInput(input) else {
                    DispatchQueue.main.async { self.finishWithError("Unable to configure camera input") }
                    return
                }

                self.captureSession.addInput(input)
                self.currentInput = input
                self.currentDevice = camera

                if !self.captureSession.outputs.contains(self.photoOutput) {
                    guard self.captureSession.canAddOutput(self.photoOutput) else {
                        DispatchQueue.main.async { self.finishWithError("Unable to configure photo output") }
                        return
                    }
                    self.captureSession.addOutput(self.photoOutput)
                }

                DispatchQueue.main.async {
                    self.setupPreview()
                    self.updateButtonVisibility()
                }

            } catch {
                DispatchQueue.main.async { self.finishWithError(error.localizedDescription) }
            }
        }
    }

    private func setupPreview() {
        if previewLayer == nil {
            let layer = AVCaptureVideoPreviewLayer(session: captureSession)
            layer.videoGravity = .resizeAspectFill
            layer.frame = view.bounds
            view.layer.insertSublayer(layer, at: 0)
            previewLayer = layer
        }

        previewLayer?.session = captureSession
        previewLayer?.frame = view.bounds

        applyPreviewMirroring()
        bringUIToFront()
        startCameraSession()
    }

    private func applyPreviewMirroring() {
        guard let connection = previewLayer?.connection,
              connection.isVideoMirroringSupported else { return }

        connection.automaticallyAdjustsVideoMirroring = false
        connection.isVideoMirrored = (cameraPosition == .front)
    }

    private func startCameraSession() {
        sessionQueue.async {
            if !self.captureSession.isRunning { self.captureSession.startRunning() }
        }
    }

    // MARK: - Button Visibility

    private func updateButtonVisibility() {
        flashButton.isHidden = cameraPosition == .front || !(currentDevice?.hasTorch ?? false)
        flipButton.isHidden = false
        galleryButton.isHidden = false
    }

    private func bringUIToFront() {
        [captureButton, galleryButton, flipButton, backButton, flashButton].forEach {
            view.bringSubviewToFront($0)
        }
    }

    // MARK: - Flash

    @objc private func toggleFlash() {
        sessionQueue.async {
            guard let device = self.currentDevice, device.hasTorch else { return }

            do {
                try device.lockForConfiguration()
                let newState = !self.flashEnabled

                if newState { try device.setTorchModeOn(level: 1.0) }
                else { device.torchMode = .off }

                self.flashEnabled = newState
                device.unlockForConfiguration()

                DispatchQueue.main.async {
                    let name = newState ? "bolt.fill" : "bolt.slash.fill"
                    let config = UIImage.SymbolConfiguration(pointSize: 22, weight: .regular)
                    self.flashButton.setImage(UIImage(systemName: name, withConfiguration: config), for: .normal)
                }
            } catch {
                print("Flash error: \(error)")
            }
        }
    }

    // MARK: - Capture Photo

    @objc private func capturePhoto() {
        guard !isCapturing else { return }

        guard captureSession.isRunning else {
            finishWithError("Camera is not ready")
            return
        }

        setCapturing(true)

        // Ask for JPEG explicitly (the default is HEIC on most iPhones)
        let settings: AVCapturePhotoSettings
        if photoOutput.availablePhotoCodecTypes.contains(.jpeg) {
            settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
        } else {
            settings = AVCapturePhotoSettings()
        }

        if currentDevice?.hasFlash == true {
            settings.flashMode = flashEnabled ? .on : .off
        }

        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    // MARK: - Lossless mirror (changes only the orientation tag)

    private func applyMirrorLossless(to data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let type = CGImageSourceGetType(source) else { return nil }

        let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let current = (props?[kCGImagePropertyOrientation] as? UInt32) ?? 1

        // Horizontal mirror of each EXIF orientation
        let mirrored: [UInt32: UInt32] = [1: 2, 2: 1, 3: 4, 4: 3, 5: 8, 6: 7, 7: 6, 8: 5]
        let newOrientation = mirrored[current] ?? 2

        let output = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(output, type, 1, nil) else { return nil }

        CGImageDestinationAddImageFromSource(
            dest, source, 0,
            [kCGImagePropertyOrientation: newOrientation] as CFDictionary
        )
        guard CGImageDestinationFinalize(dest) else { return nil }
        return output as Data
    }

    // MARK: - Gallery

    @objc private func openGallery() {
        guard UIImagePickerController.isSourceTypeAvailable(.photoLibrary) else {
            finishWithError("Photo library is unavailable")
            return
        }

        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.allowsEditing = false
        picker.delegate = self
        present(picker, animated: true)
    }

    // MARK: - Flip Camera

    @objc private func flipCamera() {

        flipButton.isEnabled = false

        let newPosition: AVCaptureDevice.Position =
        cameraPosition == .back ? .front : .back

        sessionQueue.async { [weak self] in
            guard let self = self else { return }

            guard let camera = AVCaptureDevice.default(
                .builtInWideAngleCamera, for: .video, position: newPosition
            ),
                  let newInput = try? AVCaptureDeviceInput(device: camera) else {
                DispatchQueue.main.async { self.flipButton.isEnabled = true }
                return
            }

            // Turn the torch off on the OLD device
            if let old = self.currentDevice, old.hasTorch,
               (try? old.lockForConfiguration()) != nil {
                old.torchMode = .off
                old.unlockForConfiguration()
            }
            self.flashEnabled = false

            self.captureSession.beginConfiguration()

            let oldInput = self.currentInput
            if let oldInput = oldInput { self.captureSession.removeInput(oldInput) }

            if self.captureSession.canAddInput(newInput) {
                self.captureSession.addInput(newInput)
                self.currentInput = newInput
                self.currentDevice = camera
            } else if let oldInput = oldInput,
                      self.captureSession.canAddInput(oldInput) {
                self.captureSession.addInput(oldInput)   // roll back
            }

            self.captureSession.commitConfiguration()

            if !self.captureSession.isRunning {
                self.captureSession.startRunning()
            }

            let actualPosition = self.currentDevice?.position ?? newPosition

            DispatchQueue.main.async {
                self.cameraPosition = actualPosition
                self.applyPreviewMirroring()

                let config = UIImage.SymbolConfiguration(pointSize: 22, weight: .regular)
                self.flashButton.setImage(
                    UIImage(systemName: "bolt.slash.fill", withConfiguration: config),
                    for: .normal
                )
                self.updateButtonVisibility()
                self.bringUIToFront()
                self.flipButton.isEnabled = true
            }
        }
    }

    // MARK: - Back Button

    @objc private func dismissSelf() {
        guard !isFinished else { return }
        isFinished = true

        sessionQueue.async {
            if self.captureSession.isRunning { self.captureSession.stopRunning() }
        }

        dismiss(animated: true) { self.onCameraCancelled?() }
    }

    // MARK: - Finish helpers

    private func finishWithError(_ message: String) {
        guard !isFinished else { return }
        isFinished = true

        sessionQueue.async {
            if self.captureSession.isRunning { self.captureSession.stopRunning() }
        }

        dismiss(animated: true) { self.onCaptureError?(message) }
    }

    private func finishWithImage(_ path: String) {
        guard !isFinished else { return }
        isFinished = true

        sessionQueue.async {
            if self.captureSession.isRunning { self.captureSession.stopRunning() }
        }

        dismiss(animated: true) { self.onImageCaptured?(path) }
    }
}

// MARK: - Photo Capture Delegate

extension CameraViewController: AVCapturePhotoCaptureDelegate {

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {

        if let error = error {
            finishWithError(error.localizedDescription)
            return
        }

        guard let rawData = photo.fileDataRepresentation() else {
            finishWithError("Unable to generate image data")
            return
        }

        // Front camera: mirror by tag only. Back camera: original bytes untouched.
        let imageData: Data
        if cameraPosition == .front {
            imageData = applyMirrorLossless(to: rawData) ?? rawData
        } else {
            imageData = rawData
        }

        print("Original bytes:", rawData.count, "Saved bytes:", imageData.count)   // remove after testing

        let requestedName = preloadedPath?.trimmingCharacters(in: .whitespacesAndNewlines)
        let filename: String

        if let name = requestedName, !name.isEmpty {
            let sanitized = URL(fileURLWithPath: name).lastPathComponent
            filename = sanitized.hasSuffix(".jpg") ? sanitized : sanitized + ".jpg"
        } else {
            filename = UUID().uuidString + ".jpg"
        }

        let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)

        do {
            try imageData.write(to: fileURL, options: .atomic)
            finishWithImage(fileURL.path)
        } catch {
            finishWithError(error.localizedDescription)
        }
    }
}

// MARK: - Gallery Delegate

extension CameraViewController:
        UIImagePickerControllerDelegate,
        UINavigationControllerDelegate {

    func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) {
        guard let image = info[.originalImage] as? UIImage,
              let data = image.jpegData(compressionQuality: 0.95) else {
            picker.dismiss(animated: true) {
                self.finishWithError("Unable to read selected image")
            }
            return
        }

        let filename = UUID().uuidString + ".jpg"
        let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)

        do {
            try data.write(to: fileURL, options: .atomic)
            picker.dismiss(animated: true) { self.finishWithImage(fileURL.path) }
        } catch {
            picker.dismiss(animated: true) { self.finishWithError(error.localizedDescription) }
        }
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}