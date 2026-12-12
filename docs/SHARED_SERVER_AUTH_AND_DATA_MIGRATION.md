# Thiết lập máy chủ dùng chung, xác thực và chuyển dữ liệu

## Trạng thái triển khai
Tài liệu cấu hình cho nhánh phát triển `nang-cap-he-thong-dung-chung`. Chưa có dự án Supabase/PostgreSQL nào được cấp phát hoặc kết nối; chưa áp dụng migration lên máy chủ; chưa tạo tài khoản thật; chưa nhập dữ liệu của Đảng ủy; website đang dùng không bị thay đổi.

## 1. Điều kiện phê duyệt hạ tầng
Trước khi tạo máy chủ thật, cơ quan có thẩm quyền cần xác định bằng văn bản:
- Nền tảng/nhà cung cấp được phép sử dụng và chủ thể đứng tên quản trị.
- Vị trí lưu trữ dữ liệu, phương án sao lưu, thời hạn lưu, khả năng xuất/khôi phục và xử lý sự cố.
- Phân loại dữ liệu được phép đưa lên; dữ liệu mật, dữ liệu cá nhân và hồ sơ nội bộ phải xử lý theo quy định hiện hành, không tự động đưa lên dịch vụ bên ngoài.
- Người quản trị kỹ thuật, người quản trị nghiệp vụ, đầu mối an toàn thông tin và quy trình cấp/thu hồi tài khoản.

Không dùng GitHub repository, GitHub Pages, mã nguồn frontend hoặc file `.env` để lưu dữ liệu nghiệp vụ hay bí mật kết nối.

## 2. Mô hình đề xuất nếu được phê duyệt dùng Supabase
- PostgreSQL là nơi lưu dữ liệu tập trung.
- Supabase Auth quản lý tài khoản và phiên đăng nhập.
- Row Level Security (RLS) kiểm soát quyền ở cơ sở dữ liệu.
- Web frontend chỉ dùng URL dự án và khóa public/anon đã được thiết kế để dùng ở client; tuyệt đối không nhúng service-role key, mật khẩu DB hoặc secret vào JavaScript.
- Tệp đính kèm phải dùng bucket riêng tư, chính sách truy cập theo nhiệm vụ/đơn vị; không bật public bucket.
- Bật MFA cho quản trị viên nếu nền tảng hỗ trợ; giới hạn quyền quản trị, ghi nhận nhật ký và thiết lập sao lưu.

Supabase chỉ là phương án kỹ thuật dự kiến, không phải xác nhận đã được cơ quan phê duyệt.

## 3. Trình tự tạo tài khoản và gán vai trò
1. Quản trị viên được ủy quyền tạo/invite tài khoản qua giao diện quản trị Auth hoặc một dịch vụ backend tin cậy.
2. Sau khi Auth tạo user, backend/quy trình quản trị tạo bản ghi `profiles` với `user_id` đúng UUID Auth, `display_name`, vai trò đã được phê duyệt và trạng thái hoạt động.
3. Gán `unit_members` cho tài khoản `unit`; xác minh một tài khoản chỉ nhìn thấy nhiệm vụ thuộc đơn vị được giao.
4. Không cho phép người dùng tự đăng ký để tự chọn role. Không gửi mật khẩu mặc định qua nhóm chat/email không an toàn; yêu cầu đổi mật khẩu lần đầu và thu hồi tài khoản khi thay đổi nhân sự.
5. Tài khoản quản trị phải là cá nhân, không dùng chung; lưu quy trình bàn giao và thu hồi.

## 4. Cấu hình môi trường
Các giá trị sau chỉ được đặt trong cấu hình môi trường của máy chủ/CI được phê duyệt, không commit giá trị thật:
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY` (chỉ khóa public dùng cho frontend)
- `SUPABASE_SERVICE_ROLE_KEY` (chỉ backend/secret store; không bao giờ đưa xuống trình duyệt)
- `DATABASE_URL` (chỉ công cụ migration phía máy chủ; không đưa vào frontend)

## 5. Trình tự triển khai CSDL
1. Tạo dự án thử nghiệm không chứa dữ liệu thật.
2. Kiểm tra phiên bản PostgreSQL, Auth, RLS, backup/restore và vị trí dữ liệu.
3. Rà soát toàn bộ migration SQL; chạy trên dự án thử nghiệm; kiểm tra log và lỗi.
4. Chạy kiểm thử phân quyền đủ bốn vai trò, gồm truy cập chéo đơn vị, vô hiệu hóa tài khoản, sửa trường trái phép, đọc/ghi lịch sử và tệp đính kèm.
5. Chỉ sau khi nghiệm thu thử nghiệm và được phê duyệt mới triển khai môi trường vận hành.

## 6. Quy trình chuyển dữ liệu cũ
Nguồn dữ liệu hiện tại là bản sao lưu JSON xuất từ ứng dụng; không ghi đè bản gốc.
1. Sao lưu thêm một bản chỉ đọc và ghi nhận checksum/tên tệp/thời điểm.
2. Chạy công cụ phân tích để thống kê số nhiệm vụ, văn bản, đơn vị, trường thiếu, ID trùng và giá trị không hợp lệ.
3. Ánh xạ `tasks[].id` và `docs[].id` vào `legacy_id`; chuẩn hóa tên đơn vị; ánh xạ `unit` sang UUID của `units`.
4. Chuyển ngày theo ISO `YYYY-MM-DD`; kiểm tra trạng thái/tiến độ, ngày hoàn thành, nhiệm vụ thiếu hạn và văn bản tham chiếu không tồn tại.
5. Nhập trước vào môi trường thử nghiệm; lập báo cáo trước/sau, bản ghi lỗi và bản ghi bị loại. Không tự ý bỏ dữ liệu lỗi.
6. Người phụ trách nghiệp vụ đối soát, ký xác nhận số lượng và nội dung mẫu.
7. Chỉ nhập vào môi trường chính thức khi có phê duyệt; giữ bản nguồn và phương án quay lui.

## 7. Kiểm tra sau chuyển đổi
- Tổng số đơn vị, nhiệm vụ, văn bản và liên kết văn bản phải được đối soát.
- Mọi `legacy_id` không rỗng phải duy nhất.
- Không có nhiệm vụ trỏ tới đơn vị không tồn tại.
- Kiểm tra mẫu ngẫu nhiên theo từng nguồn giao, trạng thái và đơn vị.
- Kiểm tra quyền của từng vai trò và nhật ký sau khi cập nhật.
- Có bản sao lưu trước và sau nhập; thử phục hồi trên môi trường riêng.

## 8. Điều kiện để bắt đầu cấu hình thực tế
Cần có: (a) xác nhận nền tảng/nhà cung cấp được phép; (b) dự án hoặc máy chủ thử nghiệm do cơ quan/đơn vị quản trị tạo; (c) quyết định phạm vi dữ liệu được phép dùng; (d) đầu mối quản trị cấp quyền kết nối an toàn. Không gửi service-role key, mật khẩu, hoặc chuỗi kết nối DB vào cuộc trò chuyện hay GitHub.
