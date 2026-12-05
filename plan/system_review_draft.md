# Rà soát hệ thống TopdownFlag — bản nháp thảo luận 0.1

> Bản lịch sử ngày 04/11/2026. Luật mới đã được tổng hợp trong `game_rules_v1.md` ngày 07/11/2026; dùng tài liệu mới khi triển khai. Sơ đồ `dropped_items_draft.drawio` cũng là bản nháp cũ, xem `class_diagram_v2.drawio` cho mô hình mới.

Ngày: 04/11/2026. Nguồn: `class.txt`, `class_diagram.drawio` và mô tả gameplay trong chat.

Đây là bản phân tích và đề xuất, chưa phải đặc tả cuối cùng. Các luật chưa được người thiết kế xác nhận được ghi rõ là CẦN CHỐT. Sơ đồ gốc không bị chỉnh sửa. File đi kèm: `dropped_items_draft.drawio` (3 trang).

## 1. Đánh giá hiện tại

| Hạng mục | Điểm | Lý do |
|---|---:|---|
| Ý tưởng gameplay | 8/10 | Mục tiêu cướp cờ rõ, tranh chấp tài nguyên gắn với vị trí, loadout buộc chọn, có mục tiêu PvE và phối hợp tank. |
| Đặc tả luật và trách nhiệm hệ thống | 6/10 | Đã có nhiều dữ liệu thiết kế nhưng thiếu trạng thái cờ, luật chuyển phase, vòng đời item và quyền quyết định trong multiplayer. |
| Class diagram hiện tại | 5/10 | Có các nhóm thực thể chính; còn trộn class với instance, có quan hệ sai nghĩa, thiếu multiplicity, kiểu dữ liệu, method và các thực thể trung tâm. |

Đây là đánh giá thiết kế trên giấy, không phải điểm độ vui sau playtest, chất lượng code hay điểm học phần. Chưa có dữ liệu để kết luận game đã cân bằng.

Những phần nên giữ:

- Phân biệt gunTier 1–4, cardRarityStars và dropRank 1–5. Ba thang này có mục đích khác nhau; không tự động đồng nhất chúng.
- Tier súng thể hiện chất lượng trong vai trò của loại súng. Không bắt buộc tăng mọi chỉ số, cũng không nên so súng chỉ bằng damage và fire rate.
- Area1 gần căn cứ và Area2 gần trung tâm tạo lựa chọn giữa an toàn và phần thưởng.
- Loadout có giới hạn và stack thẻ ưu tiên cùng loại là luật có thể hệ thống hóa rõ.
- Tank hai ghế và boss trung lập tạo thêm quyết định phối hợp, nếu luật cờ và quyền sử dụng được giới hạn rõ.

## 2. Nhận xét trực tiếp sơ đồ gốc

