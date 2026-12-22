# Outpost · Thử trận, HUD, trang bị và Gorilla

Mục đích của menu **I** là dựng lại một tình huống trong vài giây. Bạn có thể thử vũ khí trên đảo boss hoặc xem cảnh báo cuối trận mà vẫn giữ nguyên các file cấu hình.

## Chỉnh trực tiếp trong scene chính

Mở [outpost_minimal_playtest.tscn](../game/playtest/outpost_minimal_playtest.tscn) ở tab 2D. Đây là scene chạy bằng F5, có cả nền Outpost, nhân vật, loot và HUD. Chọn nhánh **RandomLoot** trong cây Scene. **Area1Blue** có 15 điểm, **Area2** có 12, **Area1Red** có 12. Chọn một điểm, bấm **F** trong editor để đưa khung nhìn đến đó, dùng **W** kéo đi, **Ctrl+D** nhân bản hoặc **Delete** xóa. Lưu scene bằng **Ctrl+S**.

- Mở **Show Preview** trên marker để xem vòng A1 xanh/đỏ hoặc A2 vàng ngay trên map. Nếu khó bấm trúng khi thu nhỏ, chọn tên điểm trong cây Scene. Có thể sửa **Transform → Position** để nhập tọa độ chính xác.
- Khi dời qua vùng khác, chỉnh cả **Loot Area** để dùng đúng bảng. Đổi nhóm trong cây chỉ giúp sắp xếp. Ví dụ từ Mid5 bên xanh kéo sang giữa, chọn **Center**. Chọn node gốc và dùng **Loot Mode** Playtest hoặc Strict để thử random. Fixed dùng bộ có sẵn ở LootSpawns. Các điểm trong scene random_loot cũ đã được đưa vào scene chính một lần, không đồng bộ ngược.
- **H** bật/tắt minimap và mục tiêu ở góc phải. **M** mở/đóng bản đồ lớn. Mở M sẽ tạm ẩn hai ô góc phải, đóng M sẽ trả về trạng thái H gần nhất. Có thể vừa xem bản đồ vừa ngắm, chạy, bắn và dùng vật phẩm. Bản đồ lớn hiển thị địch khi bị lộ, cờ vẫn được đánh dấu riêng. Mở Tab hoặc Esc thì bản đồ lớn đóng.
- **4** chọn thẻ, chuột phải mở wheel, chọn Tường băng. **Lăn lên/xuống** đổi góc trước khi bấm chuột trái. Khi bắt đầu niệm, hướng và tâm đã chốt. Chỉnh **Rotation Step Degrees** trên [ice_wall_card_t2.tres](../game/weapons/shared/ice_wall_card_t2.tres). Đổi **Rectangle Size** hoặc **Hitbox Scale** để chỉnh vùng thực, **Wall Duration** để chỉnh thời gian tồn tại. Viền đỏ báo vị trí không hợp lệ.

### Độ trong suốt

Chọn chính node **HUD** ở cấp ngoài cùng trong scene F5. Trong Inspector, mở **HUD Opacity** hoặc lọc thuộc tính bằng từ `opacity`. Chỉnh trong scene **Local**, lưu và chạy lại F5. Giá trị 1 là giữ nguyên độ đậm thiết kế, 0,5 là giảm một nửa, 0 là ẩn hình. Các thanh này nhân lên cả chữ, icon và nền trong từng cụm. Chúng không tắt nhận phím. Dùng H/M nếu chỉ muốn tắt tạm bản đồ.

| Thông số | Mặc định | Thành phần |
|---|---:|---|
| Minimap | 0,92 | Bản đồ nhỏ và các dấu trên đó |
| Objectives | 0,95 | Mục tiêu, cảnh báo cờ |
| Full Map | 0,72 | Toàn bản đồ mở bằng M |
| Score Flags | 1 | Khuôn cờ, chữ đội và hướng cờ |
| Health Ammo Clock | 1 | HP, đạn, đồng hồ, tier, boss, tiến trình ném |
| Notifications | 1 | Feed diễn biến và huy hiệu giữa màn hình |
| Loadout | 1 | Các ô và tên món đang dùng |
| Wheel | 1 | Vòng thẻ và vòng grenade, kể cả khi kéo |
| Interactions | 1 | Lời nhắc F/G và tiến độ nộp cờ |
| Spell Preview | 1 | Tầm đặt, hình ngắm và gợi ý dùng thẻ |
| Reload | 1 | Vòng nạp đạn và số giây |
| Countdown | 1 | Đếm ngược đầu trận |
| Menus | 1 | Tab, Esc, hồi sinh, sảnh và kết quả. Giới hạn dưới 0,25 để còn thấy cách quay lại |

