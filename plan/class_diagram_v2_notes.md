# Giải thích class diagram v2

Ngày 07/11/2026. Mở `class_diagram_v2.drawio` bằng draw.io và chọn các trang phía dưới. Các box «ref» là cùng một class được nhắc lại ở trang khác, không phải class trùng phải lập trình thêm.

## Trang 01 — Phòng và trận

`RoomService` tìm/chọn phòng; `GameRoom` quản lý roster, countdown và reset; `Match` xử lý một lượt chơi, điều kiện kết thúc và các mốc. Tách như vậy để một server có nhiều phòng mà điểm, timer và entities không lẫn nhau.

`TeamDefinition` là dữ liệu đỏ/xanh dùng lại. `MatchTeam` giữ score/phase/members trong lượt đang chơi. Không để người chơi được gán đội bằng màu sprite hoặc giữ score trận trước.

`MatchParticipant` là người tham gia, giữ team và stats dù không có pawn lúc chết. `ConnectionSession` là kết nối có thể mất và thay peerId sau reconnect. `PlayerPawn` là nhân vật trong map. Không cần một DummyPlayer để thay người disconnect.

Room sở hữu roster, Match sở hữu WorldState và hai MatchTeam; WorldState sở hữu vòng đời entities. Participant liên kết với tối đa một pawn, không cùng sở hữu pawn với WorldState bằng hai composition. Reconnect grace ban đầu 60 giây theo điều kiện chi phí tài nguyên của người thiết kế; có thể đổi lên 120 giây sau khi đo tải.

## Trang 02 — Pawn, combat và effects

Chỉ dùng kế thừa ở nơi có quan hệ kiểu rõ: HumanController/BotController đều là PawnController; GrenadeProjectile là một dạng Projectile. Không ép Player, Boss và Tank kế thừa một MovingEntity chứa mọi hành vi.

HealthComponent dùng cùng logic ở player/boss/tank nhưng mỗi actor có instance riêng, không chia sẻ cùng một thanh máu. Các đường composition có owner-end 0..1 và ràng buộc XOR: một HealthComponent thuộc đúng một loại owner.

DamageSystem xử lý policy thống nhất: no friendly fire player thông thường, có self-explosion, tank nhận đòn cả hai phía, TankExplosion damage hai đội. Tách loại nguồn và loại mục tiêu giúp không phải rải ngoại lệ trong từng khẩu súng.

StatusEffectController giữ một ActiveEffect thắng trong mỗi nhóm; không có danh sách effect yếu để hồi lại khi effect mạnh hết. EffectDefinition dùng cấu hình strength/duration; thay đổi dữ liệu từng phép không làm đổi quan hệ class.

ShotSpec và DamageContext chụp dữ liệu lúc action được tạo. Người bắn đổi súng khi đạn đang bay không đổi damage của viên đạn cũ. Một số value types như InputCommand/ShotSpec/ExplosionSpec được ghi ở chữ ký thay vì thêm box cho từng cấu trúc dữ liệu nhỏ.

## Trang 03 — Loadout và item

Ba lớp khái niệm khác nhau:

1. ItemDefinition: mẫu dữ liệu dùng chung, gồm dropRank và dữ liệu của từng loại.
2. ItemPayload: vật phẩm cụ thể trong trận — GunInstance, MeleeInstance, ItemStack.
3. ItemDrop: biểu diễn vật phẩm trên đất, nằm ở trang 04.

GunInstance giữ ammo riêng. Nhặt/swap/drop là chuyển ownership của instance; không tạo lại khẩu mới từ definition và vô tình refill ammo.

Hai StackContainer dùng chung code, khác accepted category và capacity 5/4. Stack max=3 hiện tại và có thể có nhiều stack cùng loại. Wheel phải chọn theo slotId/stackId, không chỉ theo itemId, vì hai ô có thể cùng loại.

SpellCastSystem chỉ trừ một thẻ khi cast commit. Cast bị hủy do chết thì thẻ còn trong loadout và rơi theo luật. Không tạo class riêng cho từng phase hoặc từng khẩu súng/thẻ bài chỉ để thay số.

## Trang 04 — Spawn và phase