1. **Class và object đang bị trộn.** `Object: MovingEntities`, `Object: SpawnedItems` và một số tên gạch chân trông như ký pháp instance, nhưng lại nhận quan hệ kế thừa. Trong class diagram, dùng tên class như `MovingEntity`, `Item`; chỉ dùng tên instance gạch chân trong object diagram. Nếu là abstract class thì ghi abstract/italic.
2. **Tam giác rỗng của Player/WildBoss/Tank hướng về MovingEntities là đúng hướng kế thừa**, nếu MovingEntity thật sự là class cha. Tuy nhiên chỉ cùng di chuyển chưa đủ để quyết định gom mọi hành vi. Có thể chia sẻ HealthComponent, MovementComponent và StatusEffectController thay vì tạo một class cha quá lớn.
3. **`Walls,Floors & Obstacles -> World` đang là kế thừa.** Bức tường không phải một loại World. Nếu World quản lý vòng đời các đối tượng bản đồ, dùng composition phía World; nếu chỉ biết/tham chiếu thì dùng association. Không phải sàn nào cũng cần collision giống tường.
4. **Quan hệ Stats–Player có hình thoi ở Stats.** Nếu ý là Player sở hữu thống kê thì phía toàn thể là Player. Nên đổi tên thành PlayerMatchStats và xác định thống kê có tồn tại sau khi pawn chết hay không; khi có, owner có thể là PlayerSession/Match chứ không phải pawn được respawn.
5. **Quan hệ Loadout–Player có hình thoi đặc phía Player**, phù hợp nếu loadout sống/chết theo đối tượng Player đó. Nếu Player là pawn bị hủy khi chết nhưng loadout được giữ, cần chuyển owner hoặc tách PlayerSession với PlayerCharacter.
6. **Gun/SpellCard/Grenades kế thừa SpawnedItems chưa phản ánh đúng bản chất.** Vật phẩm vẫn là vật phẩm khi ở loadout. Đề xuất tách ItemDefinition, dữ liệu runtime và WorldPickup; WorldPickup là vật biểu diễn trên mặt đất. Grenade đang nằm đất khác GrenadeProjectile đã ném/kích nổ.
7. **Các đường từ RespawnTeamArea/ItemSpawnArea/WildBossSpawnArea chưa gắn hoàn chỉnh vào World.** Nên nối thực sự tới class phù hợp, dùng role name; nhãn Have/Store/Attack hiện có nhiều cái chỉ là text nổi, chưa gắn với connector.
8. **LowerRankItemArea/HigherRankItemArea kế thừa ItemSpawnArea không sai về hướng**, nhưng chưa có khác biệt hành vi đủ rõ để bắt buộc tách class. Một LootArea có kind, ownerTeamId và profile thường dễ chỉnh hơn. Hai khu Area1 đỏ/xanh là hai instance của cùng class, không cần hai class riêng theo màu.
9. **Player–Tank thiếu vai trò và số lượng.** Cần phân biệt ghế driver/gunner, mỗi ghế 0..1 người và mỗi người tối đa một ghế. Một association Control chưa biểu đạt được luật này.
10. **Thiếu multiplicity và type.** Ví dụ Match có đúng 2 Team; một Player thuộc 1 Team trong trận; Team tối đa 5 người theo luật 5v5; Player có thể mang tối đa 1 cờ. Cần xác định lúc lobby/disconnect thì số lượng có thể giảm không.
11. **Thiếu Flag, Match/MatchRules, CaptureZone, InventorySlot, CardContainer, GrenadeContainer, StatusEffect và hệ thống loot.** MeleeWeapon, BulletFired và Minimap có trong class.txt nhưng chưa có trên diagram. Không phải tất cả nhất thiết thành class độc lập trong code, nhưng trách nhiệm của chúng phải có chỗ.
12. **Dữ liệu dễ lệch nhau.** Team.Color và Player.TeamColor nên có một nguồn teamId/team reference; màu là hiển thị. FlagsStole và FlagsStolen đang lưu hai phía của cùng bảng điểm. Nếu chỉ có capture mới tăng điểm, conceded(team) có thể suy ra từ score của đối thủ. CurrentSpellEffects nên mở rộng thành active status effects vì debuff khu vực không nhất thiết đến từ phép.

Tên nên sửa: RespawnTimer, MovementSpeed, ExplosionRadius; class dùng số ít như Grenade, MovingEntity. Tên chỉ có ý nghĩa hỗ trợ, không phải vấn đề chính của kiến trúc.

## 3. Các luật có lỗ hổng hoặc cần làm rõ

### 3.1. Lấy cờ khác ghi điểm

ĐỀ XUẤT: `FlagPickedUp` chỉ là nhấc cờ. `FlagCaptured` là mang cờ hợp lệ vào vùng ghi điểm và được server công nhận. Chỉ FlagCaptured tăng score và tiến độ phase. Nếu nhấc lên/đánh rơi cũng tăng tiến độ, có thể lặp thao tác để nâng phase mà không ghi điểm.

Trạng thái tối thiểu của Flag: AtBase, Carried, Dropped. Capture và return là sự kiện chuyển trạng thái. CẦN CHỐT có trạng thái Returning, thời gian tự về, thời gian reset sau ghi điểm hay không.

### 3.2. Hỗ trợ đội bị dẫn khác tăng sức mạnh toàn trận

- Area1 tốt hơn theo số điểm đã để lọt: hỗ trợ theo đội.
- Area2 tốt hơn, boss trung tâm, tank cho cả hai đội: leo thang toàn trận.
- Đồ ở gần đội thua vẫn có thể bị đội thắng lấy nếu được phép xâm nhập; đây là cơ hội hồi phục, chưa phải hỗ trợ được bảo đảm.
- Đội đang thắng cũng được tank và có thể kiểm soát boss, vì vậy hai hệ thống này có thể làm tăng chênh lệch thay vì giảm.

