# Mi Band Navigator for iOS

Ứng dụng iOS độc lập đang được phát triển cho **Xiaomi Smart Band 9**, lấy các yêu cầu chức năng công khai của [BandNav](https://github.com/minhngoc2512/bandnav) làm tài liệu tham khảo.

> **Trạng thái:** nền tảng SwiftUI, tìm tuyến đường bằng MapKit và phát hiện thiết bị BLE đang ở giai đoạn khởi tạo. Giao thức Xiaomi xác thực/mã hóa và gửi ứng dụng điều hướng lên vòng chưa được triển khai hoặc kiểm thử trên thiết bị của anh. Kết nối BLE cơ bản không đồng nghĩa đã hỗ trợ điều hướng.

## Mục tiêu
- Tìm kiếm điểm đến, tính tuyến đường ô tô và hiển thị các bước rẽ bằng MapKit.
- Theo dõi vị trí khi ứng dụng được cấp quyền.
- Phát hiện thiết bị FE95 và kiểm tra kênh BLE V2 RX 005E / TX 005F.
- Triển khai xác thực Xiaomi, mã hóa và gửi hướng rẽ sau khi xác minh trên thiết bị thật.
- Xử lý trạng thái kết nối và lỗi rõ ràng; không giả lập gửi thành công.

## Khác biệt iOS
iOS không cung cấp Notification Listener để đọc nội dung thông báo Google Maps từ ứng dụng khác. Ứng dụng dùng bản đồ và tuyến đường riêng. Quyền chạy nền CoreLocation/CoreBluetooth cũng bị giới hạn; cần kiểm thử trên iPhone thật trước khi tuyên bố hỗ trợ dẫn đường liên tục khi khóa màn hình.

## Cấu trúc
- `MiBand/App`: điểm vào SwiftUI và giao diện chính.
- `MiBand/Features/Navigation`: tìm kiếm, định tuyến và hiển thị các bước rẽ.
- `MiBand/Features/Device`: phát hiện thiết bị, GATT và kết nối BLE.
- `MiBand/Models`: mô hình dữ liệu chỉ dẫn.
- `.github/workflows/ios-ipa.yml`: build IPA đã ký (cần Apple signing secrets).
- `.github/workflows/ios-unsigned-ipa.yml`: build IPA chưa ký để kiểm tra biên dịch/sideload.

## Build IPA
Cả hai workflow chỉ chạy khi quản trị viên chủ động chọn **Actions → workflow → Run workflow**.

- **Build Unsigned iOS IPA:** không cần Apple certificate; tạo IPA chưa ký. IPA này không cài trực tiếp bằng cách chạm vào file, cần SideStore/AltStore hoặc công cụ ký tương thích. GitHub lưu artifact trong gói tải xuống; bên trong có file `.ipa`.
- **Build iOS IPA:** tạo IPA đã ký, cần repository secrets:
  - `IOS_CERTIFICATE_BASE64`: chứng chỉ Apple dạng P12 đã mã hóa Base64.
  - `IOS_CERTIFICATE_PASSWORD`: mật khẩu P12.
  - `IOS_PROVISIONING_PROFILE_BASE64`: provisioning profile dạng Base64.
  - `IOS_TEAM_ID`: Apple Developer Team ID.
  - `IOS_BUNDLE_ID`: Bundle ID khớp profile (mặc định `com.truongpink.MiBand`).

Cài IPA trực tiếp cần profile phù hợp; Ad Hoc yêu cầu UDID iPhone đã đăng ký. Không commit certificate, profile, auth key hoặc bí mật vào repository.

## Nguồn tham khảo và quyền sử dụng
Repo Android nguồn công khai README, trang giới thiệu, ảnh minh họa và bản vá Gadgetbridge; APK Android không phải mã nguồn có thể chuyển đổi trực tiếp. README nguồn nêu Navigator hiện hành là phần mềm miễn phí, không được bán lại. Repo này là triển khai iOS độc lập, không sao chép APK, mã độc quyền hoặc tài sản hình ảnh nguồn.

Để nghiên cứu giao thức iOS, đã đối chiếu tài liệu công khai của [band9-rust-ios](https://github.com/ireescc277-dotcom/band9-rust-ios): README dự án ghi nhận đã kiểm chứng BLE V2 trên một Xiaomi Smart Band 9 Ceramic Special Edition; không chứng minh mọi phiên bản Mi Band 9 đều tương thích. Repository đó được dùng làm tài liệu nghiên cứu, không sao chép mã nguồn. Cũng tham khảo [Freeband](https://github.com/cobanov/freeband) về BLE V2 iOS; dự án này chưa xác nhận Mi Band 9 trong danh sách thiết bị đã kiểm thử.

- [BandNav nguồn](https://github.com/minhngoc2512/bandnav)
- [Apple MapKit](https://developer.apple.com/documentation/mapkit)
- [Apple CoreBluetooth](https://developer.apple.com/documentation/corebluetooth)
- [Apple CoreLocation](https://developer.apple.com/documentation/corelocation)

Chưa phát hành IPA. Chưa xác nhận tương thích giao thức Mi Band 9 của thiết bị anh.
