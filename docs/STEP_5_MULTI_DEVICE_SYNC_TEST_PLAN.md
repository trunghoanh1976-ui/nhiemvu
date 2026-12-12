# BƯỚC 5 – KỊCH BẢN KIỂM TRA ĐỒNG BỘ NHIỀU MÁY TÍNH
## Hệ thống Quản lý nhiệm vụ Đảng ủy xã Vĩnh Hoàng

**Nhánh áp dụng:** `nang-cap-he-thong-dung-chung`  
**Trạng thái:** Bộ kịch bản chuẩn bị kiểm thử; CHƯA thực hiện kiểm thử trên máy chủ thật.

## 1. Mục tiêu
Xác nhận dữ liệu được lưu tập trung và hiển thị nhất quán trên nhiều thiết bị; thao tác của mỗi nhóm người dùng bị giới hạn đúng quyền; lịch sử cập nhật được ghi nhận; không mất hoặc nhân đôi dữ liệu khi tải lại, đăng nhập lại hoặc mất kết nối tạm thời.

## 2. Điều kiện bắt buộc trước khi chạy
- Hoàn thành Bước 3 (đăng nhập và phân quyền) và Bước 4 (nhập, đối soát dữ liệu).
- Có môi trường máy chủ/CSDL dùng chung đã được cơ quan có thẩm quyền chấp thuận; cấu hình xác thực và chính sách truy cập an toàn.
- Có tài khoản thử nghiệm riêng cho 4 vai trò: `admin`, `office`, `leader`, `unit`; tài khoản `unit` gắn với đơn vị thử nghiệm cụ thể.
- Dùng dữ liệu giả lập hoặc bản sao đã được phép sử dụng; không thử nghiệm bằng hồ sơ mật, dữ liệu cá nhân nhạy cảm hoặc dữ liệu công tác chưa được phép đưa lên dịch vụ bên ngoài.
- Chuẩn bị tối thiểu 3 thiết bị/trình duyệt độc lập: máy Văn phòng, máy lãnh đạo, máy đơn vị. Ghi nhận phiên bản ứng dụng, thời điểm và người thực hiện.

**Không được coi việc mở cùng một website tĩnh hoặc cùng một trình duyệt là bằng chứng đồng bộ.** Phải chứng minh các thiết bị đọc/ghi cùng một CSDL tập trung.

## 3. Ma trận kiểm thử

| Mã | Thao tác kiểm thử | Thiết bị/ vai trò | Kết quả mong đợi | Kết quả |
|---|---|---|---|---|
| SYNC-01 | Văn phòng tạo nhiệm vụ thử nghiệm và lưu | Máy 1 – office | Nhiệm vụ được ghi vào CSDL, có mã định danh duy nhất | Chưa chạy |
| SYNC-02 | Mở/tải lại danh sách nhiệm vụ | Máy 2 – leader | Nhìn thấy nhiệm vụ mới và nội dung giống máy 1 | Chưa chạy |
| SYNC-03 | Mở danh sách nhiệm vụ được giao | Máy 3 – unit | Chỉ nhìn thấy nhiệm vụ thuộc đơn vị được phân công | Chưa chạy |
| SYNC-04 | Đơn vị cập nhật tiến độ, trạng thái, kết quả và ghi chú | Máy 3 – unit | Dữ liệu được lưu; không sửa được trường quản trị ngoài phạm vi cho phép | Chưa chạy |
| SYNC-05 | Tải lại màn hình máy Văn phòng | Máy 1 – office | Nhận được cập nhật từ máy 3, không cần nhập lại thủ công | Chưa chạy |
| SYNC-06 | Lãnh đạo mở nhiệm vụ và xem cập nhật | Máy 2 – leader | Thấy dữ liệu mới; không có quyền sửa trực tiếp nhiệm vụ nếu thiết kế quyền không cho phép | Chưa chạy |
| SYNC-07 | Đơn vị A thử truy cập nhiệm vụ của đơn vị B | Máy 3 – unit | Bị từ chối ở cả giao diện và tầng CSDL/API | Chưa chạy |
| SYNC-08 | Đăng xuất, đăng nhập lại trên thiết bị khác | Các vai trò | Dữ liệu vẫn còn; quyền được áp dụng theo tài khoản đăng nhập | Chưa chạy |
| SYNC-09 | Hai người cùng cập nhật một nhiệm vụ | Máy 1 và máy 3 | Có quy tắc xử lý cập nhật đồng thời; không âm thầm ghi đè gây mất dữ liệu | Chưa chạy |
| SYNC-10 | Ngắt mạng khi đang thao tác, sau đó kết nối lại | Một thiết bị | Thông báo rõ trạng thái; không báo lưu thành công khi máy chủ chưa nhận; không tự nhân đôi bản ghi | Chưa chạy |
| SYNC-11 | Kiểm tra lịch sử thay đổi | office/admin | Có người thực hiện, thời điểm và nội dung thay đổi theo thiết kế nhật ký | Chưa chạy |
| SYNC-12 | Đối chiếu số lượng và mã nhiệm vụ sau nhập dữ liệu | office/admin | Khớp dữ liệu nguồn đã được phê duyệt; không thiếu hoặc trùng | Chưa chạy |

