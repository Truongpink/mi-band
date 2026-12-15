import SwiftUI

struct ContentView: View {
    @StateObject private var navigation = NavigationViewModel()
    @StateObject private var bluetooth = BluetoothCentral()

    var body: some View {
        TabView {
            NavigationScreen(viewModel: navigation)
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
                    LabeledContent("Nền tảng", value: "iOS 17 trở lên")
                    LabeledContent("Phiên bản", value: "0.1.0 – nền tảng ban đầu")
                }
                Section("Trạng thái phát triển") {
                    Label("Bản đồ và tính tuyến đường: nền tảng ban đầu", systemImage: "map")
                    Label("Phát hiện BLE: nền tảng ban đầu", systemImage: "dot.radiowaves.left.and.right")
                    Label("Xác thực Xiaomi: chưa triển khai", systemImage: "lock")
                    Label("Gửi chỉ dẫn lên vòng: chưa kiểm thử", systemImage: "arrow.up.circle")
                }
                Section("Lưu ý iOS") {
                    Text("iOS không cho ứng dụng đọc nội dung thông báo Google Maps hoặc ứng dụng khác. Ứng dụng dùng bản đồ và tuyến đường riêng.")
                    Text("Kết nối Bluetooth ở đây chưa đồng nghĩa đã xác thực giao thức Xiaomi hoặc gửi được nội dung lên vòng.")
                }
            }
            .navigationTitle("Cài đặt")
        }
    }
}
