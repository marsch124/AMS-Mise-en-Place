import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import RecipeCore
#if os(iOS)
import UIKit
import VisionKit
#endif

// Getting pictures in: the photo library (everywhere), the camera and the document scanner (iPhone, iPad), a file (Mac).
struct PhotoSources: View {
    var allowMultiple = true
    var iconOnly = false       // true: round icon buttons only (live notes bar)
    var cameraOnly = false     // the camera / scan / file menu only
    var libraryOnly = false    // the photo library button only
    let onJPEGs: ([Data]) -> Void
    @State private var items: [PhotosPickerItem] = []
    @State private var showCamera = false
    @State private var showScanner = false
    @State private var showFiles = false

    var body: some View {
        Group {
            if !libraryOnly { cameraMenu }
            if !cameraOnly { libraryButton }
        }
        .onChange(of: items) { _, new in
            guard !new.isEmpty else { return }
            Task {
                var out: [Data] = []
                for i in new { if let d = try? await i.loadTransferable(type: Data.self), let j = ImageTools.jpeg(from: d) { out.append(j) } }
                items = []; if !out.isEmpty { onJPEGs(out) }
            }
        }
        .fileImporter(isPresented: $showFiles, allowedContentTypes: [.image], allowsMultipleSelection: allowMultiple) { res in
            guard case .success(let urls) = res else { return }
            let out = urls.compactMap { u -> Data? in
                let ok = u.startAccessingSecurityScopedResource(); defer { if ok { u.stopAccessingSecurityScopedResource() } }
                return (try? Data(contentsOf: u)).flatMap { ImageTools.jpeg(from: $0) }
            }
            if !out.isEmpty { onJPEGs(out) }
        }
        #if os(iOS)
        .fullScreenCover(isPresented: $showCamera) { CameraPicker { d in showCamera = false; if let d, let j = ImageTools.jpeg(from: d) { onJPEGs([j]) } }.ignoresSafeArea() }
        .fullScreenCover(isPresented: $showScanner) { DocumentScanner { datas in showScanner = false; let j = datas.compactMap { ImageTools.jpeg(from: $0) }; if !j.isEmpty { onJPEGs(j) } }.ignoresSafeArea() }
        #endif
    }

    var cameraMenu: some View {
        Menu {
            #if os(iOS)
            if VNDocumentCameraViewController.isSupported { Button { showScanner = true } label: { Label("Scan a page", systemImage: "doc.viewfinder") } }
            if UIImagePickerController.isSourceTypeAvailable(.camera) { Button { showCamera = true } label: { Label("Take a photo", systemImage: "camera") } }
            #endif
            Button { showFiles = true } label: { Label("Choose a file", systemImage: "folder") }
        } label: {
            if iconOnly { roundIcon("camera") } else { Label("Camera or file", systemImage: "camera.viewfinder") }
        }
        .accessibilityLabel("Camera or file")
        #if os(macOS)
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        #endif
    }

    var libraryButton: some View {
        PhotosPicker(selection: $items, maxSelectionCount: allowMultiple ? 10 : 1, matching: .images) {
            if iconOnly { roundIcon("photo.on.rectangle") } else { Label("Photo library", systemImage: "photo.on.rectangle") }
        }.accessibilityLabel("Photo library")
    }

    func roundIcon(_ name: String) -> some View {
        Image(systemName: name).font(.title3).foregroundStyle(Theme.clay)
            .frame(width: 46, height: 46).background(Theme.clay.opacity(0.13), in: Circle())
    }
}

#if os(iOS)
struct CameraPicker: UIViewControllerRepresentable {
    let done: (Data?) -> Void
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController(); p.sourceType = .camera; p.delegate = context.coordinator; return p
    }
    func updateUIViewController(_ v: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coord { Coord(done: done) }
    final class Coord: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let done: (Data?) -> Void; init(done: @escaping (Data?) -> Void) { self.done = done }
        func imagePickerController(_ p: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            done((info[.originalImage] as? UIImage)?.jpegData(compressionQuality: 0.9))
        }
        func imagePickerControllerDidCancel(_ p: UIImagePickerController) { done(nil) }
    }
}

struct DocumentScanner: UIViewControllerRepresentable {
    let done: ([Data]) -> Void
    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let v = VNDocumentCameraViewController(); v.delegate = context.coordinator; return v
    }
    func updateUIViewController(_ v: VNDocumentCameraViewController, context: Context) {}
    func makeCoordinator() -> Coord { Coord(done: done) }
    final class Coord: NSObject, VNDocumentCameraViewControllerDelegate {
        let done: ([Data]) -> Void; init(done: @escaping ([Data]) -> Void) { self.done = done }
        func documentCameraViewController(_ c: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            done((0..<scan.pageCount).compactMap { scan.imageOfPage(at: $0).jpegData(compressionQuality: 0.9) })
        }
        func documentCameraViewControllerDidCancel(_ c: VNDocumentCameraViewController) { done([]) }
        func documentCameraViewController(_ c: VNDocumentCameraViewController, didFailWithError error: Error) { done([]) }
    }
}
#endif
