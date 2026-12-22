# Outpost · Chuỗi hạ địch và giao diện trận đấu

**Đã đưa vào trận Outpost local.** Nhấn F5 hoặc mở bản Web rồi chọn Play. Bạn có hai đồng đội máy và đối đầu với năm bot đỏ. [Mẫu tương tác](./xem-thu-huy-hieu.html) vẫn dùng số liệu mô phỏng để xem từng nhịp. Bản game có thêm âm thanh và tự ẩn huy hiệu.

**Cách xem mẫu HTML trong một phút**

1. Bắt đầu ở 4/5 nấc, 4 mạng trong lần sống này và 14 mạng cả trận. Xem lửa chạy quanh cả thanh, kể cả viền ô trống.
2. Bật **Chậm 0,5×** rồi nhấn **+1 hạ gục**. Xem hai cánh ghép vào lõi, chữ E xuất hiện và góc trái hiện đồng thời PENTA KILL và GODLIKE. **Xem lại** phát lại hiệu ứng và thông báo mà vẫn giữ các bộ đếm.
3. Nhấn **E** hoặc bấm chữ E sáng. Quan sát thanh rút dần. Thử nhấn **+1 hạ gục** khi thanh đang rút. Kết quả mong đợi là 6 mạng trong lần sống, 16 mạng cả trận và 1/5 nấc mới. Mẫu báo hạng của một món nhận được ở ngoài khung HUD.
4. Dùng **Thử thông báo** để chọn người chơi và thành tựu bất kỳ. **Hồi sinh** xóa chuỗi và năng lượng của bạn, giữ tổng trận. **Trận mới** xóa tất cả bộ đếm và thông báo.

## 1. Xem nhanh khi đang giao tranh

Giữ feed ba dòng ở góc trái để cả đội theo dõi trận. Người vừa lập công thấy thêm hai dòng ở phần dưới tâm màn hình. Đặt tâm huy hiệu khoảng 66% chiều cao, chừa khoảng an toàn trước thanh trang bị. Tên và ngắm bắn luôn ở ngoài vùng chữ.

| Dòng | Nội dung và cách đếm | Tạo hình |
|---|---|---|
| Trên | Số mạng hạ trong **một lần sống**. Hạ hai mục tiêu cách xa nhau vẫn là DOUBLE KILL. Reset lúc chết. | Sọ thép ở tâm, cánh mở dần, chữ nghiêng đậm, có số thực kể cả sau mốc 5. |
| Dưới | **Tổng cả trận**. Dòng nhỏ xuất hiện cùng mỗi lần hạ, qua đời vẫn giữ. | Thẻ kim loại phẳng, hai đầu vát, số đặt riêng. Chỉ quét sáng mạnh khi đổi danh hiệu. |

| Hạ trong lần sống | Nhãn trên | Hiệu ứng và thanh trên loadout |
|---|---|---|
| 1 | HẠ GỤC | Bạc xanh, sọ sáng mắt, một nấc lóe trong 120 ms. |
| 2 | DOUBLE KILL | Lam, mở một cặp cánh thép. Nấc hai sáng từ trái sang phải. |
| 3 | TRIPLE KILL | Tím, thêm cánh thứ hai, một vệt sáng quét chéo qua trán. |
| 4 | QUAD KILL | Cam, cánh ba lớp. Ở 4/5 nấc, lửa cam ôm trọn viền thanh, ô thứ năm còn lõi tối. |
| 5+ | PENTA KILL ở 5, DOMINATING ×N từ 6 | Đỏ, viền vàng nóng, cánh đủ rộng. Khi đầy thanh, lửa sáng mạnh hơn trên cả năm nấc. Cỡ huy hiệu, số hạt và âm lượng dừng tăng tại 5. |

Dòng dưới đề xuất **1–4 HẠ GỤC · 5–9 RAMPAGE · 10–14 UNSTOPPABLE · 15–19 GODLIKE · 20+ LEGENDARY**. Chẳng hạn lần sống này hạ 3, tổng trận 16 thì hai dòng là **TRIPLE KILL** và **GODLIKE · 16 HẠ GỤC**. Các mốc nằm ở [kill_medal.gd](../game/ui/kill_medal.gd) và [match_events.gd](../game/ui/match_events.gd).

### Nhịp ghép huy hiệu

