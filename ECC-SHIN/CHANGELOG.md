# Changelog

## v1.0.0 — 2026-12-05
- Chuyển ECC Shin thành bộ quy tắc phổ quát, không phụ thuộc ChatGPT.
- Tổng hợp nguyên tắc ECC Shin v1.0, Project Instructions v1.2/v2.0 và các phần phong cách tương thích của VANTA.
- Tách CORE, quyền, bảo mật, thực thi, xác minh, quản lý dự án, hướng dẫn cài đặt và test suite.
- Tổng quát hóa dữ liệu cá nhân/dự án thành biến cấu hình.
- Làm rõ thứ bậc chỉ thị, giới hạn công cụ và yêu cầu phê duyệt.

## Unreleased — GitHub media retrieval workflow
- Thêm quy trình chuẩn nhận diện link GitHub, truy xuất comment và tải attachment kèm permalink nguồn.
- Phân biệt URL được tìm thấy, file tải về, ảnh đã xem trực tiếp và video đã thực sự được kiểm tra.
- Đồng bộ hướng dẫn vào master instructions, execution workflow, AGENTS và GitHub Copilot instructions.
- Ghi rõ giới hạn quyền truy cập, attachment không hợp lệ/đã xóa và trường hợp công cụ không hỗ trợ.


## Unreleased — Evidence-Based Engineering
- Chuẩn hóa quy trình nghiên cứu mã nguồn, call path, tài liệu và bằng chứng trước khi thay đổi kỹ thuật.
- Cấm thử-sai, thay đổi tạm thời và sửa đoán mò để dò nguyên nhân.
- Giữ kiểm thử sau sửa (build, static analysis, automated tests, runtime/device) để xác nhận chất lượng khi được phép và có môi trường.
- Bổ sung phân biệt triệu chứng, giả thuyết, root cause và trạng thái UNKNOWN/BLOCKED/NOT TESTED.
- Bổ sung acceptance cases T13–T20.