Ví dụ: đỏ dẫn 3–0 thì xanh có thể được Area1 tốt hơn. Nhưng ở tỉ số 3–3, hai đội đều có số lần để lọt cao dù không đội nào yếu thế theo bảng điểm. CẦN CHỐT hỗ trợ dựa vào số lần để lọt, khoảng cách điểm hay chỉ số khác.

### 3.3. Không giới hạn thời gian vẫn có thể bế tắc

Nếu hai đội không ghi điểm, phase chỉ dựa vào capture sẽ không đổi; boss/tank khóa sau mốc điểm cũng không xuất hiện. Không giới hạn thời gian là lựa chọn hợp lệ, nhưng chưa có bảo đảm trận kết thúc hoặc cơ chế phá bế tắc. Có thể dùng sự kiện định kỳ mà vẫn không đặt thời hạn kết thúc trận; đây là lựa chọn cần người thiết kế quyết định.

### 3.4. Debuff TeamArea chưa chặn được bắn từ ngoài vào

Diagram đã ghi -25% damage, -20% movement speed cho đối thủ bên trong. Cần chốt damage xét theo vị trí người bắn lúc tấn công, vị trí nguồn sát thương hay vị trí mục tiêu. Tank ngoài vùng, lựu đạn ném từ ngoài hoặc phép diện rộng có chịu giảm không? Chỉ giảm người đã bước vào có thể vẫn cho phép phục kích điểm hồi sinh từ ngoài.

### 3.5. UI vòng xoay không phải kho dữ liệu

ĐỀ XUẤT: Loadout và các container giữ dữ liệu; RadialWheelUI chỉ hiển thị và gửi yêu cầu chọn/dùng/drop. Không làm chậm/pause trận online khi người chơi mở wheel. CẦN CHỐT thao tác bắn/ngắm bị khóa ra sao trong lúc mở wheel và có cho di chuyển không.

## 4. Bảng dropped items đã chuẩn hóa

### 4.1. Area1 — LowerRankItemArea

Các tỉ lệ dưới đây giữ theo mô tả. Cột mốc là cách hiểu tạm: số capture đối thủ hoàn thành lên đội sở hữu Area1; phạm vi áp dụng vẫn CẦN CHỐT.

| Profile | Mốc tạm | Rank 1 | Rank 2 | Rank 3 | Rank 4 | Rank 5 |
|---|---|---:|---:|---:|---:|---:|
| phase0a | Bắt đầu | 70% | 30% | 0% | 0% | 0% |
| phase1a | Đội chủ để lọt 1 điểm | 30% | 70% | 0% | 0% | 0% |
| phase2a | Đội chủ để lọt 2 điểm | 30% | 50% | 20% | 0% | 0% |
| phase3a | Đội chủ để lọt 3 điểm | 0% | 60% | 30% | 10% | 0% |
| phase4a | Đội chủ để lọt 4 điểm | 0% | 20% | 60% | 20% | 0% |

Khi cả hai đã để lọt ít nhất 1 điểm, cả hai Area1 đều tối thiểu phase1a. ĐỀ XUẤT không hạ khu đã lên phase2a về phase1a. Ví dụ từ 2–0 sang 2–1 không reset phase cao hơn.

### 4.2. Area2 — HigherRankItemArea

| Profile | Điều kiện theo mô tả | Rank 1 | Rank 2 | Rank 3 | Rank 4 | Rank 5 |
|---|---|---:|---:|---:|---:|---:|
| phase0b | Bắt đầu | 0% | 50% | 50% | 0% | 0% |
| phase1b | Cả hai đội đã để lọt ít nhất 1 điểm | 0% | 20% | 50% | 30% | 0% |
| phase2b | Mốc bị cướp 3 cờ — CẦN CHỐT phạm vi | 0% | 0% | 45% | 45% | 10% |
| phase3b | Mốc bị cướp 4 cờ — CẦN CHỐT phạm vi | 0% | 0% | 0% | 70% | 30% |

Không tự chọn giữa một đội đạt mốc, cả hai đạt mốc hoặc tổng capture hai đội đạt mốc. Ví dụ tỉ số 3–0, 2–1 và 3–3 có thể cho kết quả khác hẳn.

