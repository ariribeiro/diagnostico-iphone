import SwiftUI
import Photos

/// Grade de miniaturas com seleção e exclusão com confirmação.
struct ReviewView: View {
    @EnvironmentObject var scanner: PhotoScanner

    let title: String
    let assets: [PHAsset]
    var sizes: [String: Int64] = [:]
    var preselect: Set<String> = []

    @State private var selected: Set<String> = []
    @State private var confirming = false
    @State private var failed = false

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 2)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 2) {
                ForEach(assets, id: \.localIdentifier) { asset in
                    let isOn = selected.contains(asset.localIdentifier)
                    ZStack(alignment: .topTrailing) {
                        AssetThumbnail(asset: asset)
                            .aspectRatio(1, contentMode: .fill)
                            .clipped()
                            .opacity(isOn ? 0.6 : 1)
                        Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(isOn ? Color.accentColor : .white)
                            .padding(6)
                        if let bytes = sizes[asset.localIdentifier] {
                            Text(formatBytes(bytes))
                                .font(.caption2.bold()).padding(3)
                                .background(.black.opacity(0.6)).foregroundStyle(.white)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { toggle(asset.localIdentifier) }
                }
            }
        }
        .navigationTitle(title)
        .toolbar {
            ToolbarItem(placement: .bottomBar) {
                Button(role: .destructive) { confirming = true } label: {
                    Text("Apagar \(selected.count) selecionados")
                }
                .disabled(selected.isEmpty)
            }
        }
        .confirmationDialog("Apagar \(selected.count) itens?",
                            isPresented: $confirming, titleVisibility: .visible) {
            Button("Apagar", role: .destructive) { Task { await deleteSelected() } }
        } message: {
            Text("Os itens ficam em “Apagados Recentemente” por 30 dias.")
        }
        .alert("Não foi possível apagar", isPresented: $failed) { Button("OK") {} }
        .onAppear { if selected.isEmpty { selected = preselect } }
    }

    private func toggle(_ id: String) {
        if selected.contains(id) { selected.remove(id) } else { selected.insert(id) }
    }

    private func deleteSelected() async {
        let toDelete = assets.filter { selected.contains($0.localIdentifier) }
        if await scanner.delete(toDelete) { selected.removeAll() } else { failed = true }
    }
}

struct AssetThumbnail: View {
    let asset: PHAsset
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Color.gray.opacity(0.2)
            }
        }
        .task(id: asset.localIdentifier) {
            let opts = PHImageRequestOptions()
            opts.deliveryMode = .opportunistic
            opts.isNetworkAccessAllowed = false
            PHImageManager.default().requestImage(
                for: asset, targetSize: CGSize(width: 300, height: 300),
                contentMode: .aspectFill, options: opts
            ) { img, _ in
                if let img { DispatchQueue.main.async { self.image = img } }
            }
        }
    }
}
