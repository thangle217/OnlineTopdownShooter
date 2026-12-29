# Outpost trước khi thuê VPS

Mục tiêu là giữ nguyên nội dung, độ phân giải, số đạn, lượng hiệu ứng và luật chơi, đồng thời đo riêng tốc độ dựng hình, tốc độ mô phỏng và độ trễ kết nối. [Báo cáo ban đầu](kiem-tra-truoc-vps.md) mô tả hiện trạng trước đợt sửa này.

## 1. Phòng chơi và kết quả

[Điều phối phòng](../TopdownFlag-web/server/rooms.mjs) tiếp nhận tối đa 20 người, mặc định hai phòng. Mỗi trận có 10 vị trí. Đủ bốn người có thể ghép ngay, sau 25 giây cho phép bắt đầu với một người mỗi đội, còn một mình thì trả về giao diện tìm trận. Người mới thay bot, ưu tiên thay Medium. Phòng ngừng nhận người mới khi có đội được 4 điểm hoặc còn 60 giây. Người đã giữ chỗ vẫn có thể kết nối lại.

- Trước đây sau khi đã trả kết quả còn 5 giây dọn phòng, đăng ký trận mới trong khoảng này có thể gặp lỗi 409. Hiện tại ghế cũ đã kết thúc được loại ngay khỏi phép đếm. Dữ liệu kết quả vẫn gắn với mã trận và tài khoản cũ.
- Sửa trường hợp nhiều người vào cùng lúc. Hàng đợi nâng cấp WebSocket cách nhau 45 ms trong cùng một phòng, chỉ ở lúc mở kết nối. Đợt thử dồn 20 yêu cầu ban đầu vào được 18. Sau sửa, ba lượt đều đủ 20. Ghi roster qua file tạm và đổi tên. Nếu Windows đang khóa file, thử lại với danh sách mới nhất và chưa cấp vé khi chưa ghi được. Log vẫn có thể ghi EPERM tạm thời.
- Khi chờ tải lần đầu, máy chủ dành 135 giây cho ghế, giao diện có thời hạn tải 100 giây. Khi mất kết nối sau khi đã vào, giữ chỗ 60 giây từ lúc server phát hiện. Client phát hiện 15 giây thiếu trạng thái, server phát hiện 20 giây thiếu nhịp liên lạc. Tải lại trong cùng tab để dùng vé phiên. Không khôi phục trận đang chạy sau khi cả tiến trình bị tắt.
- Sửa đường dẫn hai đồ trang trí căn cứ sang Chosen. Sửa kiểm thử liên quan tên bot, phím chính và thời điểm khởi tạo đường đi. Không đổi thời gian thật trong bản chơi, vẫn 10 giây đếm ngược, hồi sinh 10 giây và trận 600 giây.

## 2. Tải game Web

[pack-game.mjs](../TopdownFlag-web/scripts/pack-game.mjs) chạy sau prepare:game. Tạo gzip cho tệp lớn và tính mã phiên bản theo nội dung. [Máy chủ](../TopdownFlag-web/server/game-assets.mjs) dùng đường dẫn /game/v/<mã>/ cho cache dài hạn. /api/game, HTML trang chính và đường dẫn cũ không bị giữ cố định theo kiểu này. Trình duyệt nhận gzip nếu hỗ trợ. WASM giữ đúng MIME. [Giao thức](../TopdownFlag-web/protocol.mjs) dùng chung trong web, hàng đợi và công cụ thử. Tăng phiên bản này khi thay đổi hợp đồng truyền dữ liệu không tương thích.

Bản xuất cuối 9079bedc62da852e nén các tệp JavaScript, WASM và PCK từ 64.662.223 xuống 32.513.649 byte. Không thay đổi ảnh, nhạc hoặc chất lượng xuất. Thử cache trống bằng Chrome, giới hạn tải 5 Mbps, đã vào được ghế sau 67,17 giây tính từ yêu cầu iframe. Đây là thử thời hạn tải, ba vị trí còn lại chỉ đặt chỗ.

## 3. Phản hồi điều khiển và đồ họa

