# Kế hoạch triển khai website TopdownFlag

> Cập nhật sau khi tích hợp. Bản Web đã nhận điểm và thời lượng từ trận bot thật. Khách xem điểm tại chỗ. Người dùng đã đăng nhập có thể lưu và mở lại trận trong hồ sơ. Hướng dẫn chạy ở [README web](TopdownFlag-web/README.md). Các mốc bên dưới là kế hoạch ban đầu. Xem [kế hoạch máy chủ](docs/server-outpost.md) cho phần tiếp theo.

## 1. Phạm vi bàn giao

Người chơi mở website, xem hướng dẫn, chơi một trận Cướp cờ với bot trên trình duyệt, rồi xem kết quả. Người đăng nhập trước khi bắt đầu có thể mở lại kết quả từ hồ sơ sau khi tải lại trang hoặc đăng nhập trên máy khác.

- **Công nghệ dự kiến** gồm React + Vite cho giao diện, Express cho API, SQLite cho dữ liệu và bản Godot Web nhúng bằng iframe.
- **Phạm vi Đồ án 1** gồm một bản đồ Outpost, khách chơi thử, tài khoản, kết quả và lịch sử riêng tư.
- **Mở rộng sau MVP** gồm phòng bằng mã mời. Mốc để lên lịch làm lobby là hai trình duyệt đã vào cùng một trận và hiển thị cùng tỉ số.
- **Bố trí triển khai** dùng một tên miền cho web, API và build Godot nhằm đơn giản hóa việc nhúng và quản lý phiên đăng nhập. SQLite đặt trên ổ lưu trữ bền vững của máy chủ.

## 2. Bố cục từng trang

Thanh điều hướng chung có logo TopdownFlag, **Chơi**, **Cách chơi** và **Đăng nhập** hoặc **Hồ sơ** tùy phiên. Nền xanh đậm theo HUD, hai đội có cả nhãn chữ lẫn màu. Trang chơi ưu tiên phần game. Các trang còn lại đọc được trên điện thoại.

| Đường dẫn | Bố cục từ trên xuống | Hành động và trạng thái cần có |
|---|---|---|
| `/` | Thanh điều hướng → ảnh Outpost lấy từ game, tên game và một câu mô tả → mục tiêu Cướp cờ minh họa bằng ba bước → chân trang nhóm | **Chơi ngay** mở `/play`. **Xem cách chơi** mở `/guide`. |
| `/play` | Tên bản đồ và chế độ → khung 16:9 có màn chờ và nút bắt đầu → nút toàn màn hình và gợi ý phím → bảng kết quả tại chỗ khi cần | Hiện rõ **Chơi thử** hoặc **Bắt đầu trận có lưu kết quả**. Hỗ trợ tải game, tải lại khi lỗi, đang đấu, đang lưu và lưu thất bại. Khách xem tỉ số ngay tại đây. Trên điện thoại hiển thị yêu cầu bàn phím và chuột. |
| `/guide` | Sơ đồ hoặc ảnh bản đồ → ba bước lấy cờ, mang về, nộp cờ → bảng phím → nút **Chơi thử** | WASD để di chuyển, chuột để ngắm, F để nhặt, G để thả. Minh họa đứng yên và giữ F 5 giây trong vùng nộp. |
| `/register` | Biểu mẫu tên hiển thị, email, mật khẩu → nút **Tạo tài khoản** → liên kết đăng nhập | Báo lỗi ngay cạnh trường, ví dụ email đã dùng. Tạo tài khoản thành công thì đăng nhập và quay lại trang chơi nếu người dùng đi từ đó. |
| `/login` | Biểu mẫu email, mật khẩu → nút **Đăng nhập** → liên kết đăng ký và chơi thử | Hiện lỗi đăng nhập trong biểu mẫu. Chỉ dùng đường dẫn nội bộ đã kiểm tra khi quay về trang trước. |
| `/matches/:id` | Trạng thái thắng/thua/hòa → tỉ số Xanh–Đỏ → bản đồ, thời lượng và thời điểm hoàn tất → **Chơi lại**, **Về hồ sơ** | Đọc trận đã lưu từ API để tải lại trang vẫn xem được. Nếu trận không khả dụng, hiện thông báo và nút về hồ sơ. |
| `/profile` | Tên hiển thị, đăng xuất → thẻ tổng trận, thắng, thua, hòa → danh sách trận mới nhất → phân trang | Mỗi dòng có thời điểm, tỉ số, kết quả và liên kết chi tiết. Hồ sơ rỗng có nút **Chơi trận đầu tiên**. Có thông báo lỗi và nút thử lại khi API lỗi. |

