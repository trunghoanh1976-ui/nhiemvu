# Đánh giá kỹ thuật và kế hoạch nâng cấp
## Hệ thống Quản lý nhiệm vụ Đảng ủy xã Vĩnh Hoàng

> Tài liệu làm việc trên nhánh `nang-cap-he-thong-dung-chung`. Nhánh `main` và website đang vận hành không bị thay đổi.

## 1. Hiện trạng mã nguồn đã kiểm tra

- Ứng dụng hiện tập trung trong một tệp `index.html` (HTML, CSS và JavaScript).
- Dữ liệu nghiệp vụ đang lưu bằng `localStorage` của trình duyệt, khóa `vh_tasks_db`. Vì vậy dữ liệu giữa các máy/người dùng không tự đồng bộ.
- Cơ chế đăng nhập hiện được kiểm tra trực tiếp trong mã JavaScript phía trình duyệt. Đây không phải cơ chế xác thực an toàn cho ứng dụng dùng chung; cần thay thế bằng xác thực phía máy chủ.
- Có chế độ khách chỉ xem và chế độ quản trị hiện tại; chưa đáp ứng mô hình phân quyền bốn nhóm đã thống nhất.
- Cấu trúc dữ liệu phía trình duyệt hiện có các nhóm nhiệm vụ, tài liệu, đơn vị và cài đặt.

## 2. Mục tiêu kiến trúc

Giữ giao diện và luồng nghiệp vụ quen thuộc; chuyển dữ liệu từ lưu cục bộ sang cơ sở dữ liệu tập trung; xác thực và phân quyền ở phía máy chủ; ghi nhật ký thao tác; có sao lưu và khả năng khôi phục được kiểm soát.

Kiến trúc đích dự kiến:

1. Giao diện web: tiếp tục phục vụ qua GitHub Pages hoặc máy chủ web được cơ quan phê duyệt.
2. Dịch vụ xác thực: tài khoản cá nhân, phiên đăng nhập, chính sách mật khẩu và thu hồi phiên.
3. Cơ sở dữ liệu tập trung: lưu nhiệm vụ, đơn vị, tài liệu, tiến độ, kết quả, chỉ đạo và nhật ký.
4. Lớp kiểm soát truy cập: kiểm tra quyền tại API/cơ sở dữ liệu; không chỉ ẩn nút trên giao diện.
5. Sao lưu/khôi phục: định kỳ, có kiểm tra khả năng phục hồi và giới hạn người được phép khôi phục.

Nhà cung cấp dịch vụ, nơi đặt máy chủ và việc đưa dữ liệu công vụ lên môi trường bên ngoài phải được cơ quan có thẩm quyền xem xét, phê duyệt trước khi vận hành thật. Không đưa dữ liệu mật hoặc dữ liệu cá nhân nhạy cảm lên dịch vụ chưa được phê duyệt.

## 3. Ma trận quyền dự kiến

| Chức năng | admin | office | leader | unit |
|---|---:|---:|---:|---:|
| Quản trị tài khoản, phân quyền | Có | Không | Không | Không |
| Quản lý danh mục đơn vị | Có | Có | Xem | Không |
| Tạo/giao và chỉnh sửa mọi nhiệm vụ | Có | Có | Không | Không |
| Xem toàn bộ nhiệm vụ | Có | Có | Có | Không |
| Xem nhiệm vụ được giao cho đơn vị mình | Có | Có | Có | Có |
| Cập nhật tiến độ, kết quả của đơn vị mình | Có | Có | Không | Có |
| Xem báo cáo toàn hệ thống | Có | Có | Có | Không |
| Ghi nhận ý kiến/chỉ đạo lãnh đạo | Theo phân quyền cấu hình | Theo phân quyền cấu hình | Có | Không |
| Xem nhật ký thao tác | Có | Có | Không | Không |
| Khôi phục bản sao lưu | Có | Không | Không | Không |

Quyền thực tế phải được kiểm tra ở máy chủ/cơ sở dữ liệu. Tài khoản đơn vị chỉ được truy cập dữ liệu gắn với đơn vị được phân công.

## 4. Lộ trình triển khai trên nhánh riêng

### Giai đoạn 1 — Bảo toàn và chuẩn hóa
- Giữ nguyên `main`; mọi thay đổi thực hiện trên nhánh phát triển.
- Lập bộ dữ liệu mẫu/kiểm thử; xác định cấu trúc và quy tắc chuyển đổi dữ liệu cũ.
- Chuẩn hóa định danh nhiệm vụ, đơn vị, người dùng, trạng thái và lịch sử cập nhật.

### Giai đoạn 2 — Nền tảng dùng chung
- Tích hợp đăng nhập an toàn và bốn nhóm quyền.
- Xây dựng API/cơ sở dữ liệu tập trung, kiểm soát truy cập theo đơn vị.
- Chuyển các thao tác đọc/ghi nhiệm vụ từ `localStorage` sang dịch vụ tập trung.
- Giữ cơ chế xuất dữ liệu dự phòng trong giai đoạn chuyển đổi.

### Giai đoạn 3 — Kiểm thử và nghiệm thu
- Kiểm thử đồng thời nhiều người dùng, phân quyền chéo đơn vị, lỗi mạng và khôi phục dữ liệu.
- Đối chiếu số lượng/bản ghi trước và sau chuyển đổi.
- Kiểm tra nhật ký thao tác, sao lưu, bảo mật và khả năng sử dụng trên máy tính/điện thoại.
- Chỉ đề xuất hợp nhất vào `main` sau khi có kết quả kiểm thử và người quản lý chấp thuận.

## 5. Điều kiện trước khi vận hành chính thức

- Cơ quan phê duyệt nền tảng lưu trữ, máy chủ, tài khoản quản trị và phương án bảo vệ dữ liệu.
- Thay thế hoàn toàn kiểm tra mật khẩu ở phía trình duyệt bằng xác thực an toàn phía máy chủ.
- Không lưu khóa bí mật, mật khẩu quản trị hoặc thông tin kết nối cơ sở dữ liệu có quyền cao trong mã frontend.
- Có quy trình cấp/thu hồi tài khoản, phân công đơn vị, sao lưu, khôi phục và xử lý sự cố.
- Có biên bản kiểm thử và xác nhận nghiệm thu trước khi chuyển lưu lượng người dùng sang phiên bản mới.

## 6. Ghi chú dữ liệu chuyển đổi

Bản sao lưu do người dùng cung cấp trong quá trình làm việc được dùng làm nguồn đối chiếu cho bước chuyển đổi; không tự ý sửa hoặc ghi đè bản gốc. Khi nhập dữ liệu phải có báo cáo số bản ghi, bản ghi lỗi/trùng và kết quả đối soát để người quản trị xác nhận.
