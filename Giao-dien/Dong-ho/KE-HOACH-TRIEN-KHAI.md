# Kế hoạch triển khai tab Đồng hồ

> Tài liệu lộ trình gốc cho tab **Đồng hồ** của Mi Band. Giữ nguyên 6 giai đoạn; mọi thay đổi phạm vi hoặc thứ tự phải được Shin duyệt.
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
| 4 | Tùy chỉnh giao diện | CHƯA BẮT ĐẦU |
| 5 | Thông tin và cảnh báo | CHƯA BẮT ĐẦU |
| 6 | Tích hợp và nghiệm thu | CHƯA BẮT ĐẦU |

**Tiến độ tổng thể:** Chưa tính phần trăm. Sáu giai đoạn có khối lượng và tiêu chí nghiệm thu khác nhau; không lấy tỷ lệ số giai đoạn hoàn thành làm phần trăm sản phẩm.

---

## Giai đoạn 1 – Khảo sát và phân tích

**Trạng thái:** HOÀN THÀNH – theo tiến trình đã xác nhận ngày 2026-12-16 trong cuộc trò chuyện.  
**Bằng chứng hiện có:** đã thống nhất khảo sát bộ ảnh trong `Giao-dien/Dong-ho`, phân loại nhóm chức năng và xác định thứ tự triển khai.  
**Giới hạn:** lần cập nhật tài liệu này chưa kiểm tra lại trực tiếp toàn bộ ảnh trong repository; không coi đây là xác nhận mới về số lượng hoặc nội dung từng ảnh.

### Công việc
- [x] Ghi nhận thư mục ảnh tham chiếu `Giao-dien/Dong-ho`.
- [x] Thống nhất lộ trình gồm 6 giai đoạn.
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
- Nút “Hướng dẫn kết nối” mở lại màn hình kết nối hiện có; giữ nguyên luồng quét BLE, chọn thư mục Mi Fitness và xác thực Auth Key.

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

**Trạng thái:** IMPLEMENTED – MỘT PHẦN; CHƯA BUILD-VERIFIED / DEVICE-VERIFIED.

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
- Lệnh `2/29` được tài liệu reverse-engineering ghi nhận là danh sách ứng dụng đã cài (app sort), nhưng schema payload/phản hồi và kết quả thử nghiệm tương thích với Xiaomi Smart Band 9 chưa được xác minh đủ để giải mã an toàn.
- Chưa gửi lệnh `2/29`, chưa có danh sách ứng dụng thực tế và chưa triển khai thao tác quản lý/cài/xóa/sắp xếp ứng dụng.
- Không giả lập danh sách ứng dụng hoặc trạng thái quản lý.

### Kiểm chứng
- Source review: đã xác nhận parser `deviceInfo` và hàm tạo lệnh `systemGet(2)` tồn tại trong `XiaomiV2Protocol.swift`; cập nhật luồng sau xác thực để gọi và nhận phản hồi.
- External protocol reference: ProbeWatch ghi nhận `2/2` trả serial/firmware/model; `2/29` là lệnh danh sách ứng dụng nhưng chưa có kết quả xác nhận trong tài liệu thử nghiệm. Gadgetbridge ghi nhận hỗ trợ đọc thông tin thiết bị trên nhóm Xiaomi protobuf. Các nguồn này không thay thế kiểm thử trên vòng của Shin.
- Build: NOT TESTED.
- iPhone/Band runtime: NOT TESTED.
- BLE response thực tế: NOT TESTED.
- Danh sách ứng dụng: BLOCKED – thiếu schema/fixture hoặc capture phản hồi đã xác minh.

### Tiêu chí hoàn thành
- Xác định được nguồn dữ liệu và giao thức thực tế cho từng thông tin.
- Danh sách ứng dụng phản ánh dữ liệu thiết bị; không dùng dữ liệu giả để tạo cảm giác đã kết nối.
- Các thao tác quản lý chỉ hiển thị khi có đường thực thi đã xác minh.
- Ghi rõ chức năng nào chỉ có giao diện, chức năng nào đã giao tiếp thiết bị.

## Giai đoạn 4 – Tùy chỉnh giao diện

**Trạng thái:** CHƯA BẮT ĐẦU.

### Phạm vi
- Chữ và bản đồ.
- Màu sắc.
- Biểu tượng.
- Kích thước và vị trí hiển thị.

### Tiêu chí hoàn thành
- Từng mục đối chiếu được với ảnh tham chiếu.
- Giá trị tùy chỉnh được lưu và áp dụng đúng phạm vi.
- Có trạng thái mặc định, thay đổi và khôi phục nếu thiết kế yêu cầu.
- Không làm thay đổi bố cục G Navigation hoặc các khu vực ngoài phạm vi.

## Giai đoạn 5 – Thông tin và cảnh báo

**Trạng thái:** CHƯA BẮT ĐẦU.

### Phạm vi
- Thông tin thiết bị.
- Tốc độ.
- Độ sáng.
- Rung.
- Tay đeo và các thiết lập liên quan.

### Tiêu chí hoàn thành
- Mỗi thông tin/cảnh báo có nguồn dữ liệu hoặc giao thức được xác định.
- Các điều khiển gửi lệnh đúng và phản ánh kết quả thực tế.
- Có xử lý thiết bị mất kết nối, timeout và dữ liệu không khả dụng.
- Không hiển thị trạng thái thành công nếu chưa nhận được xác nhận phù hợp.

## Giai đoạn 6 – Tích hợp và nghiệm thu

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