## 3. Thiết kế cơ sở dữ liệu

Dùng migration để tạo ba bảng dưới đây. API trả thời gian theo UTC và giao diện định dạng theo giờ địa phương.

| Bảng | Cột | Ràng buộc và mục đích |
|---|---|---|
| `users` | `id` UUID, `email` TEXT, `display_name` TEXT, `password_hash` TEXT, `created_at` TEXT | `id` là khóa chính. Email được chuẩn hóa trước khi lưu và có UNIQUE. Các cột đều bắt buộc. |
| `sessions` | `token_hash` TEXT, `user_id` UUID, `created_at` TEXT, `expires_at` TEXT | `token_hash` là khóa chính. `user_id` tham chiếu `users.id`. Cookie phiên mang token ngẫu nhiên, có HttpOnly, SameSite=Lax và Secure khi triển khai qua HTTPS. Xóa phiên khi đăng xuất. |
| `matches` | `id` UUID, `user_id` UUID, `attempt_id` UUID, `map_id` TEXT, `status` TEXT, `started_at` TEXT, `finished_at` TEXT, `blue_score` INTEGER, `red_score` INTEGER, `duration_seconds` INTEGER | `id` là khóa chính. `user_id` tham chiếu `users.id`. Cặp `(user_id, attempt_id)` là duy nhất để lần tạo lại do lỗi mạng dùng cùng bản ghi. Chỉ số điểm và thời lượng là số nguyên không âm. |

- Bật kiểm tra khóa ngoại trong SQLite. Thêm chỉ mục `matches(user_id, status, finished_at DESC, id DESC)` cho truy vấn lịch sử.
- Mỗi trận bắt đầu ở `started`, với tỉ số, thời lượng và thời điểm kết thúc để trống. Khi lưu kết quả, cập nhật toàn bộ các trường này cùng trạng thái `finished` trong một lần ghi có điều kiện. Trận thoát giữa chừng giữ trạng thái `started` và được loại khỏi lịch sử.
- API tính thắng, thua, hòa từ tỉ số vì người chơi luôn ở đội xanh trong chế độ này. Thống kê đọc từ các trận `finished` của tài khoản. Bản đầu dùng mã bản đồ `outpost` cố định.
- Mật khẩu được băm bằng thư viện hỗ trợ Argon2id hoặc scrypt. API dùng câu lệnh có tham số, kiểm tra kích thước dữ liệu đầu vào và giới hạn tần suất đăng nhập. Mọi truy vấn kết quả cá nhân lọc theo tài khoản trong phiên.

## 4. Danh sách API

Tất cả endpoint dùng tiền tố `/api`. Phản hồi lỗi có dạng `{ "error": { "code": "...", "message": "..." } }`. Dùng `400` cho dữ liệu sai, `401` khi thiếu phiên hợp lệ, `404` khi tài nguyên không khả dụng với tài khoản hiện tại và `409` khi có xung đột.

| Phương thức và đường dẫn | Đầu vào | Phản hồi hoặc hành vi |
|---|---|---|
| `POST /auth/register` | `email, displayName, password` | `201` và hồ sơ cơ bản, đặt cookie phiên. Email trùng trả `409`. |
| `POST /auth/login` | `email, password` | `200` và hồ sơ cơ bản, đặt cookie phiên. Sai thông tin trả `401` với một thông báo chung. |
| `POST /auth/logout` | Cookie phiên nếu có | `204`, xóa phiên tương ứng và cookie. |
| `GET /auth/me` | Cookie phiên | `200` với `id, email, displayName`. Dùng để khôi phục trạng thái đăng nhập khi mở trang. |
| `POST /matches` | `attemptId, mapId` | `201` với `id, mapId, status, startedAt`. Gửi lại cùng `attemptId` và bản đồ trả bản ghi đã tạo với `200`. |
| `PUT /matches/:id/result` | `blueScore, redScore, durationSeconds` | `200` và trận đã hoàn tất. Gửi lại cùng kết quả trả bản ghi cũ. Kết quả khác cho trận đã hoàn tất trả `409`. |
| `GET /matches/:id` | Mã trận | `200` và chi tiết trận đã hoàn tất của tài khoản. |
| `GET /matches?page=1&limit=10` | Trang và số dòng, tối đa 50 | `200` với `items, page, limit, total`. Thứ tự từ mới đến cũ, dùng ID để phân thứ tự khi trùng thời điểm. |
| `GET /profile/summary` | Cookie phiên | `200` với `totalMatches, wins, losses, draws`. |

