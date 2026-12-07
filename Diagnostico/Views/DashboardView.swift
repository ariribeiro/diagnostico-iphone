import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var diag: DeviceDiagnostics

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                ScoreRing(score: diag.healthScore, label: diag.healthLabel)
                    .frame(width: 180, height: 180)
                    .padding(.top)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    InfoCard(title: "Espaço livre",
                             value: formatBytes(diag.availableBytes),
                             detail: "de \(formatBytes(diag.totalBytes))",
                             symbol: "internaldrive")
                    InfoCard(title: "Bateria",
                             value: diag.batteryLevel >= 0 ? "\(Int(diag.batteryLevel * 100))%" : "—",
                             detail: diag.batteryStateDescription,
                             symbol: "battery.75percent")
                    InfoCard(title: "Temperatura",
                             value: diag.thermalDescription,
                             detail: "Estado térmico",
                             symbol: "thermometer.medium")
                    InfoCard(title: "Baixo consumo",
                             value: diag.lowPowerMode ? "Ativado" : "Desativado",
                             detail: "iOS \(UIDevice.current.systemVersion)",
                             symbol: "leaf")
                }
                .padding(.horizontal)
            }
        }
        .navigationTitle("Diagnóstico")
        .toolbar {
            Button { diag.refresh() } label: { Image(systemName: "arrow.clockwise") }
        }
        .onAppear { diag.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            diag.refresh()
        }
        .onReceive(NotificationCenter.default.publisher(for: ProcessInfo.thermalStateDidChangeNotification)) { _ in
            diag.refresh()
        }
    }
}

struct ScoreRing: View {
    let score: Int
    let label: String

    private var color: Color {
        switch score {
        case 85...: return .green
        case 65..<85: return .blue
        case 40..<65: return .orange
        default: return .red
        }
    }

    var body: some View {
        ZStack {
            Circle().stroke(Color.secondary.opacity(0.2), lineWidth: 16)
            Circle()
                .trim(from: 0, to: CGFloat(score) / 100)
                .stroke(color, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.8), value: score)
            VStack {
                Text("\(score)").font(.system(size: 48, weight: .bold, design: .rounded))
                Text(label).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Saúde do iPhone: \(score) de 100, \(label)")
    }
}

struct InfoCard: View {
    let title: String
    let value: String
    let detail: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title3.bold()).minimumScaleFactor(0.7).lineLimit(1)
            Text(detail).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}
