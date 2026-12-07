import Photos
import Vision
import UIKit

struct VideoItem: Identifiable {
    let asset: PHAsset
    let bytes: Int64
    var id: String { asset.localIdentifier }
}

/// Varre a biblioteca de fotos (PhotoKit) em busca de itens que costumam ocupar espaço.
/// Compile no modo de linguagem Swift 5 (PHAsset não é Sendable).
@MainActor
final class PhotoScanner: ObservableObject {
    enum Status { case idle, needsPermission, scanning, done }

    @Published var status: Status = .idle
    @Published var screenshots: [PHAsset] = []
    @Published var largeVideos: [VideoItem] = []
    @Published var similarGroups: [[PHAsset]] = []

    func requestAndScan() async {
        let auth = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        guard auth == .authorized || auth == .limited else {
            status = .needsPermission
            return
        }
        status = .scanning
        screenshots = Self.fetchScreenshots()
        largeVideos = await Task.detached { Self.fetchLargeVideos(top: 50) }.value
        similarGroups = await Task.detached { Self.findSimilar(limit: 400) }.value
        status = .done
    }

    /// Apaga os assets. O iOS mostra a confirmação do sistema e os itens
    /// vão para "Apagados Recentemente" (recuperáveis por 30 dias).
    func delete(_ assets: [PHAsset]) async -> Bool {
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.deleteAssets(assets as NSArray)
            }
            let ids = Set(assets.map(\.localIdentifier))
            screenshots.removeAll { ids.contains($0.localIdentifier) }
            largeVideos.removeAll { ids.contains($0.id) }
            similarGroups = similarGroups
                .map { $0.filter { !ids.contains($0.localIdentifier) } }
                .filter { $0.count > 1 }
            return true
        } catch {
            return false
        }
    }

    // MARK: - Capturas de tela

    nonisolated static func fetchScreenshots() -> [PHAsset] {
        let opts = PHFetchOptions()
        opts.predicate = NSPredicate(
            format: "(mediaSubtypes & %d) != 0",
            PHAssetMediaSubtype.photoScreenshot.rawValue
        )
        opts.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        var out: [PHAsset] = []
        PHAsset.fetchAssets(with: .image, options: opts)
            .enumerateObjects { a, _, _ in out.append(a) }
        return out
    }

    // MARK: - Vídeos grandes

    nonisolated static func fetchLargeVideos(top: Int) -> [VideoItem] {
        var items: [VideoItem] = []
        PHAsset.fetchAssets(with: .video, options: nil).enumerateObjects { a, _, _ in
            items.append(VideoItem(asset: a, bytes: fileSize(of: a)))
        }
        return Array(items.sorted { $0.bytes > $1.bytes }.prefix(top))
    }

    /// "fileSize" não é API pública documentada, mas é amplamente usada.
    /// Se a Apple mudar, retorna 0 e a ordenação perde o sentido.
    nonisolated static func fileSize(of asset: PHAsset) -> Int64 {
        let res = PHAssetResource.assetResources(for: asset)
        guard let r = res.first, let n = r.value(forKey: "fileSize") as? CLong else { return 0 }
        return Int64(n)
    }

    // MARK: - Fotos parecidas (Vision)

    /// Compara "impressões digitais" de imagem. Distância menor = mais parecidas.
    /// O limiar (0.35) precisa ser calibrado com fotos reais.
    nonisolated static func findSimilar(limit: Int, threshold: Float = 0.35) -> [[PHAsset]] {
        let opts = PHFetchOptions()
        opts.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        opts.fetchLimit = limit
        let result = PHAsset.fetchAssets(with: .image, options: opts)

        let ro = PHImageRequestOptions()
        ro.isSynchronous = true
        ro.deliveryMode = .fastFormat
        ro.resizeMode = .fast
        ro.isNetworkAccessAllowed = false   // não baixa do iCloud

        var prints: [(asset: PHAsset, obs: VNFeaturePrintObservation)] = []
        result.enumerateObjects { asset, _, _ in
            var cg: CGImage?
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: CGSize(width: 256, height: 256),
                contentMode: .aspectFill,
                options: ro
            ) { img, _ in cg = img?.cgImage }
            guard let cg else { return }

            let request = VNGenerateImageFeaturePrintRequest()
            let handler = VNImageRequestHandler(cgImage: cg)
            if (try? handler.perform([request])) != nil,
               let obs = request.results?.first {
                prints.append((asset, obs))
            }
        }

        // Agrupamento guloso O(n²) — ok para algumas centenas de fotos.
        var used = Set<Int>()
        var groups: [[PHAsset]] = []
        for i in prints.indices where !used.contains(i) {
            var group = [prints[i].asset]
            for j in (i + 1)..<prints.count where !used.contains(j) {
                var distance: Float = 0
                if (try? prints[i].obs.computeDistance(&distance, to: prints[j].obs)) != nil,
                   distance < threshold {
                    group.append(prints[j].asset)
                    used.insert(j)
                }
            }
            if group.count > 1 {
                used.insert(i)
                groups.append(group)
            }
        }
        return groups
    }
}
