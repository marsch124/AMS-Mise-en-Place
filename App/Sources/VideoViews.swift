import SwiftUI
import AVKit
import PhotosUI
import UniformTypeIdentifiers
import RecipeCore
#if os(iOS)
import UIKit
#endif

/// A clip picked from the library, copied to a temporary file.
struct PickedMovie: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { SentTransferredFile($0.url) } importing: { f in
            let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mov")
            try FileManager.default.copyItem(at: f.file, to: d)
            return PickedMovie(url: d)
        }
    }
}

/// Record / choose a clip. Gives back temporary file URLs.
struct VideoSources: View {
    let onURLs: ([URL]) -> Void
    var onFailed: (Int) -> Void = { _ in }
    @State private var items: [PhotosPickerItem] = []
    @State private var showCamera = false
    @State private var showFiles = false

    var body: some View {
        HStack(spacing: 10) {
            #if os(iOS)
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                Button { showCamera = true } label: { Label("Record", systemImage: "video") }.accessibilityIdentifier("video-record")
            }
            #endif
            PhotosPicker(selection: $items, maxSelectionCount: 3, matching: .videos) { Label("Library", systemImage: "photo.on.rectangle") }
                .accessibilityIdentifier("video-library")
            Button { showFiles = true } label: { Label("File", systemImage: "folder") }
        }
        .buttonStyle(.bordered)
        .onChange(of: items) { _, new in
            guard !new.isEmpty else { return }
            Task {
                var out: [URL] = []
                var failed = 0
                for i in new { if let m = try? await i.loadTransferable(type: PickedMovie.self) { out.append(m.url) } else { failed += 1 } }
                items = []; if !out.isEmpty { onURLs(out) }
                if failed > 0 { onFailed(failed) }
            }
        }
        .fileImporter(isPresented: $showFiles, allowedContentTypes: [.movie], allowsMultipleSelection: true) { res in
            guard case .success(let urls) = res else { return }
            let out = urls.compactMap { u -> URL? in
                let ok = u.startAccessingSecurityScopedResource(); defer { if ok { u.stopAccessingSecurityScopedResource() } }
                let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mov")
                return (try? FileManager.default.copyItem(at: u, to: d)) != nil ? d : nil
            }
            if !out.isEmpty { onURLs(out) }
        }
        #if os(iOS)
        .fullScreenCover(isPresented: $showCamera) { VideoCamera { u in showCamera = false; if let u { onURLs([u]) } }.ignoresSafeArea() }
        #endif
    }
}

#if os(iOS)
struct VideoCamera: UIViewControllerRepresentable {
    let done: (URL?) -> Void
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController(); p.sourceType = .camera; p.mediaTypes = ["public.movie"]; p.cameraCaptureMode = .video
        p.videoQuality = .typeHigh; p.delegate = context.coordinator; return p
    }
    func updateUIViewController(_ v: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coord { Coord(done: done) }
    final class Coord: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let done: (URL?) -> Void; init(done: @escaping (URL?) -> Void) { self.done = done }
        func imagePickerController(_ p: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            guard let u = info[.mediaURL] as? URL else { done(nil); return }
            let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mov")
            done((try? FileManager.default.copyItem(at: u, to: d)) != nil ? d : nil)
        }
        func imagePickerControllerDidCancel(_ p: UIImagePickerController) { done(nil) }
    }
}
#endif

/// One clip with its caption; waits for iCloud when the file is not on this device yet.
struct VideoClipView: View {
    @EnvironmentObject var model: AppModel
    let video: RecipeVideo
    @State private var here = false
    @State private var player: AVPlayer?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Group {
                if let player {
                    VideoPlayer(player: player).frame(height: 240).clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    RoundedRectangle(cornerRadius: 12).fill(Theme.card).frame(height: 120)
                        .overlay(Label("Waiting for iCloud…", systemImage: "icloud.and.arrow.down").foregroundStyle(Theme.soft))
                }
            }
            if !video.caption.isEmpty { Text(video.caption).font(.footnote).foregroundStyle(Theme.soft) }
        }
        .task(id: video.id) {
            while player == nil && !Task.isCancelled {
                if model.store.videoIsHere(video.id) { player = AVPlayer(url: model.store.videoURL(video.id)); break }
                try? await Task.sleep(nanoseconds: 2_000_000_000)
            }
        }
        .onDisappear { player?.pause() }
    }
}

/// Cook mode: the clips of the recipe in a sheet.
struct VideosSheet: View {
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe
    var body: some View {
        NavigationStack {
            ScrollView { VStack(alignment: .leading, spacing: 14) { ForEach(recipe.videos) { VideoClipView(video: $0) } }.padding() }
                .background(Theme.paper)
                .navigationTitle("Videos")
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 440)
        #endif
    }
}
