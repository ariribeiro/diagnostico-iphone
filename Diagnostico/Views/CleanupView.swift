import SwiftUI
import Photos

struct CleanupView: View {
    @EnvironmentObject var scanner: PhotoScanner

    var body: some View {
        List {
            switch scanner.status {
            case .idle:
                Section {
                    Text("Encontre capturas de tela, vídeos grandes e fotos parecidas. Tudo é analisado no seu aparelho; nada é enviado para fora.")
                        .font(.callout)
                    Button("Analisar fotos") { Task { await scanner.requestAndScan() } }
                }
            case .needsPermission:
                Section {
                    Text("Sem acesso às fotos. Libere em Ajustes para analisar.")
                    Button("Abrir Ajustes") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }
            case .scanning:
                Section {
                    HStack { ProgressView(); Text("Analisando…").padding(.leading, 8) }
                }
            case .done:
                Section("Encontrado") {
                    NavigationLink {
                        ReviewView(title: "Capturas de tela",
                                   assets: scanner.screenshots)
                    } label: {
                        row("Capturas de tela", "\(scanner.screenshots.count) itens", "camera.viewfinder")
                    }

                    NavigationLink {
                        ReviewView(title: "Vídeos grandes",
                                   assets: scanner.largeVideos.map(\.asset),
                                   sizes: Dictionary(uniqueKeysWithValues:
                                        scanner.largeVideos.map { ($0.id, $0.bytes) }))
                    } label: {
                        let total = scanner.largeVideos.reduce(Int64(0)) { $0 + $1.bytes }
                        row("Vídeos grandes", formatBytes(total), "video")
                    }

                    NavigationLink {
                        SimilarGroupsView()
                    } label: {
                        row("Fotos parecidas", "\(scanner.similarGroups.count) grupos", "square.on.square")
                    }
                }
                Section {
                    Button("Analisar novamente") { Task { await scanner.requestAndScan() } }
                }
            }
        }
        .navigationTitle("Limpeza")
    }

    private func row(_ title: String, _ detail: String, _ symbol: String) -> some View {
        Label {
            VStack(alignment: .leading) {
                Text(title)
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        } icon: { Image(systemName: symbol) }
    }
}

struct SimilarGroupsView: View {
    @EnvironmentObject var scanner: PhotoScanner

    var body: some View {
        List(Array(scanner.similarGroups.enumerated()), id: \.offset) { index, group in
            NavigationLink("Grupo \(index + 1) · \(group.count) fotos") {
                // Sugestão: manter a primeira (mais recente) e pré-selecionar o resto.
                ReviewView(title: "Grupo \(index + 1)",
                           assets: group,
                           preselect: Set(group.dropFirst().map(\.localIdentifier)))
            }
        }
        .navigationTitle("Fotos parecidas")
    }
}