[Client](../game/network/local_session.gd) gửi số thứ tự của input. Khi bấm đi, [bộ dự đoán](../game/network/movement_prediction.gd) cho nhân vật di chuyển ngay, kiểm tra va chạm và trượt theo tường. Khi nhận tọa độ chính thức, client tính lại tối đa 15 bước chưa được xác nhận. Lệch nhỏ tới 36 px được kéo về dần. Khi hồi sinh hoặc dịch chuyển xa, bỏ lịch sử. Client không tự quyết trúng đạn, máu, vật phẩm hay điểm số.

- Server gửi 30 lần cập nhật mỗi giây. Vẫn lọc quyền nhìn theo đội. Khi không có nhân vật tàng hình, hai đội dùng chung một gói công khai. Khi cần giấu vị trí, tạo hai gói đã lọc độc lập. Lúc nhập lại hai luồng hoặc một đội mất dữ liệu, gửi lại trạng thái đầy đủ. Khi một kết nối tồn trên 256 KiB, tạm bỏ bản cập nhật trung gian và gửi lại trạng thái đầy đủ sau đó. Giữ thông tin kết quả. Giao diện web hiển thị RTT trong thanh dưới game. Trong iframe, `window.OutpostPage.stats` chứa RTT, khoảng cách lớn nhất giữa hai lần nhận và độ lệch vị trí gần nhất.
- Server headless bỏ bước tạo gợn nước, phát tiếng bước chân, đổi màu nhân vật và dựng vệt gió cho người xem tại server. Các client vẫn tự dựng từ dữ liệu đã đồng bộ.
- Bot so khoảng cách bình phương khi tìm vật phẩm. Khi tìm chỗ nấp, kiểm tra xem tầm nhìn có bị chắn trước khi tính chuyển động của cả thân bot. Vẫn dùng va chạm thật.
- [Trails](../game/network/straight_trails.gd) dùng MultiMesh để vẽ nhiều vệt thẳng trong cùng lượt. Mỗi viên vẫn có vị trí, màu, chiều dài, độ rộng, độ thuôn và độ mờ riêng. Đạn local giữ đầu vệt tròn. Dạng cong tiếp tục vẽ theo các điểm. [Bản sao phía client](../game/network/outpost_effects.gd) tái sử dụng tối đa 192 sprite đã rảnh. Nếu cần thêm đạn vẫn sinh mới. Không hạ độ phân giải hoặc bỏ đạn để nâng FPS.

### Đo khi nhiều hiệu ứng

Chrome ẩn, Intel UHD qua D3D11, 1600 × 900, 2 giây làm nóng và 8 giây lấy mẫu mỗi mức. Cảnh Outpost có HUD và 10 nhân vật, vị trí dựng sẵn, hai đám khói, hai vùng cháy, mỗi vùng 64 điểm lửa và bốn cụm pixel va chạm mỗi lần cập nhật. Không chạy AI hay chuyển gói mạng trong phép đo này.

| Khối lượng | FPS trình duyệt trước | Sau qua các lượt | P95 khung hình trước → lượt cuối | Khung trên 50 ms trước → cuối |
|---|---:|---:|---:|---:|
| 64 đạn | 25,50 | 72,63–93,42 | 56,0 → 14,3 ms | 23 → 0 |
| 160 đạn | 12,80 | 66,24–91,85 | 124,8 → 14,6 ms | 97 → 0 |
| Local tạo 120 viên/giây | chưa đo | 59,63–90,88 | lượt cuối 14,5 ms | lượt cuối 0 |

Lượt cuối đo đồng thời bằng thời gian giữa các lần Godot gọi _process. Kết quả 93,45 / 92,04 / 90,85 FPS theo thứ tự trên. Mốc 160 viên có thời gian P95 từ sự kiện bàn phím giả lập tới callback vẽ kế tiếp giảm từ 125,8 xuống 21,2 ms. Phép đo này không bao gồm hành trình bắn, server xác nhận và màn hình hiển thị thật. Đoạn thử local dùng đạn thật với mặt nạ va chạm bằng 0 để phát đều, không đại diện chi phí đánh trúng. Bản Play with Bots bình thường đã vào trận, di chuyển và bắn được. Chưa bảo đảm 60 FPS trên mọi máy.