Muốn mờ riêng **nền** mà vẫn đọc rõ chữ, giữ hệ số cụm bằng 1 và chỉnh kênh Alpha của nền gốc. Ví dụ [hud_style.gd](../game/ui/hud_style.gd) → `fill()` dùng 0,83 cho ô đang chọn và 0,71 cho ô thường. [item_wheel.gd](../game/ui/item_wheel.gd) → `Color(Style.INK, 0.96)` là nền tâm vòng. [field_hud.gd](../game/ui/field_hud.gd) → `DARK` dùng hai số hex cuối cho alpha. [match_events.gd](../game/ui/match_events.gd) → `0.81 * opacity` là nền dòng thông báo. Giữ phần nhân với opacity để hiệu ứng mờ vẫn chạy. Các hệ số tổng nằm trong [demo_hud.gd](../game/ui/demo_hud.gd). Khói và cảnh báo đòn đánh trên chiến trường vẫn theo cơ chế game.

[Bản đề xuất tiếp theo và huy hiệu tương tác](de-xuat-hud-outpost.md) mô tả những phần chờ duyệt, gồm phím E nhận thưởng.

## Vào trận nhanh

1. Chạy **F5** trong Godot hoặc nhấn **Play** trên Web Debug. Nhấn **I** trong trận hoặc lúc chờ hồi sinh. Trận local tạm dừng khi menu mở. Nếu đang đếm ngược, bấm **Bắt đầu ngay**.
2. Thử **Bất tử → Đóng băng bot → Đảo boss → Gọi lại Gorilla → Boss 60%**. Chọn súng ở cột bên phải. Nhấn **I** hoặc **Esc** để tiếp tục. Đổi sang **Boss 30%** để xem nhịp bắn nhanh.
3. Muốn thử cờ, bấm **Cờ đỏ**, đóng menu, nhấn **F**. Mở lại menu rồi bấm vào vòng xanh trong căn cứ bên trái. Đóng menu và giữ **F** 5 giây khi đứng yên trong vòng. Dùng **G** để thả cờ hoặc **Trả hai cờ** để đưa cả hai về bia.
4. Bấm **00:10** để thử hiệu ứng đếm ngược cuối trận. Ô nhập số và các nút đặt **thời gian còn lại**, tính bằng giây. Thời gian đã trôi qua cũng quyết định phase giữa bản đồ.

### Các công cụ trong menu

| Nhóm | Cách dùng |
|---|---|
| Dịch chuyển | Nhấn vào bản đồ hoặc một trong năm lối tắt. Vòng trắng là bạn. Chấm màu nhỏ là loot. Nếu vị trí bị chặn, game tìm chỗ trống gần đó hoặc báo không thể đến. Dịch chuyển hủy tiến độ nộp cờ. |
| Trang bị | Lọc theo loại. Súng thay trực tiếp ô 1 hoặc 2 đã chọn, khẩu cũ ở ô đó bị bỏ trong trận thử. Thẻ và grenade thêm từng món theo giới hạn stack. Tên và mã R1–R5 dùng màu Drop Rank. |
| Sinh tồn | **Hồi HP** cũng hồi sinh ngay nếu đã chết. **Đầy đạn** nạp cả băng và dự phòng. **Đóng băng bot** vẫn cho phép thử boss. **Xóa hiệu ứng khói** dọn các đám khói đang có. |
| Loot | Đặt riêng Xanh, Đỏ và Giữa. Đổi tier tác động lần sinh tiếp theo. **Roll lại** thay ngay toàn bộ đồ tự nhiên, kể cả điểm còn cooldown. Đồ của người chơi và boss vẫn giữ nguyên. Chọn **Giữa · Tự động** để quay lại mốc điểm và thời gian. |
| Gorilla | **Gọi lại Gorilla** đặt một boss mới đầy máu ở đảo. Boss bị thay bằng công cụ này không rơi thưởng. Hạ boss trong trận mới có thưởng và đồng hồ hồi sinh. |

Menu chỉ bật khi khởi tạo trận Debug offline. Chơi lại sẽ đặt lại các tùy chỉnh. [Bắt phím I](../game/ui/demo_hud.gd) · [Nút và thao tác](../game/dev/dev_menu.gd) · [Bản đồ tương tác](../game/dev/dev_map.gd)

## Chỉnh loot trong Godot