Sự kiện đi kèm mốc 3 theo mô tả: một boss thế giới ở center; chết rơi chính xác một item rank4 và một item rank5; một tank tại mỗi TeamArea. CẦN CHỐT sự kiện xảy ra một lần toàn trận hay có lặp. ĐỀ XUẤT lưu dấu sự kiện đã kích hoạt và không spawn lại khi kiểm tra điều kiện nhiều lần.

### 4.3. Dữ liệu loot nên độc lập với luật chuyển phase

`LootProfile`: profileId, rankWeights.

`ItemDefinition`: itemId, category, dropRank, spawnWeight, maxStack, dữ liệu thiết kế. GunDefinition bổ sung gunTier; SpellCardDefinition bổ sung rarityStars. Danh sách item cụ thể trong từng rank do người thiết kế bổ sung sau.

`LootArea`: areaId, kind (Area1/Area2), ownerTeamId có thể trống với vùng trung lập, activeProfileId, danh sách SpawnPoint.

`SpawnPoint`: vị trí hợp lệ, lịch spawn, quy tắc giới hạn vật phẩm. Số điểm spawn và cooldown chưa có giá trị mặc định được chốt.

`LootPhasePolicy`: tính profile cho từng vùng từ MatchState theo các luật được chốt sau. Thay policy không cần sửa item, thay rankWeights không cần sửa thuật toán spawn.

### 4.4. Quy trình chọn đồ ngẫu nhiên

1. Đến lượt spawn, kiểm tra trận còn chạy, cooldown, chỗ trống và giới hạn số đồ.
2. Lấy LootProfile đang có hiệu lực của vùng.
3. Roll dropRank theo rankWeights của profile.
4. Lọc ItemDefinition đúng rank, đúng nguồn spawn và các điều kiện liên quan.
5. Roll item bên trong pool theo spawnWeight. CẦN CHỐT trọng số loại đồ; chưa mặc định súng, thẻ, cận chiến và lựu đạn đều 25%.
6. Tạo payload runtime và WorldPickup tại vị trí hợp lệ.
7. Server gửi trạng thái vật phẩm cho client.

Ví dụ phase0a có rank2 chiếm 30%, pool rank2 có 3 item trọng số bằng nhau thì mỗi item đó có xác suất 10% trên một lần spawn, nếu không có bộ lọc khác. Thêm item vào pool sẽ làm thay đổi xác suất từng món dù xác suất rank vẫn giữ nguyên.

Nếu pool của rank đã roll bị rỗng, CẦN CHỐT skip, fallback hay roll lại. Không âm thầm roll lại vì làm lệch tỉ lệ công bố. Trong giai đoạn thiết kế, nên báo lỗi cấu hình rõ ràng để bổ sung item.

### 4.5. Nhặt, stack và drop

ĐỀ XUẤT dùng ItemDefinition cho dữ liệu dùng chung, GunInstance cho trạng thái riêng như đạn còn lại, ConsumableStack cho itemId/stackKey và quantity. WorldPickup chứa payload; nó không phải class cha của Gun.

- SpellContainer có đúng 5 ô; GrenadeContainer có đúng 4 ô. Ô chứa một loại stack tương thích; không hiểu là toàn hộp chỉ chứa tối đa 5 hoặc 4 vật phẩm nếu được stack.
- Nhặt thẻ: tìm stack tương thích còn chỗ trước; sau đó dùng ô trống; nếu vẫn dư thì CẦN CHỐT phần dư ở mặt đất hay hủy toàn bộ thao tác.
- Drop chuột phải: yêu cầu chuyển quantity=1 ra thế giới. Drop kéo chuột trái ra ngoài: yêu cầu chuyển toàn bộ stack của ô đó. Chỉ thay đổi dữ liệu khi giao dịch hợp lệ.
- Nếu có giới hạn stack, cần xác định stack đầy có cho cùng loại chiếm ô thứ hai không.
- Giao dịch pickup/drop phải giữ tổng số item: cùng một payload không đồng thời được sở hữu bởi mặt đất và người chơi; hai client không thể cùng nhận một item đã được lấy.
- Đổi phase: ĐỀ XUẤT chỉ ảnh hưởng spawn về sau; item đã nằm trên map không tự biến đổi. Đây chưa phải luật được người thiết kế xác nhận.

## 5. Các trách nhiệm và method đề xuất

Đây là các vai trò thiết kế, không bắt buộc mỗi dòng phải thành singleton hay file script riêng.

