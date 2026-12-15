import SwiftUI

struct ContentView: View {
    @StateObject private var navigation = NavigationViewModel()
    @StateObject private var bluetooth = BluetoothCentral()

    var body: some View {
        TabView {
            NavigationScreen(viewModel: navigation, bluetooth: bluetooth)
                .tabItem { Label("Dẫn đường", systemImage: "map") }
            DeviceScreen(bluetooth: bluetooth)
                .tabItem { Label("Thiết bị", systemImage: "applewatch") }
            SettingsScreen()
                .tabItem { Label("Cài đặt", systemImage: "gearshape") }
        }
        .tint(.cyan)
    }
}

private struct SettingsScreen: View {
    var body: some View {
        NavigationStack {
            List {
                Section("Ứng dụng") {
                    LabeledContent("Thiết bị mục tiêu", value: "Xiaomi Smart Band 9")
                    LabeledContent("Nền tảng", value: "iOS 16 trở lên")
                    LabeledContent("Phiên bản", value: "0.1.0 – nền tảng ban đầu")
                }
                Section("Trạng thái phát triển") {
                    Label("Bản đồ và tính tuyến đường: nền tảng ban đầu", systemImage: "map")
                    Label("BLE V2 FE95: đang tích hợp xác thực", systemImage: "dot.radiowaves.left.and.right")
                    Label("Xác thực Xiaomi và pin: cần kiểm thử trên vòng", systemImage: "lock")
                    Label("Gửi chỉ dẫn: thử nghiệm qua notification", systemImage: "arrow.up.circle")
                    Label("RPK điều hướng thường trực: chưa triển khai", systemImage: "app")
                }
                Section("Lưu ý iOS") {
                    Text("iOS không cho ứng dụng đọc nội dung thông báo Google Maps hoặc ứng dụng khác. Ứng dụng dùng bản đồ và tuyến đường riêng.")
                    Text("Chạy nền, xác thực BLE và hiển thị trên vòng phải được kiểm thử trên thiết bị thật.")
                }
            }
            .navigationTitle("Cài đặt")
        }
    }
}