Trên node gốc [OutpostMinimalPlaytest](../game/playtest/outpost_minimal_playtest.tscn), tìm **Loot Mode**.

- **Playtest** là mặc định. Game roll rank trước, sau đó phân bổ lại trọng số cho các loại có món ở rank vừa chọn. Vì hiện chỉ có súng từ R2 trở lên, các rank đó sẽ ra súng.
- **Strict** dùng đúng tỉ lệ súng 40%, thẻ 30%, grenade 20%, melee 10% rồi mới roll rank. Nếu thiếu một loại ở rank đó, game hiện nhãn như `Card-R3` và liệt kê các ô thiếu trong Output. Dùng để kiểm tra dữ liệu.
- **Fixed** dùng [các điểm đặt sẵn](../game/playtest/demo_loot.tscn). Gán một file `.tres` vào **Item Definition** cho từng điểm. Những món này chỉ sinh lại sau khi nhặt.

Mở [outpost_minimal_playtest.tscn](../game/playtest/outpost_minimal_playtest.tscn) và mở **RandomLoot** để chỉnh trực tiếp trên bản đồ. Hiện có 39 điểm chia vào Area1Blue, Area2 và Area1Red. Scene random_loot.tscn cũ không còn điều khiển trận đấu. Chọn một marker rồi **Ctrl+D**, di chuyển bằng **W** và đặt **Loot Area** thành Blue, Center hoặc Red. Thuộc tính này quyết định bảng roll ngay cả khi marker đã được kéo sang khu khác. Đặt trên nền đi được, tránh trùng tường và nước. **Cooldown Min / Max** mặc định là 10–25 giây sau khi nhặt hết. **Reroll Seconds** là 60 giây nếu không ai nhặt. Đồ người chơi thả tồn tại 180 giây.

Bổ sung mỗi resource mới đúng một lần vào **Items** trong [outpost_catalog.tres](../game/weapons/pickups/outpost_catalog.tres). Chỉnh **Drop Rank** và **Loot Weight** trên món đó. Menu I đọc cùng danh sách. Tier của súng và số sao của thẻ được cấu hình riêng. Màu rank từ 1 đến 5 lần lượt là xanh lá, xanh dương, tím, vàng, đỏ.

| Khu | Điều kiện đạt mốc | R1 | R2 | R3 | R4 | R5 |
|---|---|---:|---:|---:|---:|---:|
| 0a | Đội chưa để lọt cờ | 70 | 30 | 0 | 0 | 0 |
| 1a | Để lọt 1 cờ | 30 | 70 | 0 | 0 | 0 |
| 2a | Để lọt 2 cờ | 30 | 50 | 20 | 0 | 0 |
| 3a | Để lọt 3 cờ | 0 | 60 | 30 | 10 | 0 |
| 4a | Để lọt 4 cờ | 0 | 20 | 60 | 20 | 0 |
| 0b | Bắt đầu | 0 | 50 | 50 | 0 | 0 |
| 1b | Cả hai đạt 1 hoặc một đội đạt 2 hoặc đã qua 2 phút | 0 | 20 | 50 | 30 | 0 |
| 2b | Cả hai đạt 2 hoặc một đội đạt 3 hoặc đã qua 5 phút | 0 | 0 | 45 | 45 | 10 |
| 3b | Cả hai đạt 3 hoặc một đội đạt 4 hoặc đã qua 8 phút | 0 | 0 | 0 | 70 | 30 |

Các ô số là %. Bảng [loot_table.gd](../game/weapons/pickups/loot_table.gd) lưu trọng số. [demo_match.gd](../game/playtest/demo_match.gd) chọn mốc cao nhất đủ điều kiện. HUD hiện **LOOT 1–5** tương ứng với **0a–4a** của đội bạn. Tier súng lúc hồi sinh theo 5 mốc là **1, 1, 2, 3, 4**.

Kho chính dùng 35 món khác nhau đã chọn trong `game/playtest/demo_loot.tscn` gồm 13 pistol, 7 rifle, 6 sniper, 3 SMG, ba thẻ, hai grenade và một dao. Mỗi món chỉ có một mục trong `game/weapons/pickups/outpost_catalog.tres`, dù được đặt ở cả hai căn cứ. Người chơi và bot cùng 200 HP. Súng hồi sinh theo phase lần lượt là Standard, Navy Copper, Dark Steel, Forest Green và Heavy Graphite. Strict còn thiếu thẻ ở các rank 3–5, grenade và melee ở các rank 2–5. Lấp 11 ô trống sẽ đưa tổng lên 46 món.

