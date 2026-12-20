import SwiftUI

/// Long-lived application services. Their lifetime is owned by MiBandApp,
/// not by an individual SwiftUI screen or tab.
@MainActor
final class AppServices: ObservableObject {
    let navigation = NavigationViewModel()
    let bluetooth = BluetoothCentral()
    let watchBluetooth = BluetoothCentral(
        restoreIdentifier: "com.truongpink.MiBand.watch.central"
    )
    let miFitnessFolder = MiFitnessFolderStore()
}

@main
struct MiBandApp: App {
    @StateObject private var services = AppServices()

    var body: some Scene {
        WindowGroup {
            ContentView(services: services)
                .preferredColorScheme(.dark)
        }
    }
}