API lấy `userId` từ phiên đăng nhập. Kết quả trận đấu bot do game trên trình duyệt gửi và dùng cho hồ sơ cá nhân. Khi hoàn tất trận, API chỉ cập nhật bản ghi có đúng chủ sở hữu và còn ở trạng thái `started`. Nếu có hai yêu cầu đến đồng thời, yêu cầu đến sau đọc bản ghi đã chốt để trả kết quả cũ hoặc báo xung đột.

## 5. Giao kèo tích hợp web và Godot

Thư mục triển khai `/game/` chứa nguyên bộ bản xuất Godot. React bắt tay với trang HTML của iframe qua `postMessage`. Trang HTML của game và script Godot giao tiếp qua `JavaScriptBridge`. [Tài liệu JavaScriptBridge](https://docs.godotengine.org/en/stable/tutorials/platform/web/javascript_bridge.html)

| Hướng | Sự kiện | Dữ liệu và thời điểm |
|---|---|---|
| Game → web | `topdownflag:ready` | `version: 1`. Gửi khi Godot đã sẵn sàng nhận lệnh bắt đầu. |
| Web → game | `topdownflag:start` | `version: 1, runId, mapId`. Web tạo một `runId` cho mỗi lần bấm bắt đầu. Với trận lưu, dùng giá trị này làm `attemptId` khi gọi API tạo trận. Game bỏ qua lệnh bắt đầu trùng `runId`. |
| Game → web | `topdownflag:finished` | `version: 1, runId, blueScore, redScore, durationSeconds`. Gửi khi trận kết thúc. |
| Game → web | `topdownflag:error` | `version: 1, code`. Gửi nếu game phát hiện lỗi khởi tạo hoặc bắt đầu. Web cũng có thời hạn chờ sự kiện sẵn sàng để hiện nút tải lại. |

Trình tự của một trận:

1. Web đăng ký nhận thông điệp trước khi gắn iframe. Hai bên kiểm tra đúng origin và cửa sổ gửi. Nút bắt đầu chỉ khả dụng sau sự kiện `ready`.
2. Người đăng nhập bấm bắt đầu. Web tạo trận trên API, lưu cặp `runId` và `matchId` của lượt hiện tại, rồi gửi lệnh bắt đầu. Khách bỏ qua bước gọi API. Web khóa nút trong lúc xử lý để tránh bấm lặp.
3. Web nhận kết quả, xác thực cấu trúc và đối chiếu `runId` với lượt đang chơi. Khách thấy bảng tỉ số ngay. Với tài khoản, web giữ kết quả trên trang trong lúc gọi API lưu, rồi chuyển tới trang chi tiết khi thành công.
4. Nếu lưu lỗi, giữ nguyên bảng tỉ số và hiện **Thử lưu lại** cho cùng trận. Nếu phiên hết hạn, cho đăng nhập lại ngay trên trang và chỉ thử lưu khi phiên thuộc tài khoản đã bắt đầu trận.
5. **Chơi lại** tải một lượt chơi mới với `runId` mới. Hai bạn giữ trang chạy Godot trực tiếp để phục vụ kiểm thử, đồng thời cấu hình bản nhúng chờ sự kiện `start` trước khi chạy bộ đếm trận.

Ví dụ dữ liệu để bạn làm web dựng màn kết quả trước khi Godot tích hợp xong:

```json
{
  "type": "topdownflag:finished",
  "version": 1,
  "runId": "b66245e4-586f-4c11-b0e8-229b9af37297",
  "blueScore": 2,
  "redScore": 1,
  "durationSeconds": 184
}
```

## 6. Thứ tự triển khai

| Mốc | Bạn làm web | Bạn làm game | Tiêu chí hoàn thành |
|---|---|---|---|
| **Tuần 1, đầu tuần** | Dựng React và Express, tạo route `/play`, nhúng bản xuất thật. Chốt giao kèo sự kiện và dùng iframe thử nghiệm trong lúc sửa bridge. | Xuất bản Web từ preset có sẵn. Kiểm tra game tải, lấy focus, nhận bàn phím và chuột. | Mở game từ trang web trên máy thứ hai và vào được một trận với bot. |
| **Tuần 1, cuối tuần** | Làm bố cục chung, trang chủ, hướng dẫn, khung chơi và kết quả bằng dữ liệu mẫu. | Cung cấp ảnh Outpost, xác nhận phím điều khiển, gửi thử sự kiện `ready` và `finished`. | Khách xem được hướng dẫn, bắt đầu được lượt thử và thấy bảng kết quả. |
| **Tuần 2, đầu tuần** | Tạo migration, API và biểu mẫu tài khoản. Kiểm tra đăng ký, đăng nhập, tải lại trang và đăng xuất. | Hoàn thiện lệnh bắt đầu và thông điệp kết thúc lấy dữ liệu thực từ trạng thái trận. | Phiên đăng nhập hoạt động qua việc tải lại trang. Godot gửi đúng tỉ số và thời lượng khi kết thúc. |
| **Tuần 2, cuối tuần** | Làm API trận, màn chi tiết, lịch sử và thống kê. Chạy luồng đầy đủ bằng sự kiện mẫu. | Cung cấp bản build để tích hợp, kiểm tra chơi lại nhận mã lượt mới. | Tạo trận → nhận dữ liệu mẫu → lưu → mở lại đúng trận từ hồ sơ. |
| **Tuần 3** | Tích hợp game thật. Xử lý tải lỗi, phiên hết hạn, lưu thất bại, gửi lặp và trận bỏ dở. | Chạy thử nhiều trận, cùng kiểm tra điểm, bản đồ và kết quả khi chơi lại. | Hoàn thành một trận thật trên trình duyệt và mở lại được kết quả sau khi tải lại trang. |
| **Tuần 4** | Triển khai HTTPS, lưu SQLite trên ổ bền vững, hoàn thiện hướng dẫn chạy và chuẩn bị tài khoản demo. | Chốt bản build bảo vệ và chuẩn bị kịch bản chơi có thể trình bày trong thời gian được giao. | Hai bạn chạy thử trên máy thứ hai và tiếp tục xem được lịch sử sau khi khởi động lại dịch vụ. |

Khi triển khai, cấu hình server theo thứ tự `/api/*` cho API, `/game/*` cho bản Godot, rồi mới đến giao diện React và fallback cho các route như `/matches/:id`. Kiểm tra các tệp Godot, đặc biệt là WASM, được phục vụ với đúng kiểu nội dung. Giữ cấu hình Web Demo hiện tại trong lần tích hợp đầu. [Preset Web Demo](https://github.com/thangle217/OnlineTopdownShooter/blob/main/export_presets.cfg) · [Tài liệu xuất Web của Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)

## 7. Checklist trước khi bảo vệ

- [ ] Khách tải game, chơi hết một trận và thấy tỉ số tại chỗ.
- [ ] Tài khoản mới thấy hồ sơ rỗng. Sau một trận hoàn tất, lịch sử có đúng một dòng và thống kê khớp kết quả.
- [ ] Tải lại trang kết quả hoặc mở lại từ hồ sơ vẫn thấy đúng dữ liệu.
- [ ] Tài khoản thứ hai không xem được chi tiết và không ghi được kết quả của tài khoản thứ nhất.
- [ ] Gửi lại yêu cầu tạo và lưu sau lỗi mạng không sinh bản ghi trùng. Gửi tỉ số khác cho trận đã chốt trả lỗi xung đột.
- [ ] Thoát giữa trận không làm tăng tổng trận đã chơi. Chơi lại tạo lượt mới.
- [ ] Khi game tải lỗi hoặc lưu lỗi, giao diện hiện đúng cách thử lại. Thử lưu lại sau lỗi vẫn dùng đúng trận.
- [ ] Bản triển khai chạy được trên Chrome và Edge. Các trang chủ, hướng dẫn và hồ sơ đọc được trên điện thoại.
- [ ] Kịch bản bảo vệ đi từ đăng nhập → chơi → kết quả → tải lại hồ sơ → mở trận vừa lưu.