### 9 khẩu tự động mới

Chạy F5 rồi mở menu I ở bản debug để chọn súng. Với chế độ Fixed, mỗi căn cứ có thêm ba hàng dưới nhóm súng cũ, lần lượt là SMG, rifle và pistol. Trong Playtest, các điểm ngẫu nhiên dùng chung danh mục với các món cũ. Tier và Drop Rank của mỗi khẩu mới khởi đầu bằng nhau và có thể chỉnh riêng. Các số dưới đây là thông số trong game.

| Tên | Tier | Damage | Nhịp (ms) | Băng + dự phòng | Nạp (s) | Tốc chạy khi bắn | Ảnh tham khảo trên Wikimedia Commons |
|---|---:|---:|---:|---:|---:|---:|---|
| [MP5](../game/weapons/smgs/smg_t2_mp5.tres) | 2 | 13 | 80 | 30 + 150 | 1,48 | 84% | [Samuli Silvennoinen, Hic et nunc](https://commons.wikimedia.org/wiki/File:Heckler_%26_Koch_MP5-1.jpg) |
| [Uzi](../game/weapons/smgs/smg_t1_uzi.tres) | 1 | 8 | 60 | 28 + 140 | 1,15 | 90% | [Uziel Galishto](https://commons.wikimedia.org/wiki/File:Uzi_of_the_israeli_armed_forces.jpg) |
| [P90](../game/weapons/smgs/smg_t3_p90.tres) | 3 | 13 | 60 | 48 + 192 | 2,15 | 79% | [FN Herstal](https://commons.wikimedia.org/wiki/File:P90_Official_No_Bg.png) |
| [AK-47](../game/weapons/rifles/rifle_t2_ak_47.tres) | 2 | 25 | 130 | 28 + 140 | 1,90 | 73% | [Nemo5576](https://commons.wikimedia.org/wiki/File:AK-47_type_II_noBG.png) |
| [M4](../game/weapons/rifles/rifle_t1_m4.tres) | 1 | 14 | 110 | 30 + 150 | 1,56 | 78% | [U.S. Army](https://commons.wikimedia.org/wiki/File:PEO_M4_Carbine_RAS_M68_CCO.png) |
| [AUG](../game/weapons/rifles/rifle_t3_aug.tres) | 3 | 21 | 90 | 32 + 128 | 2,04 | 70% | [Alexdelarge15](https://commons.wikimedia.org/wiki/File:Steyr-AUG-A3-SF.webp) |
| [Glock](../game/weapons/pistols/pistol_t1_glock.tres) | 1 | 9 | 90 | 22 + 132 | 1,12 | 92% | [Askild Antonsen](https://commons.wikimedia.org/wiki/File:Glock_17_%286825676904%29_%D0%B1%D0%B5%D0%B7_%D1%84%D0%BE%D0%BD%D0%B0.jpg) |
| [M1911](../game/weapons/pistols/pistol_t2_m1911.tres) | 2 | 19 | 140 | 12 + 72 | 1,22 | 84% | [Dkamm](https://commons.wikimedia.org/wiki/File:M1911_and_M1911A1_pistols.JPG) |
| [Beretta 92](../game/weapons/pistols/pistol_t2_beretta_92.tres) | 2 | 11 | 80 | 22 + 110 | 1,40 | 85% | [Picanox](https://commons.wikimedia.org/wiki/File:Beretta-92FS.jpg) |

Mở liên kết ở cột **Tên** để xem cấu hình của từng khẩu. Cả 9 khẩu đều bắn tự động trong game. Chỉnh **Spread Per Shot** để đổi độ tản tăng sau mỗi viên và **Spread Recovery** để chỉnh tốc độ hồi tâm. Các giá trị này dành cho trận 200 HP.

Mỗi mẫu dùng hai sprite pixel vẽ riêng theo ảnh tham khảo, lưu trong [Classics](<../assets/Chosen assets from raw assets and gen assets/Guns ( display icons and onhand-sprites )/Classics>). **Inventory Icon** dùng ảnh `_icon.png` 32 × 32 cho menu, HUD và đồ rơi. **Held Texture** dùng ảnh `_held.png` nhìn từ trên xuống, hướng nòng về cạnh dưới. Để căn lại, mở scene xem pose, chỉnh **Held Texture Scale** (mặc định 0,5 cho nhóm này), **Grip In Texture** rồi **Muzzle In Texture**. **Held Tint** để trắng để giữ màu gốc. Đạn và hiệu ứng va chạm ba khung của từng khẩu nằm trong `Ballistic FX`.

## Chỉnh cảm giác chiến đấu

| Mở trong Inspector | Thông số cần thử |
|---|---|
| [Súng](../game/weapons/shared/gun_definition.gd) | **After Shot Speed Scale** 0,90 trong **After Shot Seconds** 0,30 giây cho súng không tự động. Phát tiếp theo làm mới thời gian. Với súng tự động và súng charge, chỉnh **Held Fire Move Speed Percent** và **Charge Move Speed Percent**. |
| Hiệu ứng va chạm trên resource súng | **Impact Pixel Distance** 70 px, **Impact Pixel Slide Seconds** 1 giây. Chỉnh Count, Scale hoặc đặt Count về 0 để tắt. Với beam duy trì, chỉnh **Turn Speed** theo độ/giây để đổi tốc độ bám chuột. |
| [Dao](../game/weapons/shared/knife_t1.tres) | **Reach**, **Width**, **Hit Time**, **Cooldown**, **Hit Stop**, **Trail Life**. [Chuyển động](../game/weapons/effects/floating_thrust.gd) lấy đà, đâm, khựng ngắn khi trúng và thu về. |
| [Frag](../game/weapons/shared/frag_t1.tres) và [Smoke](../game/weapons/shared/smoke_t1.tres) | **Prime Speed Scale** 0,80, **Pullback** 6 theo tọa độ nhân vật. **Throw Trail Time / Width / Color** là vệt của quả đang bay. Trail trong nhóm Frag dành cho mảnh. Giữ 1,5 giây đạt lực tối đa. Hết 4 giây kích hoạt tại tay. Đổi ô hoặc mở wheel để hủy. |
| [Bộc phá](../game/weapons/shared/explosion_card_t1.tres) | Rank 1. Niệm 0,35 giây, gây 40 sát thương một lần trong bán kính 180 px. 16 khung hình kể cả tàn lửa. |
| [Tường băng](../game/weapons/shared/ice_wall_card_t2.tres) | Rank 2. Niệm 0,4 giây, đẩy các nhân vật khỏi vùng 600 × 108 px. Địch và boss trúng lúc dựng tường nhận 50 sát thương và chậm 20% trong 2 giây. Lăn chuột để xoay 15° mỗi nấc trước khi niệm. Tường chặn cả di chuyển và đạn trong 5 giây. Nếu không đủ chỗ, giữ lại thẻ. |
| [Hồi phục](../game/weapons/shared/heal_card_t1.tres) | Rank 1. Hồi cho bản thân tối đa 50 HP sau 0,25 giây. Khi đầy máu không dùng được thẻ. |
| [Gorilla](../game/boss/gorilla.tres) | Xuất hiện từ 2b. **Max Health** 1.500, **Mixed At** 0,60 xen kẽ bắn bám và quét, **Enraged At** 0,30 tăng nhịp bắn. Boss quay về hồi máu vẫn có thể nhận sát thương. |
| [Súng máy Gorilla](../game/boss/gorilla_minigun.tres) | **Damage** mỗi viên, **Shot Interval** giữa hai viên thường, **Projectile Speed / Range / Scale**, **Tracer Trail** và **Muzzle Flash**. |
| Gốc Outpost | **Hunters Per Team** tối đa 2, ưu tiên bảo vệ cờ. **Boss Respawn Seconds** 120. Rơi đúng một R4 và một R5. **Boss Drop Seconds** tạm đặt 90 giây để thử. |

## HUD giữa màn hình

[score_line.gd](../game/ui/score_line.gd) hiển thị 5 khuôn cờ mỗi đội, đóng dấu từ phải qua trái. **STAMP_SECONDS** quy định thời lượng đóng cờ. Bật Giảm chuyển động để bỏ hiệu ứng phóng và gợn sáng. [match_hud.tscn](../game/ui/match_hud.tscn) giữ chỗ cố định cho từng cờ, trạng thái và mũi tên. [field_hud.gd](../game/ui/field_hud.gd) vẽ vệt ghi điểm, đồng hồ, loot và thanh HP. Ba hàng trên cùng để lộ nền bản đồ. Chữ và biểu tượng có viền mảnh để dễ đọc trên cả cát lẫn cỏ. HP trên 50% xanh, từ 20% đến 50% cam, dưới 20% đỏ.

### Ô trống và vòng chọn

Mở [match_hud.tscn](../game/ui/match_hud.tscn) → InGame → Loadout → Slots → Slot1…5 → Rows → Icon để xem từng hình khi ô trống. Hình pistol và rifle chỉ là gợi ý. Ô 1 và 2 đều nhận mọi súng. Các chi tiết và bảng màu nằm trong [empty_slot_art.gd](../game/ui/empty_slot_art.gd). Khi có đồ, hình thật lấy từ **Inventory Icon** của resource. Dòng nhắc phân biệt **Nhặt** và **Đổi**, đồng thời chỉ rõ ô nhận đồ.

Ở ô 4 hoặc 5, bấm chuột phải để mở vòng chọn. Kéo ra ngoài đường tròn để thả cả stack hoặc giữ Shift từ lúc bắt đầu kéo để thả một món. Số lượng và hình trong ô khi kéo là bản xem trước. Thả chuột bên ngoài mới trừ vật phẩm. Nếu đang mang cờ, sau khi hết thời gian chờ 2 giây mới hiện phím G để thả.

## Chạy Web local

Trong thư mục project, chạy `node tools/serve_web.mjs 8106 debug`. Mở [trang chơi trên máy](http://127.0.0.1:8106/), bấm **Play**. Dừng bằng **Ctrl+C**. Đổi `debug` thành `release` để thử bản khóa phím I. Hai thư mục đã xuất là `../TopdownFlag-Phase1/Web-Debug` và `../TopdownFlag-Phase1/Web-Release`. Với bản zip, giải nén để các file index.* nằm trực tiếp trong thư mục tương ứng. Không cần thay bản Preview cũ.

Đây là trận local với bot. Mở nhiều tab sẽ khởi tạo nhiều trận độc lập. [Kế hoạch Web và server](web-playtest.md) mô tả các việc tiếp theo. Bài thử WebGL 2.0 đã chạy trên Chrome với khói, boss và súng liên thanh. Cần đo thêm thời gian mỗi khung hình trên máy yếu và khi đông người trước khi tăng số hạt, lớp khói hay số đạn đồng thời.

## Căn Gorilla trong Inspector

Mở [gorilla.tres](../game/boss/gorilla.tres) để chỉnh hành vi. Trong trận Debug, nhấn **I**, chọn **Đảo boss** rồi **Gọi lại Gorilla**. Dùng **Boss 60%** để thử bắn quét sau loạt bám và **Boss 30%** để thử tốc độ bắn khi ít máu. Sau khi lưu thay đổi trong editor, chạy lại F5 để thử.

- **Leash** đo từ điểm sinh ra boss. Vượt 1.800 px sẽ quay về ngay. **Reset After** tính riêng từ khi mất mục tiêu, mặc định 5 giây. **Regen Per Second** hồi 400 HP/s ngay khi quay về. **Return Speed Multiplier** nhân với **Move Speed**.
- **Aggro Radius** và **Retaliation Radius** đo từ boss tới người chơi, lần lượt 1.550 và 3.400 px. **Threat Window** quy định khoảng thời gian tính sát thương gần đây. **Evaluate Every** là chu kỳ xét lại mục tiêu. **Stop Range** là khoảng cách dừng áp sát. **Turn Speed** tính bằng độ/giây.
- **Warning Seconds** là thời gian báo trước mỗi loạt. **Attack Seconds** là độ dài loạt bắn. **Sweep Angle** là toàn góc quét. **Spread Degrees** là độ lệch tối đa mỗi bên. **Enraged Interval** thay thế **Shot Interval** khi ít máu. **Recoil Pixels** và **Recoil Seconds** chỉnh độ giật và thời gian nòng trở về.
- Mở [gorilla_minigun.tres](../game/boss/gorilla_minigun.tres) để chỉnh vệt đạn. **Trail Length** 280 px, **Trail Width** 14 px, **Trail Linger Duration** 0,12 giây. Boss bắn theo loạt riêng, không dùng băng đạn, reload, pose, spread hay tốc độ di chuyển của súng người chơi.
- Trong [gorilla.tscn](../game/boss/gorilla.tscn), mở **Rig → Arms**. Tâm **LeftArm** và **RightArm** ở bàn tay, chỉnh Rotation để xoay khuỷu quanh điểm nắm. **Gun → Barrel → Muzzle** là gốc của đạn và chớp lửa. Khi thay ảnh, kiểm tra lại marker ở mép cuối nòng. Các thông số hồi sinh boss và thời gian tồn tại của đồ thưởng nằm trên node gốc Outpost, nhóm **World Boss**.
