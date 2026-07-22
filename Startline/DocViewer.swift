import SwiftUI
import PDFKit

/// Opens one source document: PDFKit for PDFs (scroll + pinch-zoom built in),
/// a zoomable image view for PNG/JPG. Loads bytes from the server.
struct DocViewer: View {
    let event: String
    let file: DocFile

    @State private var data: Data?
    @State private var error: String?

    var body: some View {
        Group {
            if let data {
                if file.isImage {
                    ZoomableImage(data: data)
                } else {
                    PDFKitView(data: data)
                }
            } else if let error {
                ContentUnavailableView("Can't open document",
                    systemImage: "exclamationmark.triangle", description: Text(error))
            } else {
                ProgressView("Opening \(file.filename)…")
            }
        }
        .navigationTitle(file.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let url = APIClient.fileURL(event: event, path: file.path), data != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: url) { Image(systemName: "square.and.arrow.up") }
                }
            }
        }
        .task { await load() }
    }

    private func load() async {
        guard let url = APIClient.fileURL(event: event, path: file.path) else {
            error = "Bad file URL"; return
        }
        do {
            var req = URLRequest(url: url)
            req.timeoutInterval = 60
            let (bytes, _) = try await URLSession.shared.data(for: req)
            data = bytes
        } catch {
            self.error = error.localizedDescription
        }
    }
}

private struct PDFKitView: UIViewRepresentable {
    let data: Data
    func makeUIView(context: Context) -> PDFView {
        let v = PDFView()
        v.autoScales = true
        v.displayMode = .singlePageContinuous
        v.displayDirection = .vertical
        v.document = PDFDocument(data: data)
        return v
    }
    func updateUIView(_ view: PDFView, context: Context) {
        if view.document == nil { view.document = PDFDocument(data: data) }
    }
}

/// Pinch-to-zoom + pan for map/notice images.
private struct ZoomableImage: View {
    let data: Data
    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1

    var body: some View {
        GeometryReader { geo in
            ScrollView([.horizontal, .vertical]) {
                if let ui = UIImage(data: data) {
                    Image(uiImage: ui)
                        .resizable()
                        .scaledToFit()
                        .frame(width: geo.size.width * scale,
                               height: geo.size.height * scale)
                        .gesture(
                            MagnificationGesture()
                                .onChanged { scale = min(max(lastScale * $0, 1), 5) }
                                .onEnded { _ in lastScale = scale }
                        )
                } else {
                    Text("Unsupported image").foregroundStyle(.secondary)
                }
            }
        }
    }
}
