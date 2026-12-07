import UIKit

/// Coleta o que o iOS permite a um app de terceiros ler:
/// armazenamento, bateria (nível/estado), Modo de Baixo Consumo e temperatura.
/// NÃO é possível ler saúde da bateria, ciclos, RAM de outros apps nem processos.
@MainActor
final class DeviceDiagnostics: ObservableObject {
    @Published var totalBytes: Int64 = 0
    @Published var availableBytes: Int64 = 0
    @Published var batteryLevel: Float = -1          // 0...1, -1 = desconhecido
    @Published var batteryState: UIDevice.BatteryState = .unknown
    @Published var lowPowerMode = false
    @Published var thermalState: ProcessInfo.ThermalState = .nominal

    var usedBytes: Int64 { max(totalBytes - availableBytes, 0) }
    var usedFraction: Double {
        totalBytes > 0 ? Double(usedBytes) / Double(totalBytes) : 0
    }

    init() { refresh() }

    func refresh() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        batteryLevel = UIDevice.current.batteryLevel
        batteryState = UIDevice.current.batteryState
        lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
        thermalState = ProcessInfo.processInfo.thermalState

        let url = URL(fileURLWithPath: NSHomeDirectory())
        let keys: Set<URLResourceKey> = [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey
        ]
        if let values = try? url.resourceValues(forKeys: keys) {
            totalBytes = Int64(values.volumeTotalCapacity ?? 0)
            availableBytes = values.volumeAvailableCapacityForImportantUsage ?? 0
        }
    }

    // MARK: - Nota de saúde (0...100)

    /// Heurística simples e transparente. Ajuste os pesos conforme o produto.
    var healthScore: Int {
        var score = 100.0

        // Armazenamento: penaliza acima de 70% de uso.
        if usedFraction > 0.7 {
            score -= min((usedFraction - 0.7) / 0.3, 1) * 40
        }
        // Temperatura.
        switch thermalState {
        case .nominal: break
        case .fair: score -= 5
        case .serious: score -= 20
        case .critical: score -= 35
        @unknown default: break
        }
        // Bateria baixa sem carregar.
        if batteryLevel >= 0, batteryLevel < 0.2, batteryState == .unplugged {
            score -= 10
        }
        return Int(max(score, 0).rounded())
    }

    var healthLabel: String {
        switch healthScore {
        case 85...: return "Ótimo"
        case 65..<85: return "Bom"
        case 40..<65: return "Atenção"
        default: return "Crítico"
        }
    }

    var thermalDescription: String {
        switch thermalState {
        case .nominal: return "Normal"
        case .fair: return "Levemente quente"
        case .serious: return "Quente"
        case .critical: return "Muito quente"
        @unknown default: return "Desconhecido"
        }
    }

    var batteryStateDescription: String {
        switch batteryState {
        case .charging: return "Carregando"
        case .full: return "Carregada"
        case .unplugged: return "Na bateria"
        default: return "Desconhecido"
        }
    }
}

func formatBytes(_ bytes: Int64) -> String {
    ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
}