Hai tab Chrome đăng ký hai tài khoản thử, vào trận nhận đúng đội và kết quả, mỗi tài khoản có 1 lịch sử PvP và 0 lịch sử bot. Chơi lại ngay đã nhận phiên mới. Tám mẫu RTT local là 17–25 ms. Có một lần khoảng cách giữa hai lần nhận dữ liệu đạt 336 ms. Khi giả lập thêm 50 ms mỗi chiều, hai mẫu RTT là 148 và 466 ms. Một tab tải lại vẫn về đúng ghế, tab kia nhận thêm 349 gói. Trong giai đoạn đó có cửa sổ P95 phía server lên 24,4 ms khi server và hai trình duyệt cùng chạy trên máy. Cần đo trên máy riêng và mạng thật.

## 4. Đóng gói và kiểm tra phiên bản

[Workflow](../.github/workflows/topdownflag-web.yml) dùng Node 24 và Godot 4.7.2 standard. Web dùng Compatibility và mẫu xuất đơn luồng. [Bước staging](../TopdownFlag-web/scripts/stage-runtime.mjs) chạy trên checkout sạch sau khi import. Chỉ đưa project, game, Chosen (gồm âm thanh), icon và cache import cần thiết sang runtime. [Dockerfile](../TopdownFlag-web/Dockerfile) có cả Node, trang web, bản game, Godot Linux và project đã import. Node mở phòng bằng Godot headless tại loopback.

| Điểm kiểm tra | Ý nghĩa |
|---|---|
| /api/health | Node trả lời |
| /api/game | Có đủ tệp để tải game, trả về đường dẫn phiên bản |
| /api/ready | Có tệp Web, bản đóng gói có phiên bản giao thức khớp, đường dẫn Godot và project tồn tại, máy chủ đang nhận người |
| Smoke test của CI | Khởi động image, hỏi HTTP, thử gzip, ghép 4 client Godot thật qua WebSocket và kiểm tra đã chơi được. Lỗi sẽ chặn bước công bố image. |

Chỉ kiểm tra /api/health là chưa đủ. Kiểm tra /api/ready cũng chưa chứng minh binary khởi chạy được, vì vậy CI phải mở phòng. Trên Windows đã kiểm tra bản project rút gọn với chính Godot Windows, chưa chạy được image Linux do máy không có Docker và WSL. Chưa có lượt chạy GitHub Actions cho mã local này.

## 5. Vận hành và sao lưu

### Khởi động trên VPS khi đã có máy

1. Kiểm tra các file Git chưa theo dõi trước khi phát hành. Cần có cả game/network, các tệp Chosen mới và âm thanh đã chọn, migration 002, protocol.mjs, server, scripts, test, workflow và deploy. Không thêm DB, thông tin đăng nhập, .env, runtime hoặc asset thư viện thô. Khi đẩy main thành công và CI qua, GHCR nhận tag theo commit và latest.
2. Chuẩn bị Linux x86-64 có Docker Compose v2, flock và tên miền trỏ đúng máy. Tại thư mục deploy sao chép .env.example thành .env. Điền DOMAIN chỉ gồm tên miền và OUTPOST_IMAGE dạng ghcr.io/chusohuu/tenrepo-web:latest. Đăng nhập GHCR trên máy nếu image riêng tư. Kiểm tra dải 172.30.70.0/24 không trùng mạng có sẵn. Nếu đổi dải, đổi đồng bộ IP proxy và TRUSTED_PROXY.
3. Chạy `sh update.sh` trong deploy. [Compose](../deploy/compose.yaml) chỉ công bố cổng 80 và 443 qua [Caddy](../deploy/Caddyfile). Không công bố cổng Node, cổng Godot hoặc thư mục DB. Kiểm tra HTTPS, /api/ready, đăng nhập, cookie, WSS và vào hai đội từ hai mạng. Tránh ghi đường dẫn vé /arena vào log proxy. Không sao chép vé phiên vào báo cáo lỗi.
4. Xem `docker compose logs --tail 120 app`. STATUS gồm số người, phòng, người chờ, RAM tiến trình Node, P99 vòng sự kiện và số kết quả chờ lưu. METRICS theo từng phòng mỗi 600 tick lần lượt là P50/P95/P99 thời gian mô phỏng (ms), số byte dữ liệu đã nén được gửi, bộ nhớ tĩnh Godot (byte), thời gian từ lúc khởi động (ms), số tick dưới 16,667 ms, đỉnh hàng đợi gửi (byte), tổng micro giây cho bot, tạo snapshot và đóng gói/gửi. Dùng `docker stats` cho CPU/RAM toàn container. So sánh mốc thời gian 600 tick với 10 giây thực.
5. Nếu pendingResults không giảm sau vài lần thử lại, kiểm tra chỗ trống và lỗi SQLite. Khi có RESULT, [hộp chờ](../TopdownFlag-web/server/results.mjs) ghi tệp tạm trên cùng volume rồi đổi tên, thử lưu ngay, thử lại mỗi 10 giây và cả sau khởi động lại. ID người chơi và ID trận chống ghi đôi. Nếu vừa hết chỗ vừa không ghi được DB thì bản trong bộ nhớ có thể mất khi tắt tiến trình. Không xóa thư mục .pending.

