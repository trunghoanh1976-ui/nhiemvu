# Quyết định kỹ thuật – Phương án B (máy chủ đám mây)

## 1. Lựa chọn kiến trúc
Định hướng kỹ thuật được chọn: Supabase managed platform gồm PostgreSQL, Supabase Auth và Row Level Security (RLS). Đây là lựa chọn kiến trúc để chuẩn bị và thử nghiệm; không thay thế quyết định/phê duyệt của cơ quan có thẩm quyền về nơi lưu trữ dữ liệu.

## 2. Khu vực máy chủ đề xuất để đánh giá
Đề xuất xem xét khu vực **Southeast Asia (Singapore), AWS ap-southeast-1** vì gần Việt Nam về địa lý. Đây chưa phải quyết định tạo dự án. Tài liệu Supabase nêu vùng được chọn quyết định nơi đặt cơ sở dữ liệu chính, Auth và Storage; vùng của dự án không thể đổi trực tiếp sau khi tạo, muốn chuyển vùng phải tạo dự án mới và di trú.

Trước khi tạo project, người phê duyệt cần xem xét:
- Yêu cầu về nơi lưu trữ và chuyển dữ liệu ra nước ngoài.
- Hợp đồng, điều khoản xử lý dữ liệu, nhà thầu phụ và phạm vi hỗ trợ truy cập.
- Vị trí lưu backup, log, cache/CDN và các dịch vụ phụ trợ; không mặc định mọi xử lý đều chỉ diễn ra tại Singapore.
- Phân loại dữ liệu được phép đưa lên dịch vụ; loại trừ dữ liệu mật và dữ liệu chưa được phép lưu trữ bên ngoài.

## 3. Nguyên tắc bảo mật bắt buộc
- Dùng Supabase Auth cho định danh cá nhân; không dùng tài khoản dùng chung.
- Mọi bảng nghiệp vụ bật RLS; kết hợp GRANT tối thiểu và policy theo vai trò/đơn vị.
- Frontend chỉ được dùng publishable key. Secret/service-role key, mật khẩu DB và chuỗi kết nối chỉ được đặt trong backend/secret manager; tuyệt đối không đưa vào mã trình duyệt, GitHub hoặc tệp cấu hình công khai.
- Không cho phép tự đăng ký và tự chọn vai trò; cấp tài khoản qua quy trình quản trị được ủy quyền.
- Kho tệp phải private, có policy truy cập riêng; không bật public bucket.
- Bật MFA cho tài khoản quản trị nếu gói/dịch vụ hỗ trợ; giới hạn người có quyền quản trị tổ chức và dự án.

## 4. Trạng thái triển khai
- Đã chuẩn bị schema và migration trên nhánh phát triển.
- Đã bổ sung migration siết quyền; lịch sử cập nhật nhiệm vụ chỉ được ghi qua trigger, không cho client tự chèn lịch sử.
- Chưa tạo dự án Supabase, chưa có URL/keys, chưa áp dụng migration lên máy chủ.
- Chưa tạo tài khoản thật và chưa nhập bất kỳ dữ liệu nghiệp vụ nào.
- Chưa kết nối frontend hiện tại với Supabase; website đang chạy vẫn độc lập và không thay đổi.

## 5. Trình tự tiếp theo
1. Cơ quan/đơn vị quản trị tạo hoặc phê duyệt tài khoản tổ chức Supabase và dự án thử nghiệm.
2. Chốt vùng lưu trữ sau khi xem xét yêu cầu dữ liệu; không chọn vùng chỉ dựa trên tốc độ.
3. Chỉ cung cấp URL dự án và publishable key qua kênh cấu hình phù hợp. Không gửi secret key, service-role key, mật khẩu hoặc database URL trong cuộc trò chuyện/GitHub.
4. Áp dụng migration trên dự án thử nghiệm rỗng; chạy kiểm thử RLS với dữ liệu giả.
5. Xây dựng luồng Auth, quản trị người dùng, gán đơn vị và kết nối frontend trên nhánh phát triển.
6. Tạo công cụ nhập dữ liệu JSON vào môi trường thử; đối soát và phê duyệt trước khi xem xét chuyển dữ liệu thật.
7. Chỉ vận hành chính thức sau khi có phê duyệt, kiểm thử bảo mật, sao lưu/khôi phục và nghiệm thu.

## 6. Cấu hình không bí mật (mẫu)
Frontend có thể cần hai giá trị công khai:
- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`

Không commit giá trị thực vào repository công khai. Secret key, service-role key, `DATABASE_URL` và thông tin đăng nhập quản trị không thuộc cấu hình frontend và không được chia sẻ qua GitHub.
