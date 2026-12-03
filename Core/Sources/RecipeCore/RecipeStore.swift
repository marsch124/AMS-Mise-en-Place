import Foundation
import ImageIO
import UniformTypeIdentifiers

// The recipe files: one JSON per recipe in <root>/Recipes, removed ones moved to <root>/Removed (never deleted at once).
// <root> is the iCloud Drive folder of the app, or a local folder when iCloud is not available.

public final class RecipeStore: @unchecked Sendable {
    public let root: URL
    public var recipesDir: URL { root.appendingPathComponent("Recipes", isDirectory: true) }
    public var removedDir: URL { root.appendingPathComponent("Removed", isDirectory: true) }
    private let fm = FileManager.default

    public init(root: URL) {
        self.root = root
        try? fm.createDirectory(at: recipesDir, withIntermediateDirectories: true)
        try? fm.createDirectory(at: removedDir, withIntermediateDirectories: true)
    }

    func fileURL(_ id: UUID, in dir: URL) -> URL { dir.appendingPathComponent(id.uuidString + ".json") }

    public func loadAll() -> [Recipe] { load(from: recipesDir).sorted { $0.updatedAt > $1.updatedAt } }
    public func loadRemoved() -> [Recipe] { load(from: removedDir).sorted { ($0.removedAt ?? .distantPast) > ($1.removedAt ?? .distantPast) } }

    private func load(from dir: URL) -> [Recipe] {
        guard let names = try? fm.contentsOfDirectory(atPath: dir.path) else { return [] }
        var out: [Recipe] = []
        for n in names {
            // A file still in iCloud only shows up as ".<name>.json.icloud": ask for it, it arrives a moment later.
            if n.hasPrefix(".") && n.hasSuffix(".icloud") {
                try? fm.startDownloadingUbiquitousItem(at: dir.appendingPathComponent(n)); continue
            }
            guard n.hasSuffix(".json") else { continue }
            let url = dir.appendingPathComponent(n)
            if let data = coordinatedRead(url), let r = try? RecipeJSON.decoder.decode(Recipe.self, from: data) { out.append(r) }
        }
        return out
    }

    /// Saves (new or changed). Only a newer copy replaces an older one; a copy from another device that is newer wins.
    public func save(_ recipe: Recipe) throws {
        var r = recipe; r.updatedAt = Date()
        let data = try RecipeJSON.encoder.encode(r)
        try coordinatedWrite(data, to: fileURL(r.id, in: recipesDir))
    }

    /// "Remove": the file moves to Removed and the recipe leaves the list; Restore brings it back.
    public func remove(_ recipe: Recipe) throws {
        var r = recipe; r.removedAt = Date()
        try coordinatedWrite(try RecipeJSON.encoder.encode(r), to: fileURL(r.id, in: removedDir))
        try? coordinatedDelete(fileURL(r.id, in: recipesDir))
    }

    public func restore(_ recipe: Recipe) throws {
        var r = recipe; r.removedAt = nil
        try save(r)
        try? coordinatedDelete(fileURL(r.id, in: removedDir))
    }

    public func deleteForever(_ recipe: Recipe) { try? coordinatedDelete(fileURL(recipe.id, in: removedDir)) }

    // MARK: file coordination (what iCloud Drive wants)
    private func coordinatedRead(_ url: URL) -> Data? {
        var result: Data?
        var err: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &err) { u in result = try? Data(contentsOf: u) }
        return result
    }
    private func coordinatedWrite(_ data: Data, to url: URL) throws {
        var err: NSError?; var thrown: Error?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &err) { u in
            do { try data.write(to: u, options: .atomic) } catch { thrown = error }
        }
        if let thrown { throw thrown }; if let err { throw err }
    }
    private func coordinatedDelete(_ url: URL) throws {
        var err: NSError?; var thrown: Error?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forDeleting, error: &err) { u in
            do { try FileManager.default.removeItem(at: u) } catch { thrown = error }
        }
        if let thrown { throw thrown }; if let err { throw err }
    }
}

public enum ImageTools {
    /// A photo as a JPEG no larger than `maxPixel` on its long side (recipes keep their pictures inside the file).
    public static func jpeg(from data: Data, maxPixel: Int = 1600, quality: Double = 0.8) -> Data? {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let opts: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                                     kCGImageSourceThumbnailMaxPixelSize: maxPixel]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else { return nil }
        let out = NSMutableData()
        guard let dst = CGImageDestinationCreateWithData(out, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(dst, cg, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        return CGImageDestinationFinalize(dst) ? out as Data : nil
    }
}
