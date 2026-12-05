# Tự đọc và chỉnh bản chơi thử TopdownFlag

Bấm **F5** để mở Outpost v4. Dùng **WASD**, ngắm bằng chuột, bắn bằng chuột trái, đổi pistol bằng **1/2** và nạp đạn bằng **R**. Đi sang phải từ chỗ bắt đầu để ra cổng trên và gặp dummy.

## 1. Cấu trúc project

| Thư mục | Bạn chỉnh ở đây khi muốn |
| --- | --- |
| [game/arena](../game/arena/) | Sửa map Outpost, tường, collider, vùng nước và các mốc gameplay. |
| [game/player](../game/player/) | Sửa thân nhân vật, di chuyển, hướng ngắm và hai slot súng. |
| [game/combat](../game/combat/) | Sửa hành vi chung của súng, projectile và va chạm, hoặc thay dữ liệu từng pistol trong `pistols/`. |
| [game/playtest](../game/playtest/) | Sửa scene F5, vị trí xuất phát và dummy, camera và HUD luyện tập. |
| [assets](../assets/) | Ảnh, nguồn tải về và concept. Các nhóm Raw / Gen / Chosen vẫn giữ cách tổ chức ban đầu. |
| [plan](./) | Tài liệu thiết kế. [Luật gameplay](game_rules_v1.md) mô tả hệ thống dự kiến. Bản chơi thử hiện có di chuyển, bắn và dummy. |

Cách đọc một tính năng trong Godot:

1. Mở **scene** (`.tscn`) để thấy cây node và các file được gắn vào.
2. Chọn node rồi xem **Inspector** để biết script nào đang chạy và giá trị nào đã được gán.
3. Mở **script** (`.gd`) để xem hành vi. Mở **Resource** (`.tres`) để xem dữ liệu dùng cho hành vi đó.

## 2. Map và scene F5

`project.godot` đặt [outpost_playtest.tscn](../game/playtest/outpost_playtest.tscn) làm Main Scene. Scene này lắp map, player, camera, dummy và HUD. [outpost_v4.tscn](../game/arena/outpost_v4.tscn) chứa riêng bản đồ. Mở scene map để sửa hình học. Mở scene playtest để dời nhân vật hoặc dummy.

| Nhóm node trong map | Ý nghĩa |
| --- | --- |
| `Artwork` | Tám `Sprite2D` ghép thành ảnh nền. Mỗi pixel gốc bằng 9 đơn vị world. Bạn thấy tường, thùng, vòng cờ và bóng trên nền vì chúng đã nằm trong ảnh. |
| `Walls`, `CoverCrates`, `Furniture`, `Bounds` | `StaticBody2D` và `CollisionShape2D` tạo vật cản trên layer **World**. Bạn có thể chọn từng shape trong tab 2D và chỉnh kích thước trong Inspector. |
| `River` | `CollisionPolygon2D` trên layer **Deep Water**. Pawn bị chặn. Đạn bay qua vì mask của súng chỉ xét **World** và **Actors**. |
| `Objectives`, `Crossings` | Mốc đội, `Area2D` vùng cờ/capture, điểm spawn và ba đường qua sông. Các Area objective đang tắt monitoring. Hiện chưa có script tính điểm hay đổi trạng thái cờ. |

Khi đổi chỗ một cái thùng trên ảnh nền, hãy đổi cả hình và collider của nó. Nếu thêm một vật cản mới muốn kéo đi độc lập, tạo một `StaticBody2D`, cho `Sprite2D` và `CollisionShape2D` làm con, đặt layer **World**. Bật **Debug → Visible Collision Shapes** trước khi F5 để so hình với vùng va chạm. Xem [hướng dẫn map](main_map_guide.md) để biết kích thước và đường dẫn ảnh.

## 3. Nhân vật di chuyển và ngắm

Mở [player.tscn](../game/player/player.tscn). Root là `CharacterBody2D`. `Collider` đi theo root. `Visual` chứa sprite thân `Body` và `GunSlots` chứa hai scene pistol. Thứ tự các con trong `GunSlots` tương ứng phím **1** và **2**.

[player.gd](../game/player/player.gd) chạy mỗi bước vật lý:

1. `Input.get_vector()` đọc bốn action đi lại trong **Project → Project Settings → Input Map**. Vector chéo được giới hạn độ dài 1 để đi chéo không nhanh hơn.
2. `velocity = move_direction * move_speed`. `move_and_slide()` đưa pawn đi và trượt dọc mặt va chạm. Tốc độ hiện là **180 đơn vị/giây**, chỉnh bằng **Move Speed** trên node Player.
3. `aim_at()` tính góc từ vị trí pawn tới chuột trong thế giới. Art gốc nhìn xuống trục **+Y**, nên dùng `direction.angle() - PI / 2.0`. Chỉ `Visual` quay, thân vật lý và camera giữ trục.
4. `equip()` giấu khẩu cũ, hiện khẩu mới và phát `equipped_gun_changed`. Khi vào scene, slot 1 được chọn. Khi bấm R hoặc chuột trái, player gọi phương thức của khẩu đang cầm. Giữ chuột để bắn liên tục chỉ áp dụng cho Resource bật **Automatic**.

