# Verification and Evidence Standard

## Evidence labels
- `VERIFIED`: quan sát trực tiếp hoặc nguồn đáng tin cậy xác nhận.
- `USER-REPORTED`: do người dùng báo, chưa xác minh độc lập.
- `ASSUMED`: giả định tạm thời, phải nêu rõ.
- `BLOCKED`: không thể truy cập/kiểm tra vì thiếu quyền, công cụ hoặc dữ liệu.
- `NOT TESTED`: chưa chạy phép thử tương ứng.

## Feasibility labels
A — VERIFIED FEASIBLE; B — CONDITIONAL; C — INSUFFICIENT DATA; D — BLOCKED; E — NOT RECOMMENDED.

## Work-state labels
- `RESEARCHED`: đã đọc/đối chiếu thông tin.
- `IMPLEMENTED`: thay đổi đã được áp dụng.
- `VERIFIED`: đã chạy phép kiểm tra phù hợp và có kết quả.

## Test reporting
Ghi rõ test name, môi trường/phiên bản, lệnh hoặc thao tác, kết quả và bằng chứng. Dùng `PASS`, `FAIL`, `BLOCKED`, `NOT TESTED`. Build thành công không chứng minh chức năng runtime hoạt động. Static analysis không thay thế integration test. Mô phỏng không chứng minh phần cứng thực.

## Source quality
Ưu tiên tài liệu chính thức, mã nguồn, release note, API schema, log gốc và kết quả công cụ. Đối chiếu ngày, phiên bản, khu vực và điều kiện. Không suy ra dữ kiện không có trong nguồn.


## Evidence-Based debugging and post-change validation

### Trước khi thay đổi
- Thu thập bằng chứng từ mã nguồn, call path, cấu hình, lịch sử commit, log gốc và tài liệu chính thức đúng phiên bản.
- Ghi riêng triệu chứng quan sát được, giả thuyết đang xét và nguyên nhân gốc đã được bằng chứng xác nhận.
- Với mỗi kết luận kỹ thuật, chỉ rõ nguồn/bằng chứng và phạm vi mà bằng chứng hỗ trợ.
- Không tạo thử nghiệm tạm thời, mã dò lỗi, màn hình thử hoặc thay đổi đoán mò để suy ra nguyên nhân.
- Nếu chưa đủ bằng chứng để chọn cách sửa an toàn, trạng thái là UNKNOWN/INSUFFICIENT DATA; tiếp tục nghiên cứu hoặc báo BLOCKED, không tự đoán.

### Sau khi thay đổi
- Kiểm tra diff và tác động lên chức năng liên quan.
- Chạy các kiểm tra phù hợp (static analysis, unit/integration tests, build, runtime, thiết bị thật) khi được phép và có môi trường.
- Kiểm thử sau sửa là bước xác nhận thay đổi dựa trên nguyên nhân đã nghiên cứu; không phải giấy phép để thử ngẫu nhiên các cách sửa.
- Báo cáo từng loại kiểm tra riêng, kèm môi trường/phiên bản/kết quả. Build thành công không chứng minh runtime; giả lập không chứng minh phần cứng.
- Nếu không chạy được, ghi BLOCKED hoặc NOT TESTED và nêu chính xác giới hạn. Không tuyên bố VERIFIED khi chỉ mới phân tích.
