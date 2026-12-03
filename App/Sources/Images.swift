import SwiftUI
import ImageIO
import Vision
import RecipeCore

// Pictures: small decoded copies are kept so the grid scrolls smoothly.
enum ImageCache {
    static let cache = NSCache<NSString, CGImageBox>()
    final class CGImageBox { let image: CGImage; init(_ i: CGImage) { image = i } }
    static func image(id: UUID, data: Data, maxPixel: Int) -> CGImage? {
        let key = "\(id.uuidString)-\(maxPixel)" as NSString
        if let hit = cache.object(forKey: key) { return hit.image }
        guard let src = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let o: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: maxPixel]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, o as CFDictionary) else { return nil }
        cache.setObject(CGImageBox(cg), forKey: key); return cg
    }
}

struct PhotoView: View {
    let photo: RecipePhoto?
    var maxPixel = 800
    var body: some View {
        ZStack {
            Theme.card
            if let p = photo, let cg = ImageCache.image(id: p.id, data: p.jpeg, maxPixel: maxPixel) {
                GeometryReader { g in
                    Image(decorative: cg, scale: 1).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped()
                }
            } else {
                Image(systemName: "fork.knife").font(.largeTitle).foregroundStyle(Theme.soft.opacity(0.5))
            }
        }
    }
}

enum OCR {
    /// Reads the printed or written words in a picture on the device itself (nothing is sent anywhere).
    static func text(from jpeg: Data) async -> String {
        guard let src = CGImageSourceCreateWithData(jpeg as CFData, nil), let cg = CGImageSourceCreateImageAtIndex(src, 0, nil) else { return "" }
        return await withCheckedContinuation { cont in
            let req = VNRecognizeTextRequest { r, _ in
                let lines = (r.results as? [VNRecognizedTextObservation])?.compactMap { $0.topCandidates(1).first?.string } ?? []
                cont.resume(returning: lines.joined(separator: "\n"))
            }
            req.recognitionLevel = .accurate; req.usesLanguageCorrection = true
            DispatchQueue.global().async { do { try VNImageRequestHandler(cgImage: cg).perform([req]) } catch { cont.resume(returning: "") } }
        }
    }
}
