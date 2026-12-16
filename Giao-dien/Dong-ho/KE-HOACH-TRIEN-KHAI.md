# Kế hoạch triển khai tab Đồng hồ

> Tài liệu lộ trình gốc cho tab **Đồng hồ** của Mi Band. Giữ nguyên 7 giai đoạn; mọi thay đổi phạm vi hoặc thứ tự phải được Shin duyệt.
>
> Repository: https://github.com/Truongpink/mi-band  
> Thư mục thiết kế tham chiếu: [Giao-dien/Dong-ho](https://github.com/Truongpink/mi-band/tree/main/Giao-dien/Dong-ho)  
> Nhánh làm việc: `main`

## Quy ước trạng thái và bằng chứng

- **CHƯA BẮT ĐẦU**: chưa triển khai.
- **ĐANG THỰC HIỆN**: đang có thay đổi hoặc công việc dở dang.
- **IMPLEMENTED**: đã sửa source/tài liệu; chưa đồng nghĩa build hoặc chạy được.
- **BUILD-VERIFIED**: build đã chạy và thành công.
- **DEVICE-VERIFIED**: đã kiểm tra trên iPhone/đồng hồ thật ở mức phù hợp.
- **HOÀN THÀNH**: đáp ứng tiêu chí nghiệm thu của giai đoạn và có bằng chứng tương ứng.
- **BLOCKED**: bị chặn; phải ghi rõ nguyên nhân và điều kiện cần để tiếp tục.
- Không tự suy diễn phần trăm tiến độ. Chỉ cập nhật trạng thái khi có bằng chứng; không đánh dấu tính năng hoạt động chỉ vì source có mặt.

## Tổng quan tiến độ

| Giai đoạn | Nội dung | Trạng thái hiện tại |
|---|---|---|
| 1 | Khảo sát và phân tích | **HOÀN THÀNH – theo tiến trình đã xác nhận trong cuộc trò chuyện** |
| 2 | Màn hình tổng quan | **IMPLEMENTED – CHỜ KIỂM CHỨNG** |
| 3 | Thông tin thiết bị và ứng dụng | **IMPLEMENTED – MỘT PHẦN; CHỜ KIỂM CHỨNG** |
| 4 | Chọn và đọc thư mục Mi Fitness (không xác thực BLE/Auth Key) | IMPLEMENTED – SOURCE REVIEWED; CHỜ BUILD-VERIFIED / DEVICE-VERIFIED |
| 5 | Tùy chỉnh giao diện | **IMPLEMENTED – MỘT PHẦN; CHỜ KIỂM CHỨNG** |
| 6 | Thông tin và cảnh báo | **IMPLEMENTED – MỘT PHẦN; CHỜ BUILD-VERIFIED / DEVICE-VERIFIED** |
| 7 | Tích hợp và nghiệm thu | CHƯA BẮT ĐẦU |

**Tiến độ tổng thể:** Chưa tính phần trăm. Bảy giai đoạn có khối lượng và tiêu chí nghiệm thu khác nhau; không lấy tỷ lệ số giai đoạn hoàn thành làm phần trăm sản phẩm.

---

## Giai đoạn 1 – Khảo sát và phân tích

**Trạng thái:** HOÀN THÀNH – theo tiến trình đã xác nhận ngày 2026-12-16 trong cuộc trò chuyện.  
**Bằng chứng hiện có:** đã thống nhất khảo sát bộ ảnh trong `Giao-dien/Dong-ho`, phân loại nhóm chức năng và xác định thứ tự triển khai.  
**Giới hạn:** lần cập nhật tài liệu này chưa kiểm tra lại trực tiếp toàn bộ ảnh trong repository; không coi đây là xác nhận mới về số lượng hoặc nội dung từng ảnh.

### Công việc
- [x] Ghi nhận thư mục ảnh tham chiếu `Giao-dien/Dong-ho`.
- [x] Thống nhất lộ trình gồm 7 giai đoạn.
- [x] Xác định nguyên tắc đối chiếu giao diện với ảnh tham chiếu.
- [ ] Lập danh mục chi tiết từng ảnh và ánh xạ ảnh ↔ chức năng khi bắt đầu triển khai.

### Kết quả / việc tiếp theo
Lộ trình và thứ tự triển khai đã được chốt. Khi bắt đầu giai đoạn 2, rà soát lại trực tiếp assets và cấu trúc source để lập checklist chức năng có thể kiểm chứng.

## Giai đoạn 2 – Màn hình tổng quan

**Trạng thái:** IMPLEMENTED – CHƯA BUILD-VERIFIED / DEVICE-VERIFIED.

### Phạm vi đã triển khai
- Thay nội dung tab “Thiết bị” bằng màn hình tổng quan và đổi nhãn thành “Đồng hồ”.
- Đặt thứ tự tab theo ảnh G Navigation: Đồng hồ → Dẫn đường → Cài đặt; tạo thanh điều hướng nổi dạng capsule, mặc định mở tab Đồng hồ.
- Tạo bố cục tổng quan: tiêu đề/nhóm Bands, tên thiết bị, trạng thái kết nối, minh họa vòng, các thẻ Pin / Tùy chỉnh / Ứng dụng / Bộ nhớ và thông tin Phần mềm.
- Pin lấy từ `BluetoothCentral.batteryLevel`; nếu chưa đọc được thì hiển thị “Chưa đọc”. Tên và trạng thái kết nối lấy từ `connectedName`; không giả lập dữ liệu thiết bị.
- Nút “Hướng dẫn kết nối” mở lại màn hình kết nối hiện có; giữ nguyên luồng quét BLE, chọn thư mục Mi Fitness và xác thực Xiaomi V2.

### File đã thay đổi
- `MiBand/Features/Device/DeviceScreen.swift`: bổ sung `WatchOverviewScreen`, preview minh họa và các thẻ tổng quan; giữ nguyên `DeviceScreen` cũ.
- `MiBand/App/ContentView.swift`: chuyển tab Đồng hồ lên đầu, đổi nhãn, thêm thanh tab capsule theo bố cục tham chiếu.

### Giới hạn và việc còn lại
- Ảnh minh họa vòng hiện là preview SwiftUI, chưa phải màn hình đồng hồ live.
- Tùy chỉnh giao diện và danh sách ứng dụng vẫn để trạng thái chưa triển khai; thuộc các giai đoạn sau.
- Firmware, bộ nhớ và các thông tin chưa có API/giao thức đọc được vẫn hiển thị trạng thái chưa có dữ liệu.
- Các thẻ tính năng chưa điều hướng tới màn hình cấu hình tương ứng; cần hoàn thiện ở các giai đoạn chuyên biệt.
- Chưa chạy build, test hoặc kiểm tra trên iPhone/đồng hồ thật theo giới hạn đã đặt.

### Kiểm chứng
- Source review: đã đối chiếu code mới với ảnh tổng quan `IMG_0436.png`, cấu trúc tab hiện tại và API trạng thái BLE có sẵn.
- Build: NOT TESTED.
- Device/runtime: NOT TESTED.
- Giai đoạn 2 chưa được đánh dấu HOÀN THÀNH; chỉ ghi nhận phần giao diện tổng quan đã IMPLEMENTED.

## Giai đoạn 3 – Thông tin thiết bị và ứng dụng

**Trạng thái:** IMPLEMENTED – SOURCE REVIEWED; CHỜ BUILD-VERIFIED / DEVICE-VERIFIED.

### Phạm vi
- Thông tin đồng hồ.
- Danh sách ứng dụng trên đồng hồ.
- Quản lý ứng dụng và phần mềm liên quan.

### Đã triển khai
- Sau khi Xiaomi V2 xác thực thành công, ứng dụng gửi yêu cầu đọc thông tin thiết bị `Command{type: 2, subtype: 2}`.
- Giải mã model và firmware bằng parser `MiAuth.deviceInfo` đã có trong source.
- Hiển thị model và firmware nhận từ phản hồi thực tế trên màn hình tổng quan và màn hình kết nối.
- Reset thông tin khi phiên BLE được khởi tạo lại để không giữ dữ liệu của thiết bị/phiên trước.
- Không hiển thị serial đầy đủ, không ghi Auth Key hoặc dữ liệu nhạy cảm vào log/tài liệu.

### Chưa triển khai / BLOCKED
- Lệnh `2/29` có liên hệ với nhóm mục hiển thị/sắp xếp ứng dụng trong một số tài liệu reverse-engineering. Tuy nhiên, Gadgetbridge ánh xạ `2/29` tới `DisplayItems`; điều này chưa chứng minh đây là danh sách toàn bộ ứng dụng đã cài. Schema phản hồi và khả năng tương thích với Xiaomi Smart Band 9 vẫn chưa được xác minh đủ để giải mã an toàn.
- Chưa gửi lệnh `2/29`, chưa có danh sách ứng dụng thực tế và chưa triển khai thao tác quản lý/cài/xóa/sắp xếp ứng dụng.
- Không giả lập danh sách ứng dụng hoặc trạng thái quản lý.

### Kiểm chứng
- Source review: đã xác nhận parser `deviceInfo` và hàm tạo lệnh `systemGet(2)` tồn tại trong `XiaomiV2Protocol.swift`; cập nhật luồng sau xác thực để gọi và nhận phản hồi.
- External protocol reference: ProbeWatch ghi nhận `2/2` trả serial/firmware/model. Gadgetbridge ghi nhận `2/29` là `DisplayItems`, không đủ căn cứ gọi đây là inventory ứng dụng đã cài. Các nguồn này không thay thế kiểm thử trên vòng của Shin.
- Build: NOT TESTED.
- iPhone/Band runtime: NOT TESTED.
- BLE response thực tế: NOT TESTED.
- Danh sách ứng dụng: BLOCKED – thiếu schema/fixture hoặc capture phản hồi đã xác minh.

### Tiêu chí hoàn thành
- Xác định được nguồn dữ liệu và giao thức thực tế cho từng thông tin.
- Danh sách ứng dụng phản ánh dữ liệu thiết bị; không dùng dữ liệu giả để tạo cảm giác đã kết nối.
- Các thao tác quản lý chỉ hiển thị khi có đường thực thi đã xác minh.
- Ghi rõ chức năng nào chỉ có giao diện, chức năng nào đã giao tiếp thiết bị.

## Giai đoạn 4 – Tự động lấy Auth Key và xác thực từ Mi Fitness

**Trạng thái:** IMPLEMENTED – CHỜ BUILD-VERIFIED / DEVICE-VERIFIED.

### Mục tiêu
Người dùng chỉ cần chọn nguyên thư mục Mi Fitness. MiBand tự đọc dữ liệu cục bộ, lấy khóa phù hợp và xác thực Xiaomi V2 mà không yêu cầu nhập Auth Key thủ công.

### Đã có sẵn trước giai đoạn này
- `MiFitnessKeyLoader.swift` đọc `VirtualDevice_registerList/manifest.sqlite`, xử lý dữ liệu `registerList_*` và trích xuất trường `encryptKey` 16 byte.
- `BluetoothCentral` đã lưu security-scoped bookmark để khôi phục quyền truy cập thư mục.
- Khóa được lưu trong iPhone Keychain theo UUID BLE của thiết bị.

### Đã triển khai trong giai đoạn 4
- Khi thư mục chỉ có một khóa hợp lệ, tự chọn khóa đó và áp dụng cho vòng đang kết nối hoặc lần kết nối tiếp theo.
- Khi có nhiều khóa, chỉ tự chọn nếu tên thiết bị khớp chính xác sau chuẩn hóa chữ hoa/thường và ký tự; nếu không có một kết quả duy nhất, yêu cầu người dùng chọn đúng thiết bị trong danh sách khóa đã trích xuất.
- Khi người dùng chọn một khóa trong danh sách, MiBand lưu khóa vào Keychain theo UUID thiết bị và bắt đầu xác thực ngay nếu phiên BLE đã sẵn sàng.
- Khi khóa được lưu trước lúc kết nối, MiBand tự nạp khóa khi kết nối và bắt đầu xác thực sau khi thương lượng phiên Xiaomi V2.
- Loại bỏ ô nhập Auth Key thủ công khỏi giao diện. Khóa chỉ hiển thị dạng che một phần; không ghi giá trị khóa vào log hoặc tài liệu.
- Giữ nguyên CoreBluetooth FE95, quy trình Xiaomi V2, lựa chọn thư mục và điều hướng hiện tại.

### Giới hạn và an toàn
- iOS/CoreBluetooth không cung cấp MAC BLE theo cách có thể dùng ở đây để đối chiếu chắc chắn; do đó không tự ghép khóa bằng MAC. Với nhiều khóa không khớp tên duy nhất, người dùng phải chọn khóa đúng.
- Tự động trích xuất khóa từ thư mục Mi Fitness là hành vi của MiBand đã triển khai; chưa có bằng chứng độc lập rằng G Navi dùng đúng cùng thuật toán nội bộ.
- Nếu Mi Fitness thay đổi schema/cache, bộ đọc có thể không tìm thấy khóa; ứng dụng phải báo lỗi thay vì đoán file hoặc khóa.
- Không gửi dữ liệu Mi Fitness hoặc Auth Key lên máy chủ.

### Kiểm chứng
- Source review: đã kiểm tra `MiFitnessKeyLoader.swift`, `BluetoothCentral.swift` và `DeviceScreen.swift`.
- Static flow review: đã đối chiếu luồng chọn thư mục, bookmark, import key, Keychain và xác thực sau khi session sẵn sàng.
- Build: NOT TESTED.
- iPhone/Band runtime và xác thực thực tế: NOT TESTED.
- Trạng thái hiện tại không được xem là hoàn thành cho đến khi build và xác thực được kiểm tra trên thiết bị thật.

### Tiêu chí hoàn thành
- Chọn nguyên thư mục Mi Fitness và khôi phục quyền truy cập sau khi mở lại ứng dụng.
- Trích xuất đúng khóa 16 byte mà không lộ khóa.
- Tự áp dụng khi chỉ có một khóa hoặc có một kết quả khớp tên duy nhất.
- Không tự chọn mơ hồ khi có nhiều khóa.
- Lưu và nạp khóa theo đúng UUID thiết bị; xác thực Xiaomi V2 thành công trên vòng thật.

## Hướng dẫn kết nối đồng hồ với tool (quy trình 5 bước)

> **Điều kiện bắt buộc:** ghép đôi/kết nối đồng hồ với ứng dụng **Mi Fitness trước**. Sau đó mới kết nối trong tool. Tool cần quyền truy cập nguyên thư mục Mi Fitness để tự tìm dữ liệu Auth Key; không yêu cầu người dùng chọn file SQLite riêng lẻ.

### Bước 1 – Kết nối đồng hồ với Mi Fitness trước
- Mở ứng dụng Mi Fitness và hoàn tất ghép đôi/kết nối đồng hồ.
- Sau khi Mi Fitness đã nhận đồng hồ, quay lại tool, vào tab **Đồng hồ** và nhấn **Kết nối**.
- Nếu tool đang hiện “Chưa kết nối với đồng hồ”, đây là lời nhắc phải kết nối qua Mi Fitness trước rồi mới tiếp tục.
- Ảnh minh họa: [Bước 1 – màn hình nhắc kết nối Mi Fitness trước](https://github.com/user-attachments/assets/b81d3f1b-c3f5-4992-8224-c6c386dd386b).

### Bước 2 – Mở bộ chọn thư mục trên iPhone
- Sau khi nhấn **Kết nối** trong tool, iOS mở ứng dụng Tệp (Files).
- Tại mục **Trên iPhone**, tìm thư mục **Mi Fitness**.
- Ảnh minh họa: [Bước 2 – danh sách thư mục Trên iPhone](https://github.com/user-attachments/assets/908c67fa-dff4-4e1e-8a11-6a80db29e3b3).

### Bước 3 – Chọn nguyên thư mục Mi Fitness
- Chạm vào thư mục **Mi Fitness** trong mục Trên iPhone.
- Xác nhận đang ở bên trong thư mục Mi Fitness. Ảnh tham chiếu cho thấy các thư mục con như `AppConfig`, `com.xiaomi.miwear.deviceconfig`, `DataBase`, `deviceAni`, `MIWDataLog`...
- Không chọn riêng `com.xiaomi.miwear.deviceconfig`, `DataBase` hoặc một file con. Tool cần được cấp quyền với **thư mục Mi Fitness gốc**.
- Ảnh minh họa: [Bước 3 – nội dung bên trong thư mục Mi Fitness](https://github.com/user-attachments/assets/148697a9-9228-4d03-985c-69d68e316a8b).

### Bước 4 – Xác nhận quyền truy cập và chờ tool xử lý
- Khi đã mở đúng thư mục Mi Fitness, nhấn **Mở** ở góc trên bên phải của bộ chọn iOS để xác nhận thư mục.
- Quay lại tool và chờ trạng thái **Đang kết nối...**. Không thoát màn hình hoặc chọn lại thư mục khi tool vẫn đang xử lý.
- Ảnh minh họa: [Bước 4 – tool đang kết nối](https://github.com/user-attachments/assets/4b72637c-4fd6-471c-a6af-cf544c47de6a).

### Bước 5 – Xác nhận kết nối thành công
- Khi hoàn tất, màn hình Đồng hồ hiển thị tên thiết bị (ví dụ **Xiaomi Smart Band 9 7E65**) cùng trạng thái **Đã kết nối**.
- Các thông tin như pin, bộ nhớ hoặc phiên bản phần mềm chỉ hiển thị khi tool thực sự đọc được dữ liệu tương ứng.
- Ảnh minh họa: [Bước 5 – màn hình đồng hồ đã kết nối](https://github.com/user-attachments/assets/54fd2cba-75da-46c6-b599-06833b7c7130).

### Ghi chú kỹ thuật
- Source hiện dùng iOS document picker để chọn một thư mục và lưu quyền truy cập dạng security-scoped bookmark.
- Bộ đọc chấp nhận thư mục Mi Fitness gốc và tự tìm `VirtualDevice_registerList/manifest.sqlite` bên trong; dữ liệu được đọc cục bộ trên iPhone.
- Không yêu cầu nhập hoặc gửi Auth Key lên máy chủ. Không chia sẻ Auth Key trong ảnh chụp màn hình, log hoặc tài liệu.
- Nếu báo không tìm thấy manifest hoặc không đọc được khóa, kiểm tra đã chọn đúng **thư mục Mi Fitness gốc** và Mi Fitness đã được kết nối/khởi tạo dữ liệu trước đó.

**Nguồn ảnh:** [Issue #1 – comment hướng dẫn 5 bước](https://github.com/Truongpink/mi-band/issues/1#issuecomment-7761938165). Nội dung thao tác được đối chiếu với ảnh và luồng `KeyLoader.load(from:)` / iOS folder picker trong source hiện tại.

## Giai đoạn 5 – Tùy chỉnh giao diện

**Trạng thái:** IMPLEMENTED – MỘT PHẦN; CHƯA BUILD-VERIFIED / DEVICE-VERIFIED.

### Đối chiếu ảnh tham chiếu
- IMG_0441.png: màn hình Tùy chỉnh giao diện, tab Bản đồ; bố cục xem trước vòng bên trái và các mục cài đặt bên phải.
- IMG_0442.png: tab Chữ với cùng bố cục xem trước và danh sách cài đặt.
- IMG_0443.png / IMG_0444.png: độ nét/zoom bản đồ, màu đường đi, màu mũi tên rẽ và biểu tượng vị trí.
- IMG_0445.png / IMG_0446.png: điều chỉnh kích thước các thành phần hiển thị.
- IMG_0447.png / IMG_0448.png: bật/tắt thông tin thời gian, tốc độ, giới hạn tốc độ và camera. Đây là tùy chỉnh nội dung hiển thị thuộc Giai đoạn 5; không triển khai độ sáng/rung/tay đeo của Giai đoạn 6 tại đây.

### Đã có trong source trước khi lượt này bắt đầu
- WatchCustomizationScreen: tab Chữ/Bản đồ, xem trước vòng, điều hướng đến cài đặt bản đồ và cỡ/vị trí.
- AppStorage lưu chất lượng/zoom bản đồ, màu tuyến đường, màu mũi tên, biểu tượng vị trí và tỷ lệ kích thước.
- Màn hình Bản đồ có lựa chọn độ nét, zoom, màu đường đi, màu mũi tên và biểu tượng vị trí.
- Màn hình Cỡ & vị trí có các thanh điều chỉnh tỷ lệ cho những thành phần hiển thị.

### Đã triển khai trong lượt này
- Kết nối hàng Thông tin tới màn hình cài đặt thực, gồm bật/tắt giờ hiện tại và giờ đến/quãng đường.
- Kết nối hàng Tốc độ tới màn hình cài đặt thực, gồm bật/tắt tốc độ/biển giới hạn và camera.
- Các lựa chọn mới được lưu cục bộ bằng AppStorage.
- Giữ nguyên ContentView.swift, G Navigation, BLE, Keychain và luồng thư mục Mi Fitness; không mở lại công việc xác nhận Auth Key đang tạm dừng.

### File thay đổi trong lượt này
- MiBand/Features/Device/DeviceScreen.swift – bổ sung điều hướng và các công tắc cho hai nhóm Thông tin/Tốc độ.

### Đã khắc phục trong lượt tiếp tục Giai đoạn 5
- Mở rộng WatchCustomizationPreview để nhận đầy đủ cài đặt đang lưu: độ nét/zoom bản đồ, màu tuyến đường/mũi tên, biểu tượng vị trí, tỷ lệ các thành phần và bốn công tắc hiển thị.
- Bật/tắt giờ hiện tại, giờ đến/quãng đường, tốc độ/biển giới hạn và camera được phản ánh ngay trong preview; các thanh chỉnh tỷ lệ tương ứng cũng tác động trực tiếp lên thành phần preview.
- Độ nét và zoom bản đồ làm thay đổi cách vẽ tuyến đường trong preview; màu và biểu tượng vị trí tiếp tục lấy trực tiếp từ lựa chọn đã lưu.
- Bổ sung kéo trực tiếp khối nội dung trên preview để chỉnh vị trí ngang/dọc; hai độ lệch được lưu bằng AppStorage và giới hạn biên để tránh kéo quá xa.
- Sửa restoreDefaults() để khôi phục cả bốn công tắc và hai tọa độ kéo về mặc định, ngoài các giá trị đã reset trước đó.
- Không thay đổi ContentView.swift, BLE, Keychain, luồng Mi Fitness hoặc giao thức kết nối.

### Giới hạn / việc còn lại
- Preview vẫn là mô phỏng SwiftUI với dữ liệu minh họa, không phải ảnh render từ firmware/đồng hồ thật. Độ nét/zoom là phản hồi trực quan mô phỏng, chưa chứng minh thay đổi thuật toán bản đồ thực tế.
- Các tùy chọn hiện lưu trên iPhone; chưa có bằng chứng được serialize/gửi xuống đồng hồ. Việc áp dụng cấu hình thiết bị thuộc phần tích hợp giao thức ở Giai đoạn 7.
- Kéo-thả hiện điều chỉnh vị trí khối nội dung trong preview và lưu cục bộ; chưa xác minh firmware hỗ trợ vị trí tùy biến tương ứng.
- Cần build và chạy trên iPhone để xác minh SwiftUI layout/gesture, sau đó đối chiếu ảnh runtime với IMG_0441.png–IMG_0448.png. Không tự chạy build/CI theo quy tắc dự án.

### Kiểm chứng
- Repository/source review: fetch lại file trên main sau commit; xác nhận đủ 5 điểm gọi preview đều truyền toàn bộ tham số, các công tắc được điều kiện hóa trong preview, có DragGesture và AppStorage cho offset.
- Static logic review: xác nhận restoreDefaults() reset bốn công tắc và hai offset.
- Build, simulator, iPhone và đồng hồ thật: NOT TESTED.
- Pixel-perfect và áp dụng cấu hình xuống firmware: NOT VERIFIED.

### Tiêu chí hoàn thành
- Từng màn hình và trạng thái khớp ảnh tham chiếu, có so sánh trực quan.
- Các tùy chọn chữ/bản đồ/màu/biểu tượng/kích thước/vị trí được lưu, khôi phục và áp dụng nhất quán.
- Không thay đổi bố cục G Navigation hoặc khu vực ngoài phạm vi.
- Không tuyên bố hoàn thành nếu còn chức năng chỉ là preview hoặc chưa được kiểm tra trên thiết bị.

## Giai đoạn 6 – Thông tin và cảnh báo

**Trạng thái:** RESEARCHED – WAITING_APPROVAL; CHƯA THAY ĐỔI SOURCE.

### Phạm vi
- Thông tin thiết bị.
- Tốc độ và cảnh báo vượt tốc độ/camera.
- Độ sáng.
- Rung và cảnh báo điều hướng.
- Tay đeo / hướng hiển thị.

### Kết quả khảo sát source và giao thức (2026-12-16)
- Đã xác nhận MiAuth.deviceInfo giải mã được serial, firmware và model từ phản hồi Xiaomi V2 type 2/subtype 2; BluetoothCentral hiện chỉ lưu model và firmware, chưa lưu/hiển thị serial.
- Ứng dụng hiện có mức pin thực tế sau xác thực. Thông tin phiên bản ứng dụng có thể lấy từ bundle metadata; Info.plist hiện khai báo phiên bản 0.1.0, build 1.
- Source hiện chưa có luồng lấy tốc độ GPS để cảnh báo; NavigationViewModel có CLLocation và khoảng cách rẽ nhưng không xuất bản/đưa tốc độ vào luồng cảnh báo. Chưa có nguồn giới hạn tốc độ hoặc dữ liệu camera trong source, nên không thể kích hoạt cảnh báo vượt tốc độ/camera một cách đáng tin cậy.
- XiaomiV2Protocol.swift có builder MiAuth.findBandCommand(start:) cho lệnh tìm vòng type 2/subtype 18; đây là lệnh tìm thiết bị, không phải API cấu hình pattern rung tùy chỉnh.
- Source Swift hiện chưa có lệnh/handler điều khiển độ sáng, cấu hình pattern rung, hoặc thiết lập tay trái/tay phải.
- Tài liệu Xiaomi xác nhận Smart Band 9 có độ sáng tự động và hỗ trợ mẫu rung tùy chỉnh qua Mi Fitness; tài liệu công khai không cung cấp schema BLE cho điều khiển độ sáng.
- Gadgetbridge mô tả nhóm thiết lập Xiaomi protobuf có Wearing Mode (band/pebble/necklace) và vibration patterns ở mức experimental. Schema WearingMode không tương đương lựa chọn tay trái/tay phải trong ảnh tham chiếu. Không được dùng lệnh wearing mode để giả lập lựa chọn tay đeo.
- Phản hồi 2/78 chưa được dùng: source hiện ghi rõ schema phản hồi chưa đủ tin cậy trên thiết bị mục tiêu. Không bật đọc/truyền trạng thái này chỉ dựa trên suy đoán.
- Ảnh tham chiếu Giai đoạn 6 đã đọc: IMG_0449 (độ sáng), IMG_0450 (rung/cảnh báo), IMG_0451–IMG_0452 (hướng tay đeo).

### Đã triển khai sau khi được duyệt (2026-12-16)
- BluetoothCentral lưu serialNumber từ trường serial của phản hồi Xiaomi V2 type 2/subtype 2; reset serial cùng model/firmware khi khởi tạo lại giao thức.
- Màn hình kết nối hiển thị Serial Number bên cạnh Model/Firmware; hiển thị phiên bản ứng dụng và build number từ Bundle Info.plist. Giá trị thiếu hiển thị “Chưa đọc/Chưa xác định”, không dựng dữ liệu.
- Serial chỉ được giữ trong trạng thái runtime và hiển thị tại màn hình thiết bị; không thêm serial vào log hoặc tài liệu.
- Chưa thêm điều khiển độ sáng/rung/tay đeo hoặc cảnh báo tốc độ/camera vì chưa có giao thức/nguồn dữ liệu đã xác minh.

### Đề xuất triển khai an toàn – chờ duyệt source
1. Bổ sung serial number vào trạng thái BluetoothCentral và hiển thị trang thông tin thiết bị cùng phiên bản ứng dụng lấy từ Bundle; không ghi serial vào log.
2. Bổ sung màn hình/điều khiển chỉ cho những tính năng có giao thức đã xác minh. Không bật điều khiển độ sáng hoặc pattern rung khi chưa có lệnh/ack đã xác minh cho Smart Band 9.
3. Không hiển thị tốc độ giới hạn/camera giả. Trước khi làm cảnh báo vượt tốc độ cần có nguồn tốc độ hiện tại, giới hạn tốc độ và dữ liệu camera; hiện các nguồn này chưa có.
4. Tách lựa chọn hướng tay trái/phải khỏi Wearing Mode của Xiaomi; chưa có bằng chứng lệnh BLE tương ứng.
5. Có thể đánh giá nút thử rung dùng lệnh tìm vòng type 2/18 riêng biệt, nhưng phải thể hiện đúng bản chất “Tìm vòng”, không gọi đó là thử pattern tùy chỉnh.

### Tiêu chí hoàn thành
- Mỗi thông tin/cảnh báo có nguồn dữ liệu hoặc giao thức được xác định.
- Các điều khiển gửi lệnh đúng và phản ánh kết quả thực tế.
- Có xử lý thiết bị mất kết nối, timeout và dữ liệu không khả dụng.
- Không hiển thị trạng thái thành công nếu chưa nhận được xác nhận phù hợp.

## Giai đoạn 7 – Tích hợp và nghiệm thu

**Trạng thái:** CHƯA BẮT ĐẦU.

### Phạm vi
- Tích hợp giao thức điều khiển.
- Kiểm tra giao tiếp với đồng hồ thật.
- Kiểm tra vòng đời kết nối và điều khiển.
- Kiểm thử hồi quy.
- Đối chiếu giao diện với ảnh tham chiếu.
- Nghiệm thu toàn bộ tab Đồng hồ.

### Tiêu chí hoàn thành
- Luồng kết nối/ngắt kết nối và khôi phục được kiểm tra.
- Các lệnh điều khiển có kết quả xác minh trên thiết bị thật khi phần cứng/giao thức cho phép.
- Các màn hình và điều hướng được đối chiếu với thiết kế.
- Không có hồi quy đã biết ở các chức năng ngoài phạm vi.
- Các giới hạn chưa thể kiểm tra được ghi rõ; không tuyên bố hoàn tất nếu còn blocker trọng yếu.

---


### 2026-12-16 – Giai đoạn 3: đọc thông tin thiết bị (một phần)
- Sau khi Xiaomi V2 xác thực thành công, gửi lệnh đọc device info (type 2/subtype 2).
- Dùng parser có sẵn để nhận model và firmware; hiển thị dữ liệu thực khi thiết bị phản hồi.
- Thêm trạng thái thông tin thiết bị ở màn hình kết nối; màn hình tổng quan dùng model/firmware thực nếu có.
- Không gửi lệnh danh sách ứng dụng 2/29 vì schema phản hồi chưa được xác minh; không giả lập dữ liệu hoặc thao tác quản lý.
- Build, runtime và kiểm thử trên đồng hồ thật: NOT TESTED.
- Giai đoạn 3 ở trạng thái IMPLEMENTED – MỘT PHẦN; còn danh sách ứng dụng và quản lý ứng dụng.

### 2026-12-16 – Giai đoạn 4: tự động lấy khóa Mi Fitness và xác thực
- Xác nhận bộ đọc `MiFitnessKeyLoader.swift` và luồng chọn thư mục/bookmark đã tồn tại trước khi triển khai phần tự động.
- Cập nhật `BluetoothCentral.swift`: tự áp dụng khóa duy nhất; nếu nhiều khóa thì chỉ tự ghép khi tên thiết bị khớp chính xác sau chuẩn hóa, còn mơ hồ thì yêu cầu chọn thủ công từ danh sách khóa đã trích xuất.
- Khóa nhập từ thư mục được lưu vào Keychain theo UUID BLE và tự dùng để xác thực khi phiên Xiaomi V2 sẵn sàng.
- Cập nhật `DeviceScreen.swift`: bỏ ô nhập Auth Key thủ công; giữ trạng thái xác thực và danh sách khóa để chọn khi có nhiều thiết bị.
- Build và kiểm thử trên iPhone/vòng thật: NOT TESTED.
- Giai đoạn 4: IMPLEMENTED – CHỜ BUILD-VERIFIED / DEVICE-VERIFIED.

### 2026-12-16 – Đơn giản hóa kết nối iOS qua thư mục Mi Fitness

- Theo phê duyệt của Shin, tinh gọn màn hình kết nối theo quy trình iOS 5 bước đã ghi ở trên.
- Giao diện chỉ còn thao tác chọn thư mục Mi Fitness gốc, trạng thái đọc dữ liệu và trạng thái xác thực; bỏ danh sách khóa và nội dung hướng người dùng tới nhập Auth Key.
- BluetoothCentral không còn thuộc tính/luồng nhập khóa thủ công. Khóa được đọc tự động từ Mi Fitness, ghép với thiết bị theo quy tắc an toàn hiện có, lưu trong iPhone Keychain và dùng cho Xiaomi V2 authentication.
- Giữ nguyên FE95 BLE, phiên Xiaomi V2, mã hóa lệnh, đọc pin/thông tin và luồng tự kết nối gửi chỉ dẫn. Không xóa dữ liệu Keychain đã lưu.
- Khi có nhiều khóa nhưng không thể ghép chính xác theo tên thiết bị, ứng dụng không tự chọn bừa; hiển thị hướng dẫn kiểm tra vòng đang ghép trong Mi Fitness rồi chọn lại thư mục.
- Build, CI, iPhone và đồng hồ thật: NOT TESTED. Cần kiểm tra thủ công quy trình chọn folder, xác thực, kết nối lại và gửi chỉ dẫn sau khi cài bản mới.

## Quy tắc triển khai xuyên suốt

1. Tuân thủ ECC Shin và quyền phê duyệt thay đổi đã thống nhất.
2. Chỉ làm trên `main`; không tạo nhánh mới, không force-push, không rewrite history.
3. Kiểm tra trạng thái repository, source và tài liệu liên quan trước mỗi thay đổi.
4. Thay đổi nhỏ nhất; bảo toàn chức năng đang hoạt động tốt.
5. Giữ nguyên bố cục G Navigation đã duyệt; không tự ý thay đổi vị trí, thứ tự, thành phần hoặc điều hướng.
6. Không thêm thư viện/phụ thuộc nếu không thực sự cần thiết.
7. Không chạy GitHub Actions, CI, build, release, deploy hoặc thao tác thiết bị nếu chưa được Shin cho phép riêng.
8. Sau mỗi giai đoạn, cập nhật trạng thái, bằng chứng, lỗi/blocker, commit liên quan và việc tiếp theo.
9. Phân biệt rõ **USER-REPORTED**, **IMPLEMENTED**, **BUILD-VERIFIED** và **DEVICE-VERIFIED**.
10. Không ghi nhận hoàn thành chỉ dựa trên việc code đã được viết.

## Nhật ký cập nhật

### 2026-12-16 – Khởi tạo lộ trình chính thức
- Ghi nhận 6 giai đoạn triển khai tab Đồng hồ.
- Giai đoạn 1 được đánh dấu hoàn thành theo tiến trình đã xác nhận trong cuộc trò chuyện; chưa tái kiểm tra trực tiếp toàn bộ assets trong lần cập nhật này.
- Giai đoạn 2–6 giữ trạng thái chưa bắt đầu; không suy diễn tiến độ source/build/device.
- Việc tiếp theo: bắt đầu giai đoạn 2 sau khi rà soát source và ảnh tham chiếu.


### 2026-12-16 – Giai đoạn 2: triển khai màn hình tổng quan
- Đã thêm màn hình tổng quan Đồng hồ, đổi nhãn tab và sắp xếp thanh tab theo ảnh tham chiếu G Navigation.
- Dữ liệu pin/kết nối chỉ hiển thị khi có dữ liệu từ BluetoothCentral; các trường chưa hỗ trợ được ghi rõ, không dùng dữ liệu giả.
- Giữ nguyên màn hình kết nối BLE/Auth Key hiện có và mở nó từ nút Hướng dẫn kết nối.
- Source đã cập nhật trên main; build và kiểm thử thiết bị chưa chạy. Giai đoạn 2 ở trạng thái IMPLEMENTED – CHỜ KIỂM CHỨNG, chưa phải HOÀN THÀNH.


### 2026-12-16 – Đối chiếu lại tiến độ từ lịch sử source và đồng bộ trạng thái Giai đoạn 5
- Người dùng xác nhận công việc đã tiếp tục trong khung chat voice đến Giai đoạn 5; đối chiếu độc lập với lịch sử commit trên nhánh `main`.
- Xác nhận các commit liên quan Giai đoạn 5: `9b090c0` (thêm giao diện tùy chỉnh), `d4949e9` (cài đặt hiển thị văn bản), `d298175` (ghi nhận tiến độ/bằng chứng) và `0e96cc6` (điều chỉnh tỷ lệ vùng xem trước).
- Cập nhật bảng tổng quan: Giai đoạn 5 từ `CHƯA BẮT ĐẦU` thành `IMPLEMENTED – MỘT PHẦN; CHỜ KIỂM CHỨNG`, đồng bộ với nội dung chi tiết đã có trong mục Giai đoạn 5.
- Không thay đổi source ứng dụng trong lần cập nhật tài liệu này.
- Build, simulator, iPhone và đồng hồ thật: `NOT TESTED`; Giai đoạn 5 chưa được đánh dấu `HOÀN THÀNH`.
- Mốc tiếp tục: hoàn thiện/đối chiếu các phần còn lại của Giai đoạn 5; không làm lại các phần đã IMPLEMENTED.
- Nguồn commit: https://github.com/Truongpink/mi-band/commits/main


### 2026-12-16 – Giai đoạn 5: đồng bộ preview, kéo-thả vị trí và reset
- Theo phê duyệt của người dùng, cập nhật MiBand/Features/Device/DeviceScreen.swift trên main.
- WatchCustomizationPreview nhận đầy đủ các lựa chọn cài đặt; thay đổi công tắc, tỷ lệ, màu, biểu tượng, độ nét và zoom được phản ánh trong preview.
- Bổ sung kéo trực tiếp khối nội dung preview theo hai trục; lưu offset bằng AppStorage và giới hạn biên kéo.
- Sửa restoreDefaults() để reset bốn công tắc hiển thị và hai offset, cùng các tùy chọn đã có.
- Kiểm tra lại source sau commit: 5/5 điểm gọi preview truyền tham số mới; 4 công tắc có điều kiện hiển thị; có DragGesture; có lưu offset; reset có đủ giá trị.
- Commit source: 6769fe0 (feat(watch): sync customization preview and position controls).
- Build, simulator, iPhone và đồng hồ thật: NOT TESTED. Preview vẫn dùng dữ liệu mẫu; chưa chứng minh cấu hình được gửi xuống firmware.
- Trạng thái Giai đoạn 5: IMPLEMENTED – SOURCE REVIEWED; CHỜ BUILD-VERIFIED / DEVICE-VERIFIED. Không đánh dấu hoàn thành tuyệt đối khi chưa có kiểm chứng runtime.


### 2026-12-16 – Giai đoạn 6: khảo sát source, ảnh và giao thức
- Đọc lại ECC Shin Universal v1.0, README, AGENTS, Master Instructions, CORE, VANTA, Platform Guide và Acceptance Tests.
- Xác minh nhánh main hiện ở commit a56092b1bed0d649fb569bac291c212251aefd12; không tạo nhánh.
- Đối chiếu ảnh IMG_0449–IMG_0452: độ sáng, rung/cảnh báo, hướng tay đeo trái/phải.
- Rà soát DeviceScreen.swift, BluetoothCentral.swift, XiaomiV2Protocol.swift, NavigationViewModel.swift, NavigationInstruction.swift và Info.plist.
- Xác nhận parser đã đọc serial nhưng BluetoothCentral chưa lưu/hiển thị; model/firmware và pin đã có luồng đọc thực.
- Chưa có nguồn speed limit/camera; chưa có API BLE độ sáng; custom vibration chưa được triển khai trong source Swift; wearing mode 0/1/2 không tương đương tay trái/phải.
- Nguồn đối chiếu: Xiaomi Support FAQ KA-230082 (mẫu rung tùy chỉnh qua Mi Fitness), Xiaomi Support FAQ KA-230059 (các nhóm thiết lập), Gadgetbridge Xiaomi protobuf docs (Wearing Mode và vibration patterns experimental), Gadgetbridge XiaomiSystemService/xiaomi.proto (các command/schema công khai). Các nguồn bên ngoài không thay thế kiểm thử Smart Band 9 thực tế.
- Chưa thay đổi source. Chờ người dùng duyệt phạm vi source cụ thể theo ASK trong AGENTS.md và ECC-SHIN/CORE/PERMISSIONS.md.
- Trạng thái Giai đoạn 6: RESEARCHED – WAITING_APPROVAL; chưa IMPLEMENTED.


---

## Quyết định kiến trúc ngày 2026-12-16 – Thay luồng kết nối tab Đồng hồ

**Phạm vi:** chỉ thay luồng kết nối và giao diện tab Đồng hồ. Tab Dẫn đường được giữ nguyên để xử lý ở giai đoạn riêng sau.

### Thay đổi source đã thực hiện

- Thêm `MiBand/Features/Device/MiFitnessFolderStore.swift` để chọn thư mục, giữ security-scoped access, lưu/khôi phục bookmark và kiểm tra một số dấu hiệu cấu trúc thư mục Mi Fitness.
- Thiết kế lại `DeviceScreen.swift`: bỏ quét BLE và các trường Auth Key khỏi giao diện kết nối của tab Đồng hồ; thêm chọn thư mục, chọn lại và Quên thư mục.
- Thiết kế lại `WatchOverviewScreen`: không còn lấy trạng thái kết nối, pin, firmware từ BluetoothCentral; phân biệt “đã chọn thư mục” với “đã kết nối đồng hồ”. Các trường chưa đọc được giữ ở trạng thái chưa có dữ liệu.
- Cập nhật `ContentView.swift`: tab Đồng hồ dùng MiFitnessFolderStore riêng; đối tượng Bluetooth hiện tại chỉ tiếp tục được truyền vào NavigationScreen, không dùng trong WatchOverviewScreen.
- Đăng ký file MiFitnessFolderStore trong `MiBand.xcodeproj/project.pbxproj`.

### Giới hạn và phần cố ý giữ nguyên

- Chọn thư mục và nhận diện một số tên thư mục con **không chứng minh** đồng hồ đã kết nối, cũng không cung cấp dữ liệu pin/firmware hoặc kênh gửi lệnh.
- Chưa có bằng chứng schema dữ liệu Mi Fitness trên iOS đủ để trích xuất chính xác model, pin, firmware hoặc danh sách ứng dụng; các trường này không được giả lập.
- `BluetoothCentral.swift`, `XiaomiV2Protocol.swift` và `MiFitnessKeyLoader.swift` chưa bị xóa trong commit này vì mã hiện tại còn được NavigationScreen sử dụng thông qua ContentView. Xóa chúng ngay sẽ làm thay đổi chức năng Dẫn đường ngoài phạm vi đã duyệt.
- Các khai báo Bluetooth trong Info.plist và các trạng thái BLE trong màn hình Cài đặt được giữ lại vì hiện vẫn thuộc luồng Dẫn đường. Chúng không còn được sử dụng bởi tab Đồng hồ mới.
- Không chạy build, workflow, CI hoặc kiểm thử thiết bị theo phạm vi được duyệt.

### Trạng thái xác minh

- Source changes: IMPLEMENTED.
- Build: NOT TESTED.
- iPhone / Mi Fitness folder runtime: NOT TESTED.
- Đồng hồ thật / đọc pin / firmware / truyền lệnh: NOT TESTED.
- NavigationScreen và chức năng Dẫn đường: không chỉnh sửa.
