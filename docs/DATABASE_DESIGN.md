# Thiết kế cơ sở dữ liệu tập trung

## 1. Nguyên tắc
- PostgreSQL; migration hiện được viết theo nền tảng Supabase (dùng `auth.users`, `auth.uid()` và role `authenticated`).
- Mỗi nhiệm vụ có một đơn vị chủ trì; nhiều người có thể là thành viên một đơn vị.
- Dùng UUID làm khóa chính; giữ `legacy_id` để đối soát/migrate dữ liệu từ JSON cũ (ví dụ ID dạng T... và D...).
- Không lưu mật khẩu trong bảng nghiệp vụ. Người dùng được tạo qua dịch vụ xác thực.
- Phân quyền tại cơ sở dữ liệu bằng Row Level Security (RLS), không dựa vào việc ẩn nút ở giao diện.

## 2. Các bảng
| Bảng | Mục đích |
|---|---|
| `profiles` | Hồ sơ người dùng, vai trò admin/office/leader/unit |
| `units` | Danh mục đơn vị chủ trì |
| `unit_members` | Gán người dùng vào một hoặc nhiều đơn vị |
| `tasks` | Nhiệm vụ, hạn, nguồn giao, tiến độ và kết quả hiện tại |
| `documents` | Văn bản giao nhiệm vụ và thông tin trích yếu |
| `task_updates` | Lịch sử các lần cập nhật tiến độ/kết quả |
| `directives` | Ý kiến/chỉ đạo gắn với nhiệm vụ |
| `task_attachments` | Metadata tệp đính kèm; tệp lưu ở kho lưu trữ riêng có kiểm soát |
| `audit_logs` | Nhật ký hoạt động để truy vết |

## 3. Ánh xạ dữ liệu ứng dụng hiện tại
- `tasks[].id` -> `tasks.legacy_id`; `title` -> `title`; `source` -> `source`; `code` -> `document_code`; `unit` -> `units.name` rồi gán `unit_id`; `person` -> `responsible_person`; `created` -> `assigned_date`; `deadline` -> `deadline`; `status` -> `status`; `progress` -> `progress`; `result` -> `result`; `note` -> `note`; `docId` -> `documents.legacy_id` rồi gán `document_id`; `completed` -> `completed_at`.
- `docs[].id` -> `documents.legacy_id`; `name` -> `name`; `agency` -> `agency`; `date` -> `document_date`; `summary` -> `summary`.
- Danh mục `units[]` được chuẩn hóa thành bảng `units`.
- Các thuộc tính thời gian ở JSON dạng ngày `YYYY-MM-DD` chuyển thành kiểu SQL `date`.

## 4. Phân quyền dự kiến
- admin: quản trị tài khoản, danh mục, toàn bộ nhiệm vụ, nhật ký và sao lưu/khôi phục.
- office: quản lý danh mục và nhiệm vụ toàn hệ thống, tổng hợp, theo dõi và nhật ký.
- leader: xem toàn hệ thống, xem báo cáo, ghi nhận chỉ đạo; không sửa dữ liệu giao việc/tiến độ của đơn vị.
- unit: chỉ xem nhiệm vụ gắn với đơn vị mình; cập nhật tiến độ, trạng thái, kết quả và ghi chú; không sửa nội dung giao, nguồn, hạn, đơn vị chủ trì hay văn bản liên kết.

## 5. Lưu ý bảo mật và triển khai
- Migration này là bản nền tảng cần được rà soát và kiểm thử trong dự án riêng trước khi áp dụng.
- Cần bổ sung kiểm thử RLS cho đủ bốn vai trò, bao gồm truy cập chéo đơn vị, thay đổi role, vô hiệu hóa tài khoản và tải tệp.
- Không cấp quyền truy cập trực tiếp cho `anon`; không đưa `service_role` key vào trình duyệt.
- Tài khoản admin ban đầu phải được tạo bằng quy trình quản trị an toàn; không hard-code mật khẩu.
- Phải phê duyệt nơi lưu trữ dữ liệu công vụ trước khi tạo dự án cơ sở dữ liệu thật.
- Chưa nhập dữ liệu backup thật trong migration này; chuyển đổi phải chạy riêng, có đối soát số lượng bản ghi và xác nhận của người quản trị.
