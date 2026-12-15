# Mi Band Navigator for iOS

Ứng dụng iOS độc lập đang được phát triển cho **Xiaomi Smart Band 9**, lấy các yêu cầu chức năng công khai của [BandNav](https://github.com/minhngoc2512/bandnav) làm tài liệu tham khảo.

> **Trạng thái:** SwiftUI + MapKit, phát hiện BLE FE95, tích hợp giao thức Xiaomi V2, lưu auth key vào Keychain và nhập khóa từ thư mục Mi Fitness qua Files. Chưa build/test trên iPhone và vòng thật; không coi mã nguồn đã commit là bằng chứng đã hoạt động.

## Mục tiêu
- Tìm kiếm điểm đến, tính tuyến đường ô tô và hiển thị các bước rẽ bằng MapKit.
- Theo dõi vị trí khi ứng dụng được cấp quyền.
- Phát hiện thiết bị FE95 và kiểm tra kênh BLE V2 RX 005E / TX 005F.
- Nhập auth key 16 byte từ thư mục Mi Fitness hoặc nhập thủ công; lưu cục bộ trong iPhone Keychain.
- Xác thực, mã hóa phiên và đọc pin.
- Gửi thử chỉ dẫn lên vòng dưới dạng notification Xiaomi.
- Giai đoạn tiếp theo: triển khai app/RPK BandNav để có màn hình điều hướng thường trực và cập nhật tự động.

## Khác biệt iOS
iOS không cung cấp Notification Listener để đọc nội dung thông báo Google Maps từ ứng dụng khác. Ứng dụng dùng bản đồ và tuyến đường riêng. Quyền chạy nền CoreLocation/CoreBluetooth cũng bị giới hạn; cần kiểm thử trên iPhone thật trước khi tuyên bố hỗ trợ dẫn đường liên tục khi khóa màn hình.

## Cấu trúc
- `MiBand/App`: điểm vào SwiftUI và giao diện chính.
- `MiBand/Features/Navigation`: tìm kiếm, định tuyến và hiển thị các bước rẽ.
- `MiBand/Features/Device`: phát hiện thiết bị, GATT, xác thực, Keychain và nhập khóa.
- `MiBand/Models`: mô hình dữ liệu chỉ dẫn.
- `.github/workflows/ios-ipa.yml`: build IPA đã ký (cần Apple signing secrets).
- `.github/workflows/ios-unsigned-ipa.yml`: build IPA chưa ký để kiểm tra biên dịch/sideload.

## Build IPA
Cả hai workflow chỉ chạy khi quản trị viên chủ động chọn **Actions → workflow → Run workflow**.

- **Build Unsigned iOS IPA:** không cần Apple certificate; tạo IPA chưa ký. IPA này không cài trực tiếp bằng cách chạm vào file, cần SideStore/AltStore hoặc công cụ ký tương thích. GitHub lưu artifact trong gói tải xuống; bên trong có file `.ipa`.
- **Build iOS IPA:** tạo IPA đã ký, cần repository secrets `IOS_CERTIFICATE_BASE64`, `IOS_CERTIFICATE_PASSWORD`, `IOS_PROVISIONING_PROFILE_BASE64`, `IOS_TEAM_ID`, `IOS_BUNDLE_ID`. Bundle ID mặc định là `com.truongpink.MiBand`. Ad Hoc yêu cầu UDID iPhone đã đăng ký.

Không commit certificate, profile, auth key hoặc bí mật vào repository.

## Nguồn tham khảo và quyền sử dụng
Repo Android nguồn công khai README, trang giới thiệu, ảnh minh họa và bản vá Gadgetbridge; APK Android không phải mã nguồn có thể chuyển đổi trực tiếp. README nguồn nêu Navigator hiện hành là phần mềm miễn phí, không được bán lại. Repo này là triển khai iOS độc lập, không sao chép APK, mã độc quyền hoặc tài sản hình ảnh nguồn.

Quy trình sử dụng: kết nối vòng trước, sau đó chọn thư mục Mi Fitness hoặc file manifest.sqlite trong tab Thiết bị; chọn đúng khóa theo tên/MAC, rồi xác thực. Nếu Files không cho truy cập thư mục Mi Fitness, có thể nhập khóa 32 ký tự hex thủ công. Đã đối chiếu tài liệu công khai của [band9-rust-ios](https://github.com/ireescc277-dotcom/band9-rust-ios): dự án ghi nhận BLE V2 trên một Xiaomi Smart Band 9 Ceramic Special Edition; không chứng minh mọi biến thể/firmware đều tương thích. Dùng làm tài liệu nghiên cứu, không sao chép mã nguồn. Phần giao thức V2 và bộ đọc auth key trong repository này được dùng theo MIT từ [Freeband](https://github.com/cobanov/freeband), có giữ thông báo bản quyền tại `LICENSES/Freeband-MIT.txt`; Freeband chưa xác nhận Mi Band 9 trong danh sách thiết bị đã kiểm thử.

- [BandNav nguồn](https://github.com/minhngoc2512/bandnav)
- [Apple MapKit](https://developer.apple.com/documentation/mapkit)
- [Apple CoreBluetooth](https://developer.apple.com/documentation/corebluetooth)
- [Apple CoreLocation](https://developer.apple.com/documentation/corelocation)

Chưa phát hành IPA. Chưa xác nhận xác thực và hiển thị thông báo trên chiếc Mi Band 9 của anh.
