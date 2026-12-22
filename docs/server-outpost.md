# Outpost trên Web và kế hoạch máy chủ 5v5

## Tình trạng bản tích hợp

Trình duyệt chạy Godot Web, có một người chơi, hai bot xanh và năm bot đỏ. Mỗi tab có một trận riêng. Express phục vụ trang, game và API. Tài khoản có thể lưu tỉ số cùng thời lượng, mở lại trong hồ sơ. SQLite lưu ở /app/data trong container. Khách chơi được mà không cần tài khoản.

[Website](../TopdownFlag-web/README.md) gửi lệnh chơi khi [Godot báo sẵn sàng](../game/playtest/web_round.gd). Mã runId phân biệt các lần chơi. Đóng trang hoặc rời trận giữa chừng sẽ không cộng vào thống kê. Nút thử lưu lại dùng cùng mã trận nếu trang còn mở. Nếu đóng trang lúc lưu thất bại, trình duyệt chưa có hàng đợi để gửi lại sau.

Điểm của trận bot do trình duyệt báo. Chỉ dùng cho lịch sử cá nhân. Trước khi mở xếp hạng cần tách hẳn kết quả chính thức do máy chủ trận đấu xác nhận.

## Mốc 1. Cho người ngoài chơi bản bot qua HTTPS