| Vai trò | Method tiêu biểu | Trách nhiệm |
|---|---|---|
| MatchRules / MatchController | tryCaptureFlag(), awardCapture(), finishMatch() | Xác thực ghi điểm, đạt 5 kết thúc, phát sự kiện đúng một lần. |
| Flag | tryPickUp(), drop(), returnToBase() | Trạng thái và người mang cờ. |
| RespawnController | scheduleRespawn(), respawnPlayer() | Hồi sinh 10 giây sau chết theo luật được chốt. |
| Loadout | tryPickup(), equipSlot(), requestDrop() | Kiểm tra slot, chuyển quyền sở hữu và trang bị. |
| StackContainer | findCompatibleStack(), addStack(), removeQuantity() | Dùng chung cho thẻ/lựu đạn; sức chứa và luật tương thích khác nhau qua cấu hình. |
| GunInstance / GunController | canFire(), tryFire(), startReload() | Trạng thái súng và yêu cầu bắn; luật đạn/reload cần chốt. |
| SpellCastController | canCast(), tryCast() | Mục tiêu hợp lệ, tiêu hao, cooldown, thi triển hiệu ứng. |
| StatusEffectController | applyEffect(), removeEffect(), computeModifiers() | Hiệu ứng có nguồn, thời hạn, quy tắc cộng dồn. |
| LootPhasePolicy | resolveProfile() | Đọc MatchState và trả profile cho từng vùng. |
| LootSpawner | canSpawn(), rollRank(), chooseItem(), spawnPickup() | Tạo vật phẩm theo profile, catalog và giới hạn spawn. |
| WorldPickup / PickupService | tryClaim(), transferToLoadout() | Xác thực khoảng cách, trạng thái, sức chứa; tránh nhặt trùng. |
| BossSpawner | tryTrigger(), onBossDefeated() | Sự kiện spawn/respawn và loot boss. |
| Tank / TankSeat | tryEnterSeat(), exitSeat(), handleOccupantDisconnected() | Ghế lái/ghế súng và vòng đời người ngồi. |
| RadialWheelUI | selectEntry(), requestUse(), requestDrop() | Hiển thị, input; không là nguồn sự thật của inventory. |

Damage nên có context: sourceEntityId, sourceTeamId, damageType, rawAmount; từ đó xử lý friendly fire, debuff, kill credit và giáp. Không chỉ truyền một con số và dùng màu để suy ra mọi quan hệ.

## 6. Online và phạm vi đồ án

ĐỀ XUẤT server xác thực và chốt damage, pickup/drop, score, phase và boss/tank. Client gửi ý định và hiển thị; không tự quyết định mình nhận đồ hoặc ghi điểm. Tài liệu Godot mô tả authority mặc định ở server, nhưng vẫn cần tự xác thực luật gameplay.

Nếu chạy bằng trình duyệt, cần kiểm tra luồng multiplayer trên web sớm. Godot nêu hỗ trợ WebSocket/WebRTC trên HTML5 và không cho truy cập raw TCP/UDP như ứng dụng native. Không nên mặc định một bản ENet chạy desktop sẽ chuyển nguyên sang web.

Thứ tự đề xuất: hoàn thiện lát cắt hai người/hai đội (nhặt súng, bắn, chết, hồi sinh, cướp cờ, điểm server), rồi kiểm tra 10 client; sau đó mở rộng wheel và hiệu ứng, phase, boss và tank. Đây là thứ tự kiểm chứng, không cắt bỏ thiết kế dài hạn.

## 7. Câu hỏi cần người thiết kế trả lời

Có thể trả lời trước 01–10, sau đó lần lượt các nhóm còn lại. Không cần chốt toàn bộ chỉ số súng ngay bây giờ.

### Luật cờ, điểm và tiến độ — ưu tiên cao nhất

