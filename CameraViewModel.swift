import Foundation
import AVFoundation
import Photos
import SwiftUI

@MainActor
final class CameraViewModel: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate, AVCaptureFileOutputRecordingDelegate {
    @Published var isReady = false
    @Published var isRecording = false
    @Published var message = "Starting camera…"
    @Published var isFrontCamera = false

    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let movieOutput = AVCaptureMovieFileOutput()
    private let sessionQueue = DispatchQueue(label: "SnapCam.session")
    private var configured = false

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            requestMicrophoneAndConfigure()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                Task { @MainActor in
                    guard let self else { return }
                    if granted { self.requestMicrophoneAndConfigure() }
                    else { self.message = "Camera permission is required." }
                }
            }
        default:
            message = "Allow camera access in Settings to use SnapCam."
        }
    }

    private func requestMicrophoneAndConfigure() {
        let status = AVCaptureDevice.authorizationStatus(for: .audio)
        if status == .notDetermined {
            AVCaptureDevice.requestAccess(for: .audio) { [weak self] _ in
                self?.configureSession()
            }
        } else {
            configureSession()
        }
    }

    private func configureSession() {
        sessionQueue.async { [weak self] in
            guard let self, !self.configured else {
                self?.session.startRunning()
                return
            }
            self.session.beginConfiguration()
            self.session.sessionPreset = .high

            guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                  let cameraInput = try? AVCaptureDeviceInput(device: camera),
                  self.session.canAddInput(cameraInput) else {
                self.session.commitConfiguration()
                Task { @MainActor in self.message = "Could not access the camera." }
                return
            }
            self.session.addInput(cameraInput)

            if AVCaptureDevice.authorizationStatus(for: .audio) == .authorized,
               let mic = AVCaptureDevice.default(for: .audio),
               let micInput = try? AVCaptureDeviceInput(device: mic),
               self.session.canAddInput(micInput) {
                self.session.addInput(micInput)
            }

            if self.session.canAddOutput(self.photoOutput) { self.session.addOutput(self.photoOutput) }
            if self.session.canAddOutput(self.movieOutput) { self.session.addOutput(self.movieOutput) }
            self.session.commitConfiguration()
            self.configured = true
            self.session.startRunning()
            Task { @MainActor in
                self.isReady = true
                self.message = "Ready"
            }
        }
    }

    func takePhoto() {
        guard isReady, !isRecording else { return }
        let settings = AVCapturePhotoSettings()
        photoOutput.capturePhoto(with: settings, delegate: self)
        message = "Taking photo…"
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard error == nil, let data = photo.fileDataRepresentation() else {
            Task { @MainActor in self.message = "Photo capture failed." }
            return
        }
        savePhoto(data)
    }

    private func savePhoto(_ data: Data) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
            guard status == .authorized || status == .limited else {
                Task { @MainActor in self?.message = "Allow Photos access to save captures." }
                return
            }
            PHPhotoLibrary.shared().performChanges({
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, data: data, options: nil)
            }) { success, _ in
                Task { @MainActor in self?.message = success ? "Photo saved to Photos." : "Could not save photo." }
            }
        }
    }

    func toggleRecording() {
        guard isReady else { return }
        if movieOutput.isRecording {
            movieOutput.stopRecording()
            return
        }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("SnapCam-\(UUID().uuidString).mov")
        movieOutput.startRecording(to: url, recordingDelegate: self)
        isRecording = true
        message = "Recording…"
    }

    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL,
                    from connections: [AVCaptureConnection], error: Error?) {
        Task { @MainActor in self.isRecording = false }
        guard error == nil else {
            Task { @MainActor in self.message = "Video recording failed." }
            return
        }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
            guard status == .authorized || status == .limited else {
                Task { @MainActor in self?.message = "Allow Photos access to save videos." }
                return
            }
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: outputFileURL)
            }) { success, _ in
                try? FileManager.default.removeItem(at: outputFileURL)
                Task { @MainActor in self?.message = success ? "Video saved to Photos." : "Could not save video." }
            }
        }
    }

    func switchCamera() {
        guard isReady, !isRecording else { return }
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            for input in self.session.inputs {
                if let deviceInput = input as? AVCaptureDeviceInput,
                   deviceInput.device.hasMediaType(.video) {
                    self.session.removeInput(deviceInput)
                }
            }
            let nextPosition: AVCaptureDevice.Position = self.isFrontCamera ? .back : .front
            if let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: nextPosition),
               let newInput = try? AVCaptureDeviceInput(device: camera),
               self.session.canAddInput(newInput) {
                self.session.addInput(newInput)
                Task { @MainActor in self.isFrontCamera.toggle() }
            }
            self.session.commitConfiguration()
        }
    }
}