1. Chuẩn bị một VPS Linux chạy Docker Engine và Compose, có dung lượng lưu dữ liệu bền vững. Chọn khu vực gần người thử. Có thể bắt đầu thử với 2 vCPU và 4 GB RAM, sau đó đo thực tế trước khi quyết định số phòng. Đây là cấu hình đề xuất để đo.
2. Trỏ tên miền tới VPS. Đặt reverse proxy hỗ trợ HTTPS như Caddy ở phía trước, chuyển tiếp tới Express trên địa chỉ nội bộ. Website, /game và /api phải cùng origin. Để chứng chỉ tự gia hạn và kiểm tra URL công khai.
3. Kiểm tra bản phát hành thành công tại [Actions](https://github.com/thangle217/OnlineTopdownShooter/actions/workflows/topdownflag-web.yml). Chọn image ghcr.io/thangle217/onlinetopdownshooter-web theo SHA cụ thể. Nếu package riêng tư, cấp quyền đọc package cho cơ chế kéo image trên máy chủ. Không đặt thông tin đăng nhập trong Git.
4. Cấu hình TOPDOWNFLAG_ORIGIN đúng origin HTTPS, ví dụ https://play.example.com. Gắn volume /app/data ngoài vòng đời container. Lập lịch sao lưu nhất quán cho SQLite ở chế độ WAL và thử khôi phục vào một cơ sở dữ liệu riêng.
5. Thử bằng hai máy trên hai mạng. Mỗi máy phải tải được game, chơi hết trận và xem lịch sử của chính mình. Thay container và kiểm tra dữ liệu còn nguyên. Kiểm tra đăng nhập sau reverse proxy và cấu hình chính xác số proxy được tin cậy trước khi dùng giới hạn yêu cầu theo địa chỉ người dùng.

Ví dụ Compose cho trường hợp Caddy chạy trực tiếp trên VPS. Lưu riêng trên máy chủ và gán PUBLIC_ORIGIN, IMAGE_TAG theo cấu hình thực tế.

```yaml
services:
  web:
    image: ghcr.io/thangle217/onlinetopdownshooter-web:${IMAGE_TAG:?set a published commit SHA}
    restart: unless-stopped
    ports:
      - "127.0.0.1:3001:3001"
    environment:
      TOPDOWNFLAG_ORIGIN: ${PUBLIC_ORIGIN:?set an HTTPS origin}
    volumes:
      - outpost_data:/app/data
volumes:
  outpost_data:
```

Ví dụ Caddyfile, thay tên miền trước khi dùng.

```caddyfile
play.example.com {
    encode zstd gzip
    reverse_proxy 127.0.0.1:3001
}
```

## Mốc 2. Cập nhật sau mỗi lần push

[Workflow hiện tại](../.github/workflows/topdownflag-web.yml) chạy kiểm thử Web, xuất Godot, build container và thử các tệp game. Khi push vào main và kiểm tra thành công, bước publish gửi image có tag theo SHA và latest lên GitHub Container Registry. Bước này chưa thay container trên VPS.

- Lần đầu, dùng IMAGE_TAG trỏ tới SHA đã xuất bản rồi chạy `docker compose pull web` và `docker compose up -d --no-deps web` ở thư mục Compose. Kiểm tra /api/health, /api/game và chơi thử từ trang /play. Kiểm tra HTTPS, phiên, MIME của WASM và kết quả đã lưu.
- Sau khi chạy tay thành công, thêm job deploy phụ thuộc publish, chỉ với push main trong môi trường production. Giới hạn một lần triển khai tại một thời điểm. Dùng kết nối tới VPS có quyền đủ để cập nhật riêng ứng dụng. Gắn SHA của chính lần build đó, theo dõi sức khỏe sau khi thay container. Lưu SHA trước đó để quay lại nếu kiểm tra lỗi. Không xóa volume khi nâng cấp. Mọi thay đổi cấu trúc dữ liệu phải có đường lui.
- Trình duyệt đã mở giữ code đang chạy. Mời tải lại sau khi kết thúc trận. Kiểm tra phiên bản trước khi mở trận mới, cho phép tải lại khi client cũ. Nếu phục vụ nhiều phiên bản song song, dùng đường dẫn game theo mã bản phát hành để tránh tải lẫn JS, WASM và PCK.

## Mốc 3. Hai trình duyệt chơi cùng một trận

| Thành phần | Trách nhiệm |
|---|---|
| React và Express | Tài khoản, nút Play, cấp vé vào trận ngắn hạn, tìm phòng, lịch sử |
| Godot Web | Đọc input, dự đoán chuyển động của mình, nội suy người khác, hiển thị hình ảnh và âm thanh |
| Godot headless | Xử lý phòng, đội, bot, di chuyển, va chạm, sát thương, đạn, nhặt đồ, cờ, thời gian và kết quả |
| Reverse proxy | Chuyển HTTPS tới web và WSS /ws tới dịch vụ game |
| SQLite | Tài khoản, thống kê, trận đã hoàn tất. Trạng thái từng tick ở bộ nhớ của dịch vụ game |

1. Tách [DemoMatch](../game/playtest/demo_match.gd) khỏi chuột, bàn phím, HUD, camera và pause toàn cục. Chạy riêng một phòng headless. Menu của một người chỉ khóa điều khiển riêng. Mỗi phòng có đồng hồ và nhóm entity độc lập.
2. Cho hai Godot Web kết nối qua WSS. Cấp player ID và room ID, người vào sau nhận trạng thái đầy đủ. Thử mốc ban đầu 30 tick vật lý mỗi giây, gửi 15–20 bản cập nhật mỗi giây. Kiểm tra lại độ chính xác đạn và chi phí CPU trước khi chốt.
3. Làm một trận nhỏ trước. Người chơi gửi hướng di chuyển, hướng ngắm và thao tác có số thứ tự. Server tính vị trí, bắn một loại pistol, trúng đạn, máu, chết, hồi sinh, nhặt và nộp cờ. Thử hai máy thấy cùng tỉ số khi cờ nhà bị lấy, cùng kết quả khi hết giờ hoặc ghi điểm đồng thời.
4. Chỉ chuyển sang bước kế tiếp khi hai máy cùng thấy vị trí, máu, cờ và kết quả nhất quán. Đo độ trễ, độ trễ nhập lệnh khi mạng chập chờn và mức sai lệch sau khi server sửa vị trí.

## Mốc 4. Hoàn thiện 5v5

- Express ghép phòng, phân đội cân bằng, tối đa năm người mỗi bên, thêm bot bù chỗ trống theo cấu hình. Thử người vào giữa trận. Khi mất kết nối, giữ pawn 120 giây, xóa input và chỉ trả quyền điều khiển cho đúng người khi kết nối lại. Dọn phòng theo luật trận khi hết người thật.
- Chuyển lần lượt súng và projectile, loot, loadout, dao, grenade, phép, tường băng, khói, boss và phần thưởng E sang quyết định từ server. Client dựng VFX từ sự kiện. Thử cùng nhặt một món, đổi súng còn đạn, chết giữa lúc niệm phép, mất kết nối khi đang cầm cờ.
- Game server gửi kết quả đã xác nhận cho Express qua kênh nội bộ. Lưu kết quả một lần theo mã trận và người tham gia. Mở rộng dữ liệu cho nhiều người, màu đội, điểm cá nhân, thắng thua theo đội thực và phiên bản luật. Tách lịch sử đấu bot khỏi lịch sử PvP.
- Chạy nhiều trận đủ 10 người, rồi tăng từng phòng. Đo thời gian xử lý tick, CPU, RAM, băng thông, độ trễ và tỉ lệ kết nối lại. Thử mất mạng, restart, lỗi lưu điểm và thay phiên bản. Chỉ mở thêm phòng khi còn đủ tài nguyên.
- Lúc cập nhật, ngừng cấp trận mới cho phiên bản cũ và cho trận đang chơi kết thúc. Phòng mới dùng bản mới, ghép đúng phiên bản client với server. Cần thử phục hồi trước khi công khai.

## Tài liệu

[Godot WebSocket](https://docs.godotengine.org/en/stable/tutorials/networking/websocket.html) · [Dedicated server](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_dedicated_servers.html) · [JavaScriptBridge](https://docs.godotengine.org/en/stable/tutorials/platform/web/javascript_bridge.html) · [GitHub Container Registry](https://docs.github.com/en/actions/use-cases-and-examples/publishing-packages/publishing-docker-images) · [Docker Compose trên máy chủ](https://docs.docker.com/compose/how-tos/production/)