LootArea chứa ItemDropLocation; ItemDropLocation là điểm sinh có lịch riêng, không phải chính item. Một natural drop gắn tối đa một điểm; một điểm giữ tối đa một natural drop.

LootSystem roll category → rank → definition. LootCatalog kiểm tra ma trận loại×rank để placeholder không che mất lỗi phân phối. LootProfile chỉ giữ bảng xác suất; luật chọn phase nằm ở LootSystem/MatchConfig.

Điểm còn đồ: reroll mỗi 60s theo phase lúc reroll. Điểm được nhặt hết: cooldown 10–25s rồi spawn mới. Drop người chơi có expiry 180s riêng, không chiếm natural location. Đây là ba loại lịch khác nhau, không nên gộp thành một SpawnTimer.

## Trang 05 — Cờ và vùng

Flag chỉ có ba state đã chốt. FlagBase là bia ngoài TeamArea; CaptureZone là vùng nộp nằm trong TeamArea. Nếu gộp cả hai thành BaseArea sẽ dễ trả nhầm cờ nhà tại chỗ nộp hoặc spawn cờ ở trong vùng bảo hộ.

CaptureChannel giữ tiến độ 5s trên server, lý do hủy và vị trí ban đầu. Match chốt capture và kết quả theo server tick; UI chỉ hiển thị tiến độ.

Cờ không nằm trong Loadout. Participant đang sống có tối đa một carriedFlag, thể hiện được luật mang một cờ bất kể phe nào và điều kiện cấm vào tank.

## Trang 06 — Boss và tank

WorldEventSystem phát sự kiện unlock phase2b một lần, giữ tankSpawnedTeams và bossRespawnAt. Hai cơ chế spawn khác nhau: tank không hồi sinh, boss có timer 120s tính từ lúc chết.

WildBoss có Returning độc lập với Dead. Returning bắt đầu regen ngay, vẫn bị damage và không đổi target; nếu chết khi quay về vẫn chạy quy trình loot/respawn bình thường.

Tank có Alive/Wreck, không tạo một xe có thể lái khác để đại diện xác. TankSeat Driver/Gunner hoạt động độc lập. Wreck khóa ghế nhưng giữ va chạm và nhận explosive impulse từ cả hai phía; không nhận thêm một quy trình death/explosion thứ hai.

DamageVisualStages trong TankDefinition chỉ là ngưỡng dữ liệu; EntityPresenter ở client dựng khói/hư hại. Không bắt server phải render khói để quyết định tank còn bao nhiêu máu.

## Trang 07 — Client và web

ServerHost chạy headless và tick các phòng. NetworkAdapter là nơi nhận/gửi input, snapshots và action IDs. Godot RPC không truyền nguyên Resource/Node như trạng thái quyền sở hữu; serialize ID và dữ liệu cần thiết.

InputRouter phân biệt Gameplay/Wheel/Capture. Nhờ vậy một drag trong wheel không bị xử lý đồng thời là fire/cast. RadialWheelUI phản hồi hover/lock/drag, nhưng inventory chỉ đổi sau kết quả giao dịch server.

HUD đọc bossRespawnAt để hiển thị số giây còn lại; không gửi một RPC mới mỗi frame chỉ để trừ timer. Khi boss sống hoặc chưa unlock, HUD dùng trạng thái tương ứng thay vì tiếp tục countdown sai.

AudioManager quản lý voice pool/priority và tránh phát trùng event. SoundCueDefinition đặt clip, distance và playback type theo từng âm. Sample/Stream là quyết định client audio, không ảnh hưởng luật damage hay số player trong phòng.

## Những gì sơ đồ không cam kết

- Không bắt buộc mỗi class là một autoload, một Node, hoặc một file script ngay từ ngày đầu.
- Chưa chứng minh game chạy ổn với 10/30 người; chưa đo FPS, latency hoặc audio budget.
- Chưa ấn định mọi con số cân bằng. Các thông số chưa có nằm trong definitions/config, không được giả là đã được người thiết kế chốt.
- Không ghi đè sơ đồ gốc. Tài liệu luật hiện tại là `game_rules_v1.md`; nhận xét cũ vẫn giữ như lịch sử.