## 4. Tiêu chí đạt
1. Cả ba thiết bị đọc được cùng một trạng thái dữ liệu từ CSDL tập trung.
2. Thay đổi đã được máy chủ xác nhận phải xuất hiện trên thiết bị khác sau khi làm mới/đồng bộ trong thời gian mục tiêu được thống nhất trước kiểm thử. Ghi lại thời gian thực tế; không tự đặt SLA khi chưa được phê duyệt.
3. Không có tài khoản nào đọc hoặc sửa dữ liệu ngoài phạm vi quyền.
4. Không mất, nhân đôi hoặc ghi đè âm thầm dữ liệu khi cập nhật đồng thời hay gián đoạn mạng.
5. Lịch sử thay đổi có thể truy vết; dữ liệu sau nhập được đối soát với bản nguồn.
6. Các lỗi nghiêm trọng về xác thực, phân quyền, rò rỉ dữ liệu hoặc sai lệch dữ liệu phải được khắc phục và kiểm thử lại trước khi chuyển Bước 6.

## 5. Biên bản ghi nhận kết quả
Với mỗi mã kiểm thử, ghi: ngày giờ; người thực hiện; tài khoản/vai trò; thiết bị/trình duyệt; dữ liệu thử nghiệm; các bước đã làm; kết quả thực tế; ảnh/chứng cứ; đạt/không đạt; mã lỗi; người xử lý; ngày kiểm thử lại.

## 6. Điều kiện chuyển sang Bước 6
Chỉ đề nghị chạy thử, nghiệm thu khi:
- Bước 3 và Bước 4 đã hoàn tất, được kiểm tra độc lập.
- Toàn bộ kiểm thử trọng yếu SYNC-01 đến SYNC-08 và SYNC-11, SYNC-12 đạt; SYNC-09 và SYNC-10 được xử lý đạt theo phương án đã thống nhất.
- Có biên bản kiểm thử, danh sách lỗi đã khắc phục và xác nhận của đơn vị phụ trách.
- Được phê duyệt về hạ tầng, an toàn thông tin và phạm vi dữ liệu sử dụng.

## 7. Kết luận trạng thái hiện tại
Tài liệu này mới là **kịch bản kiểm thử**. Chưa có cơ sở để xác nhận hệ thống đã đồng bộ thành công vì máy chủ CSDL dùng chung chưa được thiết lập, bước nhập dữ liệu chưa được xác nhận hoàn tất và chưa có tài khoản thử nghiệm trên môi trường thực. Không triển khai lên nhánh `main` hoặc website đang sử dụng trong bước này.
