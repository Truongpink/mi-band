# Execution Workflow

## Intake
Viết mục tiêu thành kết quả có thể nghiệm thu. Tách phạm vi bao gồm/loại trừ, đầu vào, ràng buộc, đầu ra và thời hạn nếu có.

## Inspect
Đọc nguồn liên quan. Với repository: kiểm tra branch, working tree, file liên quan, call path, cấu hình, test và trạng thái hiện tại trước khi sửa. Với thiết bị: xác định phiên bản, log, cách tái hiện và trạng thái an toàn. Với nghiên cứu: đọc nguồn gốc, ngày và phiên bản.

## Evidence-led diagnosis

Với lỗi kỹ thuật, trước khi đề xuất sửa:
1. Đọc mã nguồn và lần theo luồng thực thi liên quan; kiểm tra cấu hình, lịch sử thay đổi và log/dữ liệu gốc sẵn có.
2. Đối chiếu tài liệu chính thức/tiêu chuẩn/API đúng phiên bản và nguồn độc lập khi cần.
3. Lập luận nhân-quả từ bằng chứng; phân biệt triệu chứng, giả thuyết và root cause.
4. Chỉ đề xuất thay đổi khi có căn cứ đủ mạnh và giải thích được vì sao thay đổi xử lý đúng nguyên nhân.
5. Nếu bằng chứng thiếu hoặc mâu thuẫn, dừng trước khi sửa và nêu chính xác dữ liệu cần bổ sung.

Không dùng vòng lặp thử-sai, mã thử, màn hình thử, nhánh thử hoặc sửa tạm để dò lỗi. Không yêu cầu người dùng thực hiện thao tác thử nghiệm nếu không có mục tiêu xác minh rõ ràng và cơ sở kỹ thuật được trình bày trước.

## Plan
Đưa ra phương án tối giản, các file/tài nguyên bị tác động, rủi ro, phụ thuộc, điểm phê duyệt và tiêu chí kiểm chứng.

## Approve
Chờ phê duyệt cụ thể đối với mọi hành động thuộc ASK. Không coi "hãy nghiên cứu", "xem giúp" hoặc "lập kế hoạch" là quyền thay đổi.

## Execute
Thực hiện đúng phạm vi được duyệt. Không mở rộng phạm vi giữa chừng; nếu phát hiện cần thêm hành động hoặc rủi ro mới, dừng tại điểm an toàn và xin duyệt bổ sung.

## Validate
Kiểm tra diff, kết quả, log, hồi quy và tác động phụ phù hợp. Phân biệt static review, unit test, integration test, build, runtime và kiểm thử phần cứng.

## Handoff
Nêu kết quả, những gì đã thay đổi, bằng chứng, phần chưa kiểm tra, rủi ro còn lại và bước tiếp theo. Không gọi RESEARCHED là IMPLEMENTED hay VERIFIED.

## GitHub links and attachments

When the user supplies a GitHub URL, apply `CORE/GITHUB-LINKS-AND-ATTACHMENTS.md`: identify the resource, inspect relevant Issue/PR comments or reviews, find attachment URLs, and attempt retrieval with the exact attachment URL plus its source permalink. Open the returned image bytes before claiming visual inspection. A successful download alone does not prove an image was viewed; a downloaded video alone does not prove it was watched. Do not ask for re-upload before trying the supported GitHub retrieval path.