`PreviewCamera` nằm trong instance Player của scene playtest. [playtest_camera.gd](../game/playtest/playtest_camera.gd) tính lại zoom khi viewport đổi kích thước. Giới hạn camera đặt trong Inspector của camera.

## 4. Súng, Resource và đạn

[gun.tscn](../game/combat/gun.tscn) là scene mẫu. `HeldArt` vẽ hình trên tay. `Muzzle` là marker đầu nòng. `ShotTimer` khóa lần bắn tiếp theo trong một khoảng ngắn. `ReloadTimer` đếm thời gian nạp. Hai scene tại [pistols](../game/combat/pistols/) kế thừa mẫu này và mỗi scene gắn một **GunDefinition**. Mẫu chung hiển thị pistol thường để mở trực tiếp trong editor.

| File / node | Dữ liệu và nhiệm vụ |
| --- | --- |
| [gun_definition.gd](../game/combat/gun_definition.gd) | Khai báo các trường `@export` cho loại Resource. Đây là kiểu dữ liệu dùng chung. |
| [standard_pistol.tres](../game/combat/pistols/standard_pistol.tres) và [energy_pistol.tres](../game/combat/pistols/energy_pistol.tres) | Chứa tên, tier và thông số thử, hình cầm, hình đạn, điểm gắn, scale và tham chiếu animation impact. Hai khẩu dùng ảnh gen của bản chơi thử. |
| [gun.gd](../game/combat/gun.gd) | Gắn hình của Resource vào scene, điều khiển bắn/nạp, giữ hai biến `magazine_ammo` và `reserve_ammo` riêng cho từng khẩu đang chạy. |
| [projectile.gd](../game/combat/projectile.gd) | Đạn chuẩn bay hữu hạn theo tốc độ và tầm của khẩu bắn. Kiểm tra đoạn chuyển động mỗi bước vật lý và xử lý khi chạm. |
| [surface_impact.tscn](../game/combat/surface_impact.tscn) và hai `*_impact.tres` | Scene hiệu ứng dùng chung. Mỗi Resource `SpriteFrames` tách PNG thành ba frame 24 × 24. Animation tên `impact`, tắt loop. |

### Vì sao trước đây mở scene thấy trống

- Scene súng cũ có root bị ẩn, và chỉ gán texture, offset khi script chạy trong game. Cửa sổ 2D còn đang ở zoom **9,2%**, nên một sprite 5–7 pixel chiều ngang cũng khó thấy. Giờ root mặc định hiện. `@tool` trên Gun và GunDefinition cho editor gọi phần cập nhật hình. Khi đổi **Held Texture**, **Held Top Left**, **Muzzle Offset** hoặc gán Definition khác, preview cập nhật. Nhánh editor chỉ cập nhật art. Khi cần phóng vào ảnh, chọn **HeldArt** trong Scene rồi nhấn **F** trong viewport 2D hoặc cuộn zoom quanh sprite.
- Dummy cũ vẽ bằng `_draw()` trong script runtime. Giờ hình mục tiêu là các `Polygon2D` dưới `TargetArt`; thanh máu là node `ProgressBar`. Mở scene sẽ thấy cả hai và có thể đổi màu, hình hoặc style. Projectile và surface impact mẫu cũng có ảnh minh họa trong 2D.

### Một lần bấm bắn diễn ra thế nào

1. Player gọi `Gun.try_fire(self)`. Gun kiểm tra ammo, thời gian nạp và nhịp bắn. Nó trừ một viên và phát tín hiệu `ammo_changed`.
2. Sau khi xác định hướng, Gun kiểm tra đoạn từ tâm pawn tới `Muzzle` để tránh đạn lọt qua bức tường đang đè lên đầu súng. Nếu có vật cản, xử lý hit tại đó. Nếu đường trống, nó instance `projectile.tscn` và gọi `launch()`. Projectile được đặt cạnh pawn trong scene playtest để có thể tự bay khi bạn quay người.
3. Mỗi bước vật lý, projectile raycast từ vị trí hiện tại tới điểm dự kiến tiếp theo. Ray bỏ qua collider của người bắn. Nếu collider có `apply_hit()`, script gọi với damage. Tại vị trí chạm, `AnimatedSprite2D` hiện hiệu ứng và tự xóa khi hết. Projectile tự xóa nếu va chạm hoặc hết tầm.
4. Nếu bấm R, Gun nạp tối đa số đạn còn thiếu trong băng hoặc số viên dự trữ còn lại, lấy số nhỏ hơn. Khi đổi súng đang nạp, lần nạp đó dừng. Ammo đã dùng được giữ trên từng khẩu.

Hàm `apply_hit()` hiện được tập trung để thử trên [training_dummy.gd](../game/playtest/training_dummy.gd). Dummy trừ máu, nháy màu khi trúng, phát `health_changed` và hồi đầy sau **1,25 giây** khi xuống 0. **Max Health** và **Reset Delay** chỉnh được ở Inspector.

