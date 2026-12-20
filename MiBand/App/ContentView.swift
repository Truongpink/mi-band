import SwiftUI

private enum MainTab: Hashable {
    case watch
    case navigation
    case settings
}

struct ContentView: View {
    @StateObject private var navigation = NavigationViewModel()
    @StateObject private var bluetooth = BluetoothCentral()
    @StateObject private var watchBluetooth = BluetoothCentral(restoreIdentifier: "com.truongpink.MiBand.watch.central")
    @StateObject private var miFitnessFolder = MiFitnessFolderStore()
    @State private var selectedTab: MainTab = .watch

    var body: some View {
        TabView(selection: $selectedTab) {
            WatchOverviewScreen(folderStore: miFitnessFolder, bluetooth: watchBluetooth)
                .tag(MainTab.watch)
                .tabItem { Label("Đồng hồ", systemImage: "applewatch") }

            NavigationScreen(viewModel: navigation, bluetooth: bluetooth)
                .tag(MainTab.navigation)
                .tabItem { Label("Dẫn đường", systemImage: "location.north.fill") }

            SettingsScreen()
                .tag(MainTab.settings)
                .tabItem { Label("Cài đặt", systemImage: "gearshape.fill") }
        }
        .toolbar(.hidden, for: .tabBar)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack(spacing: 4) {
                tabButton("Đồng hồ", systemImage: "applewatch", tab: .watch)
                tabButton("Dẫn đường", systemImage: "location.north.fill", tab: .navigation)
                tabButton("Cài đặt", systemImage: "gearshape.fill", tab: .settings)
            }
            .padding(6)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.9), lineWidth: 1))
            .frame(maxWidth: 320)
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 8)
        }
        .tint(.cyan)
    }

    private func tabButton(_ title: String, systemImage: String, tab: MainTab) -> some View {
        Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 23, weight: .semibold))
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(selectedTab == tab ? Color.blue : Color.primary)
            .frame(maxWidth: .infinity, minHeight: 58)
            .background {
                if selectedTab == tab {
                    Capsule().fill(Color.primary.opacity(0.09))
                }
            }
        }
        .buttonStyle(.plain)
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
                    Label("MapKit, tiến trình tuyến đường và tự tính lại: đã tích hợp mã, chờ thử", systemImage: "map")
                    Label("Tab Đồng hồ: BLE, Xiaomi V2 và khóa Mi Fitness đã nối mã, chờ kiểm thử", systemImage: "applewatch")
                    Label("Bluetooth trong luồng Dẫn đường: giữ nguyên, xử lý ở giai đoạn sau", systemImage: "dot.radiowaves.left.and.right")
                    Label("Gửi chỉ dẫn theo mốc rẽ: đã tích hợp mã, chờ thử", systemImage: "arrow.up.circle")
                    Label("Vị trí nền và cấu hình Bluetooth: còn phục vụ luồng Dẫn đường, cần kiểm thử iPhone", systemImage: "location")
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
