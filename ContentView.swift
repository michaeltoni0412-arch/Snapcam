import SwiftUI

struct ContentView: View {
    @StateObject private var camera = CameraViewModel()
    @State private var mode = "PHOTO"

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 18) {
                HStack {
                    Text("SNAPCAM")
                        .font(.system(size: 19, weight: .bold, design: .rounded))
                        .tracking(3)
                    Spacer()
                    Image(systemName: "camera.fill")
                        .font(.title2)
                }
                .padding(.horizontal)

                ZStack {
                    CameraPreview(session: camera.session)
                        .clipShape(RoundedRectangle(cornerRadius: 26))
                    if !camera.isReady {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(1.4)
                    }
                }
                .padding(.horizontal, 12)
                .frame(maxHeight: .infinity)

                Text(camera.message)
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)

                HStack(spacing: 38) {
                    Button {
                        camera.switchCamera()
                    } label: {
                        Image(systemName: "camera.rotate")
                            .font(.title2)
                            .frame(width: 54, height: 54)
                            .background(.white.opacity(0.14), in: Circle())
                    }
                    .disabled(!camera.isReady || camera.isRecording)

                    Button {
                        if mode == "PHOTO" { camera.takePhoto() }
                        else { camera.toggleRecording() }
                    } label: {
                        ZStack {
                            Circle().stroke(.white, lineWidth: 5).frame(width: 78, height: 78)
                            if mode == "VIDEO" && camera.isRecording {
                                RoundedRectangle(cornerRadius: 7).fill(.red).frame(width: 27, height: 27)
                            } else {
                                Circle().fill(mode == "VIDEO" ? .red : .white)
                                    .frame(width: 60, height: 60)
                            }
                        }
                    }
                    .disabled(!camera.isReady)

                    Image(systemName: "photo.on.rectangle")
                        .font(.title2)
                        .frame(width: 54, height: 54)
                        .foregroundStyle(.white.opacity(0.65))
                        .accessibilityLabel("Captures are saved in Photos")
                }

                Picker("Capture mode", selection: $mode) {
                    Text("PHOTO").tag("PHOTO")
                    Text("VIDEO").tag("VIDEO")
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 230)
                .padding(.bottom, 12)
            }
            .foregroundStyle(.white)
            .padding(.top, 12)
        }
        .onAppear { camera.start() }
    }
}
