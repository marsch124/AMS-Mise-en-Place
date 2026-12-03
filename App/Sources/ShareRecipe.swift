import SwiftUI
import UniformTypeIdentifiers
import RecipeCore

/// A clean, plain page of one recipe (used for the PDF).
struct SharePage: View {
    let recipe: Recipe
    var body: some View {
        let r = recipe
        VStack(alignment: .leading, spacing: 12) {
            if r.heroPhoto != nil { PhotoView(photo: r.heroPhoto, maxPixel: 1200).frame(height: 220).clipShape(RoundedRectangle(cornerRadius: 12)) }
            Text(r.title).font(.system(size: 28, weight: .bold)).foregroundStyle(.black)
            let src = [r.source.name, r.source.place].filter { !$0.isEmpty }.joined(separator: " · ")
            if !src.isEmpty { Text(src).font(.system(size: 13)).foregroundStyle(.gray) }
            if !r.summary.isEmpty { Text(r.summary).font(.system(size: 13)).foregroundStyle(.black) }
            let facts = [r.servings > 0 ? "\(r.servings) servings" : "", r.prepMinutes > 0 ? "Prep \(TimeTemp.clock(r.prepMinutes * 60))" : "", r.cookMinutes > 0 ? "Cook \(TimeTemp.clock(r.cookMinutes * 60))" : "", r.ovenC.map { "\($0) °C" } ?? ""].filter { !$0.isEmpty }.joined(separator: "  ·  ")
            if !facts.isEmpty { Text(facts).font(.system(size: 12, weight: .semibold)).foregroundStyle(Color(red: 0.72, green: 0.40, blue: 0.29)) }
            Text("Ingredients").font(.system(size: 17, weight: .bold)).foregroundStyle(Color(red: 0.72, green: 0.40, blue: 0.29)).padding(.top, 4)
            ForEach(r.ingredients) { g in
                if !g.name.isEmpty { Text(g.name).font(.system(size: 13, weight: .semibold)).foregroundStyle(.black) }
                ForEach(g.items) { i in Text("•  " + IngredientParser.line(i, from: r.servings, to: r.servings)).font(.system(size: 13)).foregroundStyle(.black) }
            }
            Text("Steps").font(.system(size: 17, weight: .bold)).foregroundStyle(Color(red: 0.72, green: 0.40, blue: 0.29)).padding(.top, 4)
            ForEach(Array(r.steps.enumerated()), id: \.element.id) { n, s in
                Text("\(n + 1).  \(s.text)").font(.system(size: 13)).foregroundStyle(.black).fixedSize(horizontal: false, vertical: true)
            }
            if !r.notes.isEmpty {
                Text("Notes").font(.system(size: 17, weight: .bold)).foregroundStyle(Color(red: 0.72, green: 0.40, blue: 0.29)).padding(.top, 4)
                Text(r.notes).font(.system(size: 12)).foregroundStyle(.black).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(32).frame(width: 595, alignment: .leading).background(Color.white)
    }
}

@MainActor enum PDFMaker {
    static func make(_ r: Recipe) throws -> URL {
        let renderer = ImageRenderer(content: SharePage(recipe: r))
        renderer.proposedSize = ProposedViewSize(width: 595, height: nil)
        let safe = r.title.replacingOccurrences(of: "/", with: "-")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(safe.isEmpty ? "Recipe" : safe).pdf")
        var ok = false
        renderer.render { size, draw in
            var box = CGRect(origin: .zero, size: size)
            guard let c = CGContext(url as CFURL, mediaBox: &box, nil) else { return }
            c.beginPDFPage(nil); draw(c); c.endPDFPage(); c.closePDF(); ok = true
        }
        if !ok { throw CocoaError(.fileWriteUnknown) }
        return url
    }
}

struct RecipePDF: Transferable {
    let recipe: Recipe
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .pdf) { v in
            SentTransferredFile(try await MainActor.run { try PDFMaker.make(v.recipe) })
        }
    }
}
