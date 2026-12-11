# Chạy và chỉnh demo TopdownFlag

Mở project bằng Godot 4.7.2 rồi bấm **F5**. Demo bắt đầu sau 10 giây. Bạn ở đội xanh, bot ở đội đỏ. Các điểm đồ thử nằm gần cổng bắc của hai căn cứ. Bot đi theo các tuyến đã kiểm tra va chạm, tìm cờ khi rảnh và giao tranh khi nhìn thấy đối thủ.

## Điều khiển

| Thao tác | Phím |
|---|---|
| Di chuyển và ngắm | WASD và chuột |
| Chọn hai ô súng, dao, thẻ, grenade | 1, 2, 3, 4, 5 |
| Dùng món ở ô đã chọn | Chuột trái |
| Nạp đạn | R |
| Nhặt đồ vào ô tương ứng còn chỗ, hoặc nhặt cờ | F |
| Nộp cờ địch trong vòng nộp của đội mình | Đứng yên và giữ F 5 giây |
| Thả cờ đang mang | G |
| Mở hoặc đóng vòng chọn thẻ hay grenade | Chuột phải ở ô 4 hoặc 5 |
| Chọn món trong vòng | Chuột trái |
| Thả một chồng hoặc đúng một món | Kéo ra ngoài vòng, giữ Shift nếu chỉ thả một món |
| Xem tỉ số, thời gian và mục tiêu | Tab |
| Đóng vòng chọn hoặc mở menu | Esc |

## Căn vũ khí vào tay

1. Mở `game/player/poses/pose_preview.tscn`. Chọn root rồi kéo `hero.tres` hoặc `terrorist.tres` vào **Character**. Kéo resource súng vào **Weapon**. **F6** chạy cảnh này.
2. Đặt **Gun Type** trong resource súng. Cả hai nhân vật lấy đúng mẫu của loại đã chọn. Dấu xanh lá là tay nắm, xanh dương là tay đỡ và cam là đầu nòng.
3. Chọn tỷ lệ bằng **Held Texture Scale**. Ví dụ ảnh rifle cao 80 pixel với scale `0.275` chiếm 22 pixel trong hệ tọa độ pose. **Grip In Texture** là vị trí nắm tính từ góc trên trái file PNG. Đổi scale xung quanh điểm nắm sẽ giữ cổ tay tại chỗ.
4. Chỉnh **Grip Offset** nếu riêng khẩu đó cần dịch nhẹ. Chỉnh **Muzzle In Texture** đến chính giữa đầu nòng. Ảnh súng nhìn xuống khi ở góc 0. Khi nhân vật xoay, sprite và marker đầu nòng xoay cùng nhau.
5. **Projectile Scale** và **Impact Scale** chỉnh riêng art của đạn và hiệu ứng. Muốn sửa dáng chung của một phe, sửa phần tử tương ứng trong **Gun Poses** của bộ pose. Lớp **Front Hand** được vẽ phía trước vũ khí.

## Đặt loot và chỉnh món

- Mở `game/playtest/outpost_minimal_playtest.tscn`. Nhấp phải **LootSpawns → Open in Editor** để mở scene loot. Kéo `game/weapons/pickups/item_drop_location.tscn` vào cây, dùng công cụ **Move** đặt tâm marker trên ô đất trống, rồi kéo resource món vào **Item Definition**. Bật **Show Preview** để thấy icon và màu trong editor.
- **Drop Rank** điều khiển nền và viền của món. **Tier** của súng và **Rarity Stars** của thẻ điều khiển dữ liệu riêng. Mỗi marker có hai mốc cooldown trong Inspector. Chọn cùng hai giá trị nếu muốn điểm đó luôn sinh lại sau đúng từng ấy giây.
- Nhặt đồ bằng F từ bất kỳ ô nào. Súng ưu tiên ô 1 rồi ô 2 còn trống. Khi cả hai ô súng đầy, chọn ô 1 hoặc 2 để đổi khẩu ở ô đó. Dao vào ô 3 và thay dao cũ nếu đã có. Thẻ và grenade tự vào hộp tương ứng, stack còn chỗ được xếp trước ô trống. Món đầu tiên trong hộp trở thành lựa chọn mặc định. Ô đang trang bị giữ nguyên sau khi nhặt.
- Nhân đôi một resource bằng **Save As**, sửa thông số và gán vào điểm loot. Súng chỉnh damage, nhịp bắn, đạn, spread và art. Dao chỉnh tầm, bề rộng và thời điểm đâm. Frag chỉnh fuse, số mảnh, tầm bay và trail. Smoke chỉnh bán kính, tầm nhìn trong khói và thời lượng.
- Với `explosion_card_t1.tres`, bật ô 4 rồi bấm một điểm trong tầm. Vòng báo dựa trên **Radius × Hitbox Scale**. **Effect Scale** chỉ phóng hình nổ. Bộ `SpriteFrames` dùng animation một lần tên `explode`.
- Demo dùng sprite frag, smoke và thẻ viền hổ phách. Muốn đổi mẫu trong `assets/Gen assets/CTF Demo Equipment`, chép file đã chọn vào `Chosen assets`, gán **Inventory Icon**, **Held Texture** và **Thrown Texture**, rồi đưa **Art Tint** về trắng. Với thẻ, gán **Inventory Icon** của resource Thẻ Nổ.

## Các phần phối hợp ra sao

`DemoMatch` quản lý vòng đời trận, cờ, điểm, phase và hồi sinh. `DemoPawn` chạy cùng hành động cho người và bot. Resource định nghĩa thông số, còn pawn và món trên đất giữ đạn và số lượng đang chơi. Khi đổi súng, chính instance cũ chuyển từ tay xuống đất. `DemoCombat` nhận hành động trúng đích và áp dụng luật damage chung. HUD đọc trạng thái của trận để vẽ điểm, minimap, tiến độ nộp cờ và loadout.

## Xuất Web local

Dùng **Godot 4.7.2 Standard**, cài Web export templates cùng phiên bản và chọn preset **Web Demo**. Xuất ra một thư mục riêng thành `index.html`, rồi chạy qua máy chủ HTTP local của Godot hoặc một static server. Bản demo để **Thread Support** tắt và dùng Compatibility. Trình duyệt cần WebGL 2.0. Bản đang triển khai dùng cùng luật trận local với desktop.