- Trong 136 ms đầu, lõi sọ thép hiện ở giữa. Từ DOUBLE KILL, các cặp cánh trôi nhẹ ở hai bên, hơi nghiêng rồi tăng tốc lao vào lõi. Từng cặp khóa vào khớp cách nhau 27 ms. Cặp cuối chạm ở 330–411 ms tùy cấp. Cấp 5 có thêm vương miện.
- Ngay lúc chạm, hai khớp lóe sáng, huy hiệu nén nhẹ rồi bật lại trong 210 ms. Sau 49 ms, một tia sáng hình sao lóe trên trán, kèm vòng sáng và hạt văng. Chỉ huy hiệu rung, khung nhìn đứng yên. Mẫu thể hiện nhịp “ting” bằng ánh sáng. Trong game có âm ngân ngắn khi huy hiệu khóa vào tâm.
- Mẫu giữ huy hiệu trên màn hình để soi chi tiết. Trong trận giữ tới giây 1,35 rồi mờ dần trong 180 ms. Mạng mới thay nội dung ở cùng vị trí. Nếu trùng thời điểm ghi điểm thì ưu tiên cờ, sau đó phát bản tổng kết mới nhất. Chế độ **Giảm chuyển động** giữ màu và hình tĩnh, tắt lắc, chớp và chuyển động lửa.

### Thành tựu ở góc trái

Cả hai đội nhìn thấy thành tựu của từng người chơi. Tên giữ màu đội. Thẻ có viền đỏ vát góc, trượt vào trong 245 ms và có ánh kim quét ngang. Biểu tượng riêng giúp phân biệt với dòng hạ địch thường. Đề xuất bốn cấp trang trí như sau.

| Cấp | Trong một lần sống | Tổng cả trận | Trang trí |
|---|---|---|---|
| 1 | 3 · TRIPLE KILL | 5 · RAMPAGE | Sọ thép, viền đỏ mảnh, một vạch |
| 2 | 4 · QUAD KILL | 10 · UNSTOPPABLE | Thêm đôi cánh và gờ sáng, hai vạch |
| 3 | 5 · PENTA KILL | 15 · GODLIKE | Cánh hai tầng, viền đỏ ánh vàng, ba vạch |
| 4 | 7 · DOMINATING | 20 · LEGENDARY | Vương miện, bốn vạch vàng, viền kép và ánh kim lặp |

Chỉ đưa lên bảng khi vừa chạm mốc. Ví dụ, dòng cá nhân chuyển sang DOMINATING ×6 từ mạng thứ 6, tới mạng thứ 7 mới báo cho cả trận. Nếu chạm hai mốc cùng lúc thì hiện cả hai. Đặt dòng mới nhất ở trên, tối đa ba dòng. Mỗi thẻ tồn tại 5,5 giây gồm 380 ms mờ dần lúc cuối. Game dùng mã sự kiện và lần sống để tránh báo trùng khi nhận lại dữ liệu.

