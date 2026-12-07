import SwiftUI

struct ChecklistItem: Identifiable, Codable {
    let id: String
    let title: String
    let hint: String
}

struct BatteryChecklistView: View {
    @EnvironmentObject var diag: DeviceDiagnostics
    @AppStorage("doneChecklist") private var doneRaw = ""   // ids separados por vírgula

    private let items: [ChecklistItem] = [
        .init(id: "bgrefresh", title: "Reduzir atualização em segundo plano",
              hint: "Ajustes › Geral › Atualização em Segundo Plano"),
        .init(id: "location", title: "Revisar apps com localização “Sempre”",
              hint: "Ajustes › Privacidade e Segurança › Serviços de Localização"),
        .init(id: "brightness", title: "Ativar brilho automático",
              hint: "Ajustes › Acessibilidade › Tamanho do Texto e Visor"),
        .init(id: "update", title: "Manter o iOS atualizado",
              hint: "Ajustes › Geral › Atualização de Software"),
        .init(id: "restart", title: "Reiniciar o aparelho de vez em quando",
              hint: "Desligue e ligue novamente uma vez por semana"),
        .init(id: "health", title: "Conferir a Saúde da Bateria",
              hint: "Ajustes › Bateria › Saúde da Bateria (o iOS não permite ao app ler isso)")
    ]

    private var done: Set<String> { Set(doneRaw.split(separator: ",").map(String.init)) }

    var body: some View {
        List {
            Section("Agora") {
                LabeledContent("Nível",
                               value: diag.batteryLevel >= 0 ? "\(Int(diag.batteryLevel * 100))%" : "—")
                LabeledContent("Estado", value: diag.batteryStateDescription)
                LabeledContent("Baixo consumo", value: diag.lowPowerMode ? "Ativado" : "Desativado")
                LabeledContent("Temperatura", value: diag.thermalDescription)
            }

            Section("Checklist para deixar mais leve") {
                ForEach(items) { item in
                    Button { toggle(item.id) } label: {
                        HStack(alignment: .top) {
                            Image(systemName: done.contains(item.id) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(done.contains(item.id) ? .green : .secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title).foregroundStyle(.primary)
                                Text(item.hint).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Bateria")
        .onAppear { diag.refresh() }
    }

    private func toggle(_ id: String) {
        var s = done
        if s.contains(id) { s.remove(id) } else { s.insert(id) }
        doneRaw = s.sorted().joined(separator: ",")
    }
}