01. “Bị cướp cờ” để tăng phase là đối thủ nhấc cờ hay hoàn tất ghi điểm? Đề xuất là hoàn tất ghi điểm.
02. Có bắt buộc cờ nhà đang AtBase mới nộp được cờ đối thủ không? Nếu hai đội cùng mang cờ, cách phá thế kẹt là gì?
03. Người mang cờ chết, tự drop, rời trận hoặc disconnect thì cờ đi đâu? Có tự về sau thời gian chờ không?
04. Chạm cờ nhà bị rơi sẽ lập tức trả về, phải tương tác một lúc hay phải mang về? Người khác cùng đội có thể nhận tiếp cờ địch bị đánh rơi không?
05. Mang cờ có giảm tốc độ hoặc hạn chế bắn, thẻ dịch chuyển/tàng hình và lên tank không?
06. Vùng ghi điểm là toàn TeamArea hay một CaptureZone cụ thể bên trong? Sau ghi điểm, chỉ reset cờ hay reset cả vị trí/máu/đồ của người chơi?
07. Tại tỉ số đỏ–xanh 2–0, Area1 đỏ phase0a và Area1 xanh phase2a có đúng ý không? Hay cả hai Area1 cùng tăng?
08. Tại các tỉ số 3–0, 2–1, 3–1 và 3–3, Area2 phải là phase nào? Boss và hai tank xuất hiện lần đầu ở tình huống nào? Tương tự, phase3b kích hoạt khi một đội để lọt 4, cả hai hay tổng hai đội là 4?
09. Mục tiêu hỗ trợ là đội có số lần để lọt cao, đội đang bị dẫn điểm hay đội yếu hơn theo sức mạnh thực tế? Có chấp nhận loot tốt bị đối thủ chiếm không?
10. Nếu trận không ghi điểm trong thời gian dài, có giữ nguyên vô hạn không? Có chấp nhận sự kiện phá bế tắc theo thời gian mà không giới hạn thời lượng trận không?

### Loadout, stack và vòng đời item

11. Người mới vào trận và người vừa hồi sinh có đồ gì? Nếu tất cả đều phải nhặt, người không có súng/cận chiến có phương án tự vệ nào?
12. Khi chết, rơi hết đồ, một phần hay giữ đồ? Các hộp thẻ/lựu đạn là vật phẩm cũng phải nhặt hay là kho mặc định của nhân vật?
13. Stack tối đa bao nhiêu theo từng loại thẻ/lựu đạn? Hai thẻ cùng tên nhưng khác số sao/biến thể có được stack chung không?
14. Stack cùng loại đầy có cho chiếm thêm ô mới không? Khi chỉ nhặt được một phần stack, phần dư xử lý thế nào?
15. Hai slot súng đã đầy hoặc slot cận chiến đã có đồ thì nhặt mới bằng đổi slot đang chọn, chọn slot cần thay hay từ chối? Súng cũ có rơi ra cùng lượng đạn đang có không?
16. Súng có đạn dự trữ, đạn theo loại, nhặt ammo riêng và thời gian reload không? Mua/nhặt súng cùng loại có chuyển đạn được không?
17. Mở wheel dùng phím nào? Người chơi còn di chuyển/bắn được không? Chọn thẻ là trang bị để bấm dùng sau hay dùng ngay? Giữ chuột phải để ngắm có xung đột thao tác drop không?

### Spawn và xác suất

18. Map có bao nhiêu Area1/Area2 và mỗi vùng có bao nhiêu SpawnPoint? Spawn theo điểm định sẵn hay vị trí ngẫu nhiên trong vùng có kiểm tra hợp lệ?
19. Spawn mỗi bao lâu, mỗi lần bao nhiêu món, có giới hạn đồ trên đất theo điểm/vùng/toàn map và thời gian tự biến mất không?
20. Khi đổi phase, có giữ đồ đã nằm trên đất không? Đồ người chơi tự drop có chiếm giới hạn của đồ spawn tự nhiên không?
21. Trong cùng rank, roll đều từng món, theo trọng số từng món hay chọn loại đồ trước rồi chọn món? Có cần bảo đảm người chơi tiếp cận được súng/đồ hồi phục không?
22. Nếu rank được chọn chưa có item hợp lệ, chọn skip, fallback nào hay chặn cấu hình trận? Boss có dùng chung pool rank4/5 hay pool riêng?

### Chiến đấu, phép và TeamArea