**Tham khảo.** [Hệ huy chương Halo Infinite](https://www.halopedia.org/List_of_Halo_Infinite_medals) tách hạ nhanh và hạ liên tiếp trong một lần sống. Ở Outpost, nhãn DOUBLE và TRIPLE sẽ đếm theo lần sống theo yêu cầu. [Các đời huy chương Extermination](https://www.halopedia.org/Extermination) gợi ý cách dùng sọ, kim loại và màu nóng để đọc cấp độ từ xa. [Kill Banners trong VALORANT](https://wiki.playvalorant.com/en-us/Kill_Banners) gợi ý ghép hình với âm báo ở nửa dưới màn hình. Biểu tượng trong bản xem thử được dựng riêng cho Outpost.

## 2. Luật thưởng E

- [DemoMatch](../game/playtest/demo_match.gd) xác nhận mạng hạ được. [MatchEvents](../game/ui/match_events.gd) phân biệt chuỗi trong lần sống và tổng trận. Không có giới hạn thời gian giữa hai lần hạ.
- Biến riêng `reward_charge` từ 0 đến 5. Mỗi hạ gục địch hợp lệ cộng 1. Đủ 5 thì giữ nguyên đến khi nhận hoặc chết. Hạ sau khi chết bằng mảnh frag của lần sống cũ chỉ cộng tổng. Tự hạ, dummy, đồng đội và boss không tích thanh.
- Tách màu huy hiệu theo chuỗi khỏi màu thanh theo năng lượng. Ở 1–3 nấc, thanh chuyển bạc xanh → lam → tím. Ở 4, lửa pixel chạy dọc hai cạnh, vòng qua cả hai đầu và phủ phần đã tích. Ở 5, tăng sáng vàng trắng trong lõi và đỏ cam ở rìa. Giữ lửa sát thanh để tránh che nhân vật. Không có dòng hướng dẫn trên thanh. Chỉ khi đầy mới hiện **E** rực lửa nhấp nháy sát bên phải. Nếu đổi phím, ký tự lấy từ phím đã gán. **G** vẫn dùng để thả cờ.
- Khi nhận thành công, khóa lần nhận đó, trừ ngay 5 nấc trong dữ liệu, ẩn E và rút phần sáng từ phải sang trái trong **0,72 giây**, tăng tốc ở giữa và chậm dần ở cuối. Giữ chuỗi và tổng mạng. Mạng hạ được trong lúc đang rút vẫn cộng vào lượt mới, sau đó thanh lấp lại trong 0,24 giây. Nếu chết, hủy hoạt ảnh và xóa chuỗi cùng số nấc, giữ tổng trận. Không cho nhấn lặp trong lúc chờ xác nhận.
- **E tạo đúng một vật phẩm mỗi lần dùng.** Xác suất 60% Drop Rank 4 và 40% Drop Rank 5. Lấy từ [catalog đã chọn](../game/weapons/pickups/outpost_catalog.tres). Dùng chung cho mọi loại đồ, độc lập với tier súng. Phần thưởng Gorilla giữ nguyên một R4 và một R5.
- Cần còn sống, đang chơi, đóng menu và vòng chọn. Điểm rơi nằm cạnh người chơi, tránh tường, băng, nước và điểm có đồ. Không tìm được chỗ trống hoặc thiếu kho thưởng thì giữ năng lượng. Đồ xuất hiện có vệt sáng theo rank, tồn tại 180 giây, ai cũng nhặt được bằng phím tương tác. Không chiếm điểm sinh đồ ngẫu nhiên.
- Trận local xử lý việc nhận thưởng. Bản online sau này cần để server xác nhận số nấc và mã lần sống, từ chối yêu cầu lặp và chỉ tạo một drop.

## 3. Bảng điểm và cài đặt

| Thao tác mặc định | Kết quả |
|---|---|
| Tab | Xem đội, điểm, cờ, giờ, K, D, chuỗi, hồi sinh và người mang cờ. Trận đấu liệt kê sáu diễn biến gần nhất. Mục tiêu hiển thị hướng dẫn theo tình huống. Tab hoặc Esc đóng bảng. |
| Esc → Âm thanh | Chỉnh âm lượng tổng, hiệu ứng và UI. Nghe thử tiếng huy hiệu. |
| Esc → Hiển thị | Chọn toàn màn hình, giảm chuyển động. Trình duyệt có thể yêu cầu thao tác trực tiếp cho toàn màn hình. |
| Esc → HUD | Chỉnh độ hiển thị của 13 nhóm. Giá trị cao giúp chữ và nền rõ hơn. |
| Esc → Điều khiển | Bấm ô chính hoặc phụ rồi nhập phím. Khi trùng có thể đổi chỗ hoặc hủy. Delete bỏ phím phụ, Esc thoát chế độ gán. I dành cho công cụ debug. |
| Esc → Hướng dẫn | Xem phím đã áp dụng, thao tác chuột, vòng chọn, ném và nộp cờ. |

Chọn **Áp dụng** để lưu vào `user://settings.cfg`. **Hủy** khôi phục bản đã lưu. **Mặc định** nạp cấu hình gốc để xem trước, cần bấm **Áp dụng** để lưu. [Mã cài đặt](../game/ui/match_preferences.gd) dùng [bảng phím](../game/ui/bindings.gd). Web lưu riêng theo trang và trình duyệt. Tab vẫn để trận chạy. Menu Esc tạm dừng trận local.

## 4. Hồi sinh, đội hình và hiệu ứng

- [Bảng hồi sinh](../game/ui/respawn_panel.gd) giữ một mẹo trong suốt lần chờ. Có 20 mẹo ngắn và tránh lặp liên tiếp. Thời gian lấy từ Respawn Seconds trong [scene chính](../game/playtest/outpost_minimal_playtest.tscn).
- BlueBot và BlueBot2 dùng cùng luật với năm bot đỏ. Tên dưới nhân vật chỉ hiện cho đồng đội đang sống và còn nhìn thấy. Các bot chọn địch nhìn thấy gần nhất, tối đa hai bot mỗi đội đi săn boss.
- Hai grenade mới là PNG 20 × 20. Resource [frag](../game/weapons/shared/frag_t1.tres) và [smoke](../game/weapons/shared/smoke_t1.tres) dùng chung hình giữa ô đồ, tay, khi bay và trên đất. Bản gốc được giữ riêng.
- [Tường băng](../game/weapons/effects/ice_wall.gd) kết tinh từ giữa ra hai phía, có mặt sáng, đáy tối, mảnh băng và tiếng kết tinh. Vùng va chạm vẫn do [thẻ băng](../game/weapons/shared/ice_wall_card_t2.tres) quy định.
- [Kiểm tra hồi quy](../tests/outpost_rewards_regression.gd) bao gồm hạ địch, điểm thưởng, phím tắt, đồng đội và hồi sinh.