### Tạo hoặc chỉnh một pistol

1. Bấm vào file **.tres** hiện có để xem các trường. Để làm một biến thể, nhân bản một `*_pistol.tres` từ FileSystem. Hoặc dùng **New Resource**, tìm **GunDefinition**, rồi **Save As** thành một `.tres` mới. Nếu tạo từ đầu, gán cả hình và animation cần dùng.
2. Trong Resource chỉnh **Combat**. Ví dụ chỉnh **Magazine Size** thành 10, chạy F5 để thấy băng mới khi khởi tạo. Trong nhóm **Art**, `held_top_left` là vị trí góc trên trái của PNG so với tâm sprite thân; `muzzle_offset` là đầu nòng trong cùng hệ tọa độ local. Tọa độ tính trước khi node `Visual` được phóng. Muốn khớp mặt tay, mở player và đối chiếu art trong 2D. PNG trên tay hướng **+Y**. PNG viên đạn hướng **+X**.
3. Tạo scene kế thừa `gun.tscn` bằng **Scene → New Inherited Scene**. Chọn root và kéo file Resource mới vào ô **Definition**. Mở scene riêng để xem ảnh. Giữ một Resource cho các khẩu dùng cùng cấu hình. Ammo hiện tại thuộc node Gun của từng khẩu.
4. Trong `player.tscn`, thay instance ở một trong hai vị trí dưới `Visual/GunSlots`, giữ đúng thứ tự slot. Chọn khẩu thứ hai và tắt mắt **Visible** trong Inspector nếu muốn xem riêng khẩu đầu ở editor. Khi F5, script chọn đúng khẩu theo slot.
5. Nếu tạo sheet impact khác, dùng **SpriteFrames** với animation tên `impact`. Thêm frame từ sprite sheet, chọn các ô, đặt tốc độ/thời lượng, tắt loop, lưu Resource rồi gán vào **Impact Frames**. Artist có thể thử nhanh bằng cách sửa tỷ lệ **Projectile Scale** và **Impact Scale** ngay trong GunDefinition.

Nguồn để đọc thêm về Inspector và cách Godot tải dữ liệu. [Tool script](https://docs.godotengine.org/en/stable/tutorials/plugins/running_code_in_the_editor.html) · [Resources](https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html)

## 5. HUD trên màn hình và thanh máu trong map

[playtest_hud.tscn](../game/playtest/playtest_hud.tscn) là scene HUD có thể mở riêng trong 2D. `CanvasLayer` để UI đứng yên khi camera di chuyển. `PanelContainer` neo góc dưới trái. `StyleBoxFlat` đặt nền mờ, viền, màu và góc bo. `MarginContainer` đặt khoảng đệm, `VBoxContainer` xếp ba Label theo chiều dọc. `Mouse Filter = Ignore` cho các panel trang trí truyền sự kiện chuột qua.

```text
HUD (CanvasLayer)
└─ Panel (PanelContainer)
   └─ Margin (MarginContainer)
      └─ Rows (VBoxContainer)
         ├─ Weapon       tên khẩu, ammo và trạng thái nạp
         ├─ Target       máu dummy
         └─ Controls     hướng dẫn phím tĩnh
```

[playtest_hud.gd](../game/playtest/playtest_hud.gd) nhận tham chiếu **Player** và **Dummy** từ Inspector của instance HUD trong scene playtest. Khi player đổi súng, HUD ngừng nghe khẩu cũ và nghe `ammo_changed` từ khẩu mới. Khi dummy mất máu hoặc hồi, tín hiệu `health_changed` đổi dòng Target. Nếu muốn thêm Label, đặt nó dưới Rows và cập nhật từ tín hiệu liên quan. Chỉnh đệm, cỡ chữ và độ giãn trong Container và Theme Overrides. [Godot về Container](https://docs.godotengine.org/en/stable/tutorials/ui/gui_containers.html)

Thanh HP ngay trên dummy nằm trong scene dummy, đi theo tọa độ map. Nó cập nhật giá trị ProgressBar khi máu thay đổi. Đây là phần hình trong thế giới, còn HUD góc màn hình là UI riêng.

## Bài tập để tự kiểm tra

- Trong pistol thường, thử Magazine Size = 10. F5, bắn, nạp, đổi sang khẩu 2 rồi đổi lại. Dòng HUD sẽ theo từng băng và số viên dự trữ riêng.
- Trong scene dummy, đổi **Max Health** thành 150. So thanh máu trên mục tiêu với dòng Target sau mỗi phát.
- Trong HUD, tăng `Rows → Theme Overrides → Constants → Separation`. Mở F5 và đổi kích thước cửa sổ để thấy neo dưới trái hoạt động.
- Trong Outpost, chọn một collider hoặc thêm một box mới và bật Visible Collision Shapes. Thử đi và bắn vào nó, sau đó hoàn tác thay đổi dùng để luyện.
