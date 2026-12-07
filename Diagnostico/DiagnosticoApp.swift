import SwiftUI

@main
struct DiagnosticoApp: App {
    @StateObject private var diagnostics = DeviceDiagnostics()
    @StateObject private var scanner = PhotoScanner()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(diagnostics)
                .environmentObject(scanner)
        }
    }
}
