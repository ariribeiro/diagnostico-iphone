# Diagnóstico — esqueleto SwiftUI (iOS 16+)

## Como usar
1. No Xcode: **File › New › Project › iOS › App** (Interface: SwiftUI, Language: Swift), nome `Diagnostico`.
2. Apague o `ContentView.swift` e o `DiagnosticoApp.swift` gerados.
3. Arraste a pasta `Diagnostico/` deste repositório para o projeto (marque "Copy items").
4. Em **Info** do target, adicione:
   - `NSPhotoLibraryUsageDescription` = "Para encontrar fotos duplicadas, capturas de tela e vídeos grandes. A análise acontece no seu aparelho."
5. Build Settings › **Swift Language Version = Swift 5** (PHAsset não é `Sendable` no modo Swift 6).
6. Rode em um **aparelho real**: o simulador tem pouca foto e bateria simulada.

## Estrutura
```
DiagnosticoApp.swift          ponto de entrada, injeta os serviços
Services/DeviceDiagnostics    armazenamento, bateria, temperatura, nota 0–100
Services/PhotoScanner         PhotoKit + Vision: screenshots, vídeos grandes, fotos parecidas
Views/RootView                TabView
Views/DashboardView           nota em anel + cartões
Views/CleanupView             resultados da varredura
Views/ReviewView              grade de miniaturas, seleção e exclusão
Views/StorageView             uso do disco + guia para "Descarregar App"
Views/BatteryChecklistView    estado atual + checklist persistido
```

## Pontos a calibrar / limitações
- Limiar de similaridade (`threshold = 0.35`) precisa de teste com fotos reais.
- O tamanho dos vídeos usa `PHAssetResource` + KVC `"fileSize"` (não documentado).
- A varredura de similares é O(n²) e limitada às 400 fotos mais recentes; para a biblioteca inteira, processe em lotes e faça cache dos feature prints.
- O iOS não deixa ler saúde da bateria, RAM, processos nem cache de outros apps.
- Não prometa "acelerar" ou "limpar RAM" na App Store: a revisão rejeita.

## Próximos passos
Limpeza de contatos duplicados (`Contacts`), eventos antigos (`EventKit`), cache do próprio app, localização em pt-BR/en via `String Catalog`, testes unitários do `healthScore`.
