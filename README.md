# Mi Band Navigator for iOS

Ứng dụng iOS độc lập đang được phát triển cho **Xiaomi Smart Band 9**, lấy các yêu cầu chức năng công khai của [BandNav](https://github.com/minhngoc2512/bandnav) làm tài liệu tham khảo.

> **Trạng thái:** nền tảng SwiftUI, tìm tuyến đường bằng MapKit và phát hiện thiết bị BLE đang ở giai đoạn khởi tạo. Giao thức Xiaomi xác thực/mã hóa và gửi ứng dụng điều hướng lên vòng chưa được triển khai hoặc kiểm thử trên thiết bị thật. Kết nối BLE cơ bản không đồng nghĩa đã hỗ trợ điều hướng.

## Mục tiêu
- Tìm kiếm điểm đến, tính tuyến đường ô tô và hiển thị các bước rẽ bằng MapKit.
- Theo dõi vị trí khi ứng dụng được cấp quyền.
- Phát hiện và kết nối Bluetooth Low Energy.
- Sau khi xác minh giao thức Mi Band 9, gửi hướng rẽ, khoảng cách và tên đường lên vòng.
- Xử lý trạng thái kết nối và lỗi rõ ràng; không giả lập gửi thành công.

## Khác biệt iOS
iOS không cung cấp Notification Listener để đọc nội dung thông báo Google Maps từ ứng dụng khác. Ứng dụng dùng bản đồ và tuyến đường riêng. Quyền chạy nền CoreLocation/CoreBluetooth cũng bị giới hạn; cần kiểm thử trên iPhone thật trước khi tuyên bố hỗ trợ dẫn đường liên tục khi khóa màn hình.

## Cấu trúc
- `MiBand/App`: điểm vào SwiftUI và giao diện chính.
- `MiBand/Features/Navigation`: tìm kiếm, định tuyến và hiển thị các bước rẽ.
- `MiBand/Features/Device`: phát hiện/kết nối BLE (chưa có giao thức Xiaomi).
- `MiBand/Models`: mô hình dữ liệu chỉ dẫn.
- `.github/workflows/ios-ipa.yml`: build IPA thủ công trên macOS runner.

## Build IPA
Workflow chỉ chạy khi quản trị viên chủ động chọn **Actions → Build iOS IPA → Run workflow**. Cần cấu hình repository secrets:
- `IOS_CERTIFICATE_BASE64`: chứng chỉ Apple dạng P12 đã mã hóa Base64.
- `IOS_CERTIFICATE_PASSWORD`: mật khẩu P12.
- `IOS_PROVISIONING_PROFILE_BASE64`: provisioning profile dạng Base64.
- `IOS_TEAM_ID`: Apple Developer Team ID.
- `IOS_BUNDLE_ID`: Bundle ID khớp profile (mặc định `com.truongpink.MiBand`).

Cài IPA trực tiếp cần profile phù hợp; Ad Hoc yêu cầu UDID iPhone đã đăng ký. Chưa có chứng chỉ/profile thì không thể tạo IPA đã ký để cài. Không commit certificate, profile, auth key hoặc bí mật vào repository.

## Nguồn tham khảo và quyền sử dụng
Repo Android nguồn công khai README, trang giới thiệu, ảnh minh họa và bản vá Gadgetbridge; APK Android không phải mã nguồn có thể chuyển đổi trực tiếp. README nguồn nêu Navigator hiện hành là phần mềm miễn phí, không được bán lại. Repo này là triển khai iOS độc lập, không sao chép APK, mã độc quyền hoặc tài sản hình ảnh nguồn.

- [BandNav nguồn](https://github.com/minhngoc2512/bandnav)
- [Apple MapKit](https://developer.apple.com/documentation/mapkit)
- [Apple CoreBluetooth](https://developer.apple.com/documentation/corebluetooth)
- [Apple CoreLocation](https://developer.apple.com/documentation/corelocation)

Chưa phát hành IPA. Chưa xác nhận tương thích giao thức Mi Band 9 trên phần cứng thật.
