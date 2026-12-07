import SwiftUI

struct StorageView: View {
    @EnvironmentObject var diag: DeviceDiagnostics

    var body: some View {
        List {
            Section("Uso do aparelho") {
                VStack(alignment: .leading, spacing: 8) {
                    ProgressView(value: diag.usedFraction)
                        .tint(diag.usedFraction > 0.9 ? .red : diag.usedFraction > 0.75 ? .orange : .blue)
                    HStack {
                        Text("\(formatBytes(diag.usedBytes)) usados")
                        Spacer()
                        Text("\(formatBytes(diag.availableBytes)) livres")
                    }
                    .font(.caption).foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section("Maior ganho de espaço") {
                Text("O iOS não permite que um app veja o tamanho de outros apps. Para descarregar apps que você quase não usa (mantém os dados), vá em:")
                    .font(.callout)
                Label("Ajustes › Geral › Armazenamento do iPhone", systemImage: "gearshape")
                    .font(.callout.bold())
                Text("Toque no app e escolha “Descarregar App”. Ative também “Descarregar Apps Não Usados”.")
                    .font(.footnote).foregroundStyle(.secondary)
            }

            Section("Dicas") {
                Label("Fotos › Otimizar Armazenamento do iPhone", systemImage: "photo")
                Label("Mensagens › Manter Mensagens: 1 ano", systemImage: "message")
                Label("Safari › Limpar Histórico e Dados", systemImage: "safari")
            }
            .font(.callout)
        }
        .navigationTitle("Armazenamento")
        .onAppear { diag.refresh() }
    }
}