23. Máu tối đa, cách hồi máu, giáp và friendly fire là gì? Những thứ này là đặc tính mọi nhân vật hay chỉ phát sinh từ item?
24. Đạn súng là projectile có tốc độ bay, hitscan hay tùy súng? Đạn có xuyên người/tường, shotgun có nhiều pellet, cận chiến có đánh trúng nhiều mục tiêu không?
25. Thẻ dùng một lần hay có charge? Có cooldown/mana/thời gian niệm không? Bị đánh/chết trong lúc niệm thì có tiêu hao thẻ không?
26. Buff/debuff cùng loại cộng dồn sức mạnh, cộng thời gian, refresh hay chỉ lấy mạnh nhất? Nhiều nguồn slow có giới hạn tối thiểu tốc độ không?
27. Giảm damage trong TeamArea tính theo ai và tại thời điểm nào? Có áp dụng lên tank, boss, projectile đã bắn, damage theo thời gian và phép không? Có bảo vệ người mới hồi sinh trước sát thương từ ngoài vùng không?

### Boss và tank

28. Boss chỉ có khi đạt mốc 3 hay có boss thường từ đầu và boss thế giới là loại khác? Spawn một lần hay hồi sinh; chọn mục tiêu gần nhất, gây damage nhiều nhất hay theo cơ chế aggro?
29. Boss chết thì ai được nhặt hai món: mọi người, đội last hit hay theo damage đóng góp? Boss bị kéo ra xa có quay về/hồi máu không?
30. Tank chỉ hoạt động khi đủ hai người, hay một ghế vẫn dùng được chức năng tương ứng? Có đổi ghế, lên/xuống lúc đang chạy và bị đối thủ chiếm xe không?
31. Khi tank nổ, người ngồi chết, bị damage hay được văng ra? Tank có hồi sinh/sửa chữa/đạn giới hạn không, có đi qua cửa căn cứ và có thể vận chuyển người mang cờ không?

### Quan hệ thực thể và vận hành trận

32. Player trong diagram là người tham gia xuyên suốt trận hay pawn đang sống? Khi chết có tái tạo pawn không; loadout, thống kê và team được lưu ở đâu trong lúc chờ hồi sinh?
33. Team chỉ tồn tại trong một Match hay được dùng lại qua nhiều trận? Người chơi có đổi đội giữa trận không? Khi đồng thời có hai capture, xử lý thứ tự và điều kiện thắng thế nào?
34. Ngắt kết nối có được reconnect về cùng nhân vật không? Có cho người mới vào bù hoặc bot khi thiếu người; quá ít người thì tiếp tục, dừng hay xử thua?
35. Bạn định dùng GDScript hay C# cho bản chạy trình duyệt, ai host server, có server riêng không? Có ràng buộc nộp bài về hosting, công nghệ hoặc số người phải chơi online thật không?
36. Đồ án làm mấy người, thời hạn còn bao lâu, phần nào bắt buộc phải hoạt động trong bản nộp? Điều này quyết định mức độ tổng quát của kiến trúc và thứ tự hiện thực.

## 8. Các bất biến nên thống nhất trước khi code sâu

- Match có đúng 2 đội và kết thúc khi một đội được công nhận đủ 5 capture.
- Mỗi cờ ở đúng một trạng thái; khi Carried có đúng một carrier hợp lệ.
- Một người không đồng thời chiếm hai ghế tank hoặc hai pawn sống.
- Hai slot súng chỉ nhận súng; slot cận chiến chỉ nhận cận chiến; container thẻ/lựu đạn kiểm tra loại dữ liệu.
- Quantity không âm; không vượt maxStack nếu đã có giới hạn.
- Tổng xác suất mỗi LootProfile là 100%; rank có xác suất dương cần pool hợp lệ hoặc fallback đã công bố.
- Một item/payload không đồng thời nằm trên đất và trong loadout; pickup đồng thời chỉ có một kết quả sở hữu.
- Phase tiến triển không bị hạ bởi một điều kiện mốc thấp được kiểm tra muộn, nếu thống nhất luật không giảm phase.
- Boss/tank milestone không bị kích hoạt lặp ngoài quy tắc spawn/respawn đã chốt.
- Sau MatchEnded không tiếp tục ghi điểm, spawn hoặc xử lý tương tác làm thay đổi kết quả trận.

## Nguồn tham khảo kỹ thuật

- UML 2.5.1 — OMG: https://www.omg.org/spec/UML/2.5.1/About-UML
- Godot high-level multiplayer, authority và giới hạn nền tảng web: https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html

Phân tích cân bằng và các quy tắc ĐỀ XUẤT trong tài liệu là nhận xét dành cho thiết kế này; chưa phải kết quả thực nghiệm.