### Cập nhật và phục hồi

- Sau khi push lên `main`, mở [GitHub Actions](https://github.com/thangle217/OnlineTopdownShooter/actions/workflows/topdownflag-web.yml) để xem kết quả. Trên VPS, [trình cập nhật](../deploy/auto_update.py) kiểm tra lần push mới nhất khoảng 5 phút một lần. Nếu CI thành công và SHA khác bản đang chạy, VPS tải image theo SHA, kiểm tra nhãn phiên bản rồi gọi [update.sh](../deploy/update.sh) bằng digest. Chỉ image ứng dụng được cập nhật. Nếu sửa cấu hình VPS, Caddy, Compose hoặc chính trình cập nhật, hãy kiểm tra và cài riêng các thay đổi đó.
- Khi đổi phiên bản, server ngừng nhận trận mới, chờ tối đa 13 phút cho phòng cũ kết thúc, sao lưu SQLite rồi khởi động bản mới. Có thể có gián đoạn ngắn. Nếu thành công, `.env` lưu digest mới, giữ nguyên tên miền và cấu hình một phòng trong `compose.override.yaml`. Tải lại tab game để nhận phiên bản mới.
- Nếu `update.sh` trả lỗi, trình cập nhật ghi SHA vào `.failed-release` để tránh lặp lại cùng bản lỗi. Kiểm tra log và xử lý nguyên nhân trước khi thử lại. Push bản sửa với SHA mới để tiếp tục tự động. Nếu ổ Docker còn dưới 2 GiB, trình cập nhật ngừng tải thêm. Kiểm tra dung lượng bằng `docker system df` và `df -h /`. Giữ bản đang chạy, bản dự phòng và volume dữ liệu.
- Khi kiểm tra bản mới thất bại, script thử khởi động lại image trước. Để quay lại thủ công, kiểm tra digest rồi dùng `sh update.sh "$(cat .previous-image)"`. Dừng hẹn giờ cập nhật trước nếu đã bật. Nếu schema DB mới không tương thích, cần đối chiếu bản sao trước khi quay lại.
- Chạy `sh backup.sh /duong-dan-da-gan-o-sao-luu` với đường dẫn tuyệt đối tới volume được bảo vệ ngoài máy. Script tạo snapshot SQLite kể cả WAL, kiểm tra tính toàn vẹn và khóa ngoại, so SHA-256 sau khi chép. Không tự gửi DB ra ngoài. Nên chạy hằng ngày qua timer của máy chủ, giới hạn truy cập, theo dõi dung lượng và áp dụng lịch lưu riêng. Bản backup tự tạo trước update nằm cùng volume DB, chỉ hỗ trợ quay lại nhanh.
- Thử phục hồi trong DB mới bằng `docker compose exec -T -e TOPDOWNFLAG_DB=/app/data/restore-test.sqlite app node scripts/backup.mjs restore /app/data/snapshots/TEN_BAN_SAO.sqlite`. Công cụ từ chối ghi đè DB đã có. Kiểm tra lịch sử bằng môi trường thử riêng trước khi đổi đường dẫn DB của app. Không phục hồi chồng lên dữ liệu đang chạy.

### Quản lý cập nhật qua SSH

Chạy từng lệnh trên VPS bằng tài khoản quản trị.

| Việc cần làm | Lệnh |
|---|---|
| Xem lần kiểm tra tiếp theo | `systemctl list-timers topdownflag-update.timer --no-pager` |
| Xem kết quả các lần cập nhật | `journalctl -u topdownflag-update.service -n 40 --no-pager` |
| Kiểm tra bản mới ngay | `systemctl start topdownflag-update.service` |
| Tạm dừng lịch, để lượt đang chạy hoàn tất | `systemctl disable --now topdownflag-update.timer` |
| Bật lịch lại | `systemctl enable --now topdownflag-update.timer` |

Khi chuyển VPS, chuẩn bị ứng dụng đang chạy khỏe trong `/opt/topdownflag/deploy`, kiểm tra đúng repo công khai và mã cài đặt rồi chạy `python3 /opt/topdownflag/deploy/auto_update.py --install` một lần bằng root trên Ubuntu có systemd. Lệnh cài bản sao trong `/usr/local/libexec`, bật timer sau khi khởi động lại máy và chạy một lần ngay. Không cần cấp SSH cho GitHub. Giới hạn quyền ghi vào main cho thành viên đáng tin cậy vì mọi bản push vượt kiểm thử có thể lên máy chủ thật.

## 6. Kiểm thử và quyết định mở thử

Các con số sau đo trên máy phát triển. Chạy headless bằng Godot 4.7.2 và Node 26.14.0. Khung vật lý 60 Hz có 16,67 ms. P95 của một cửa sổ nghĩa là 95% số nhịp trong 600 nhịp đó hoàn thành trong thời gian này hoặc nhanh hơn.

| Kịch bản | Kết quả | P95 cao nhất trong các cửa sổ |
|---|---|---:|
| Hai phòng × 10 client, ba lượt 25 giây chơi mỗi trận | 6 kết quả, 60/60 lượt người nhận kết quả, 14.338/14.400 nhịp trong ngân sách | 10,40 ms |
| Hai phòng × (4 client và 6 bot), ba lượt 25 giây mỗi trận | 6 kết quả, 24/24 lượt người nhận kết quả, 14.370/14.400 nhịp trong ngân sách | 10,59 ms |
| Hai phòng × 10 client, bài thử 110 giây trước tối ưu cuối | 20/20 có dữ liệu chơi, 97,20% nhịp trong ngân sách | 16,87 ms |
| Cùng kịch bản 110 giây sau tối ưu cuối | 20/20 có dữ liệu chơi, 13.197/13.200 nhịp đạt, tương đương 99,98% | 6,14 ms |

Lượt 110 giây được chủ động dừng trước khi hết trận. P99 cao nhất sau tối ưu là 9,26 ms. Trong 22 cửa sổ cuối, thời gian trung bình cho tạo snapshot mỗi nhịp từ 0,63 còn 0,29 ms, đóng gói và gửi từ 1,53 còn 0,63 ms. RAM tĩnh Godot tối đa đo được khoảng 126 MB mỗi phòng, không tính đầy đủ bộ nhớ hệ điều hành. Các lần đo có tải nền khác nhau nên không quy toàn bộ chênh lệch cho một đoạn code. Không thấy tồn đọng trong hàng gửi theo mẫu của Godot. Các bài ngắn có cả thời gian khởi động và đếm ngược.

Lần đầu chạy 20 tiến trình client riêng đã chạm ngưỡng an toàn RAM dưới 900 MB. Các phép đo nhiều người dùng 20 WebSocket với SceneMultiplayer độc lập trong một tiến trình tạo tải. Server vẫn là hai tiến trình Godot thật. Client nhận dữ liệu, giải nén, di chuyển và thử bắn. Kết quả không tương đương 20 trình duyệt cùng render hoặc 20 người chơi thành thạo dùng đủ mọi kỹ năng.

Bài thử tăng tốc riêng có 36.000 nhịp mô phỏng tương đương 10 phút, 18.000 lần đồng bộ, 0 lỗi snapshot và không thấy node mồ côi ở các mẫu mỗi phút. P95 vật lý trong bài này 19,92 ms khi cùng xử lý thế giới gốc và bản sao. Bài này được thực hiện trước lần tối ưu đóng gói cuối. Cần phân biệt với thời gian thật trong các phòng độc lập.

### Chạy lại trên Windows

Cần Godot 4.7.2 standard bản console, template Web cùng phiên bản và Node. Bắt đầu từ thư mục gốc repo. Đặt GODOT_BIN tới file console trên máy. Chạy npm ci trong TopdownFlag-web nếu máy mới chưa có thư viện.

```powershell
$env:GODOT_BIN = 'D:\duong-dan\Godot_v4.7.2-stable_win64_console.exe'
& $env:GODOT_BIN --headless --path . --import
Set-Location TopdownFlag-web
npm.cmd run check
node scripts/check-godot.mjs
node scripts/probe-rejoin.mjs
node scripts/probe-room.mjs 20 110 10
node scripts/probe-series.mjs 3 10 720
node scripts/probe-series.mjs 3 4 720
node scripts/stress-web.mjs
```

- Chạy từng phép thử riêng. Script stress-web tạo bản xuất tạm, in URL localhost, mở bằng Chrome và giữ tab ở phía trước. Xem kết quả ở góc màn hình và trong console. 0 là cảnh nghỉ, 64 và 160 là số viên mô phỏng cùng lúc, -1 là đạn local tạo 120 viên/giây. Dừng bằng Ctrl+C. Thư mục tạm được in ở đầu log.
- Để mô phỏng 10 phút tăng tốc, từ gốc repo chạy `& $env:GODOT_BIN --headless --fixed-fps 60 --script res://tests/web_snapshot_regression.gd -- --soak`.
- Để tự dựng lại game và website, dừng server cũ đang dùng cùng thư mục build, rồi trong TopdownFlag-web chạy `.\scripts\play-local.ps1 -Godot $env:GODOT_BIN -Rebuild -Port 3012`. Lần tiếp theo có thể bỏ -Rebuild nếu source không đổi. Bản thử cổng 3013 được dựng tách khỏi thư mục phục vụ cũ, dùng DB thử riêng.
- Trên GitHub Actions có thể chọn Run workflow và bật soak để chạy ba lượt đủ đồng hồ mỗi cấu hình tải. Lần chạy thủ công không đẩy image mới. Kiểm tra cấu hình runner và số liệu trước khi kết luận. Đồng hồ thật chưa được kiểm chứng liên tục qua cả sáu lượt trên Linux.

### Điều kiện tiếp theo

Đã kiểm tra npm lint, 10 test Node, build Vite, import và xuất Web, bộ 43 tiến trình kiểm thử Godot ban đầu và các bài bổ sung cho dự đoán, tìm đường và gói dữ liệu khi tàng hình. Kiểm tra cú pháp YAML, PowerShell và shell không thay thế việc chạy Docker. Trước khi thuê dài hạn, chạy CI Linux từ đúng commit rồi thử trên máy có mạng riêng với 4–6 người, sau đó mới nâng lên 10 và 20. Theo dõi RTT, P95/P99, thời gian tick thực, số kết quả chờ, RAM, lưu lượng và trường hợp đổi tab hoặc mất Wi-Fi. Thử một lần nâng cấp giữa các trận và phục hồi từ bản sao ngoài máy. Chỉ mở rộng khi không mất kết quả và ít nhất 99% tick đúng hạn lâu dài.

[Dữ liệu đo theo từng cửa sổ 600 tick và từng lượt dựng hình](outpost-local-metrics.json) được giữ ở dạng JSON để so sánh khi đổi máy. Mã phòng, vé và dữ liệu tài khoản không nằm trong file này.
