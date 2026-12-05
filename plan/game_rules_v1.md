# TopdownFlag — luật và kiến trúc phiên bản 1

Cập nhật: 07/11/2026. Nguồn ưu tiên: các câu trả lời của người thiết kế trong chat đến ngày này. Tài liệu này thay phần luật còn giả định trong `system_review_draft.md` và `dropped_items_draft.drawio`. Sơ đồ tổng mới: `class_diagram_v2.drawio`.

Đây là bản đặc tả thiết kế; chưa phải các tính năng đã được lập trình hoặc kiểm chứng hiệu năng. Bao gồm câu trả lời bổ sung ngày 07/11: cho phép nhiều stack cùng loại ở các ô khác nhau; vụ nổ tank gây damage lên cả hai đội. Những giả định triển khai còn lại được ghi riêng.

## 1. Trận, đội và thời gian

- Hai đội đỏ/xanh, mỗi đội tối đa 5 người tham gia, tính cả bot và chỗ được giữ khi reconnect.
- Thắng ngay khi đạt 5 capture được server công nhận; thời lượng tối đa 600 giây, không tính countdown lobby.
- Hết giờ: so điểm, bằng điểm thì hòa. Capture chưa hoàn thành không được thêm thời gian.
- Capture đồng thời: so thời điểm hoàn thành trên server; nếu cả hai đội đạt điểm thứ 5 cùng server tick thì hòa. Không tin timestamp client để chốt kết quả.
- Điểm, phase, inventory, damage, spawn, bot và physics gameplay do server quyết định.
- TeamDefinition đỏ/xanh được dùng lại; MatchTeam là trạng thái mới theo trận, gồm score và roster. Không mang điểm trận cũ sang trận mới.

## 2. Phòng, người chơi, bot và reconnect

- GameRoom có trạng thái Waiting, Countdown, Playing, Results. Countdown 10 giây.
- Chế độ thường: cần ít nhất 2 người mỗi đội để bắt đầu countdown; thiếu điều kiện thì hủy và quay về Waiting.
- Chế độ Playtest hiện tại: mỗi bên có 3 bot; người thật đầu tiên vào kích hoạt countdown. Không có người thật thì bot không tự khởi động trận.
- Người mới vào phòng đang chơi nếu còn chỗ hoặc có bot có thể thay; xếp đội theo luật cân bằng số người. Không đổi đội giữa trận.
- Người thật thay bot: xử lý cờ/đồ của bot trước khi loại pawn, người mới xuất hiện ở căn cứ với súng mặc định. Đây là phương án đã được đồng ý ở lượt trước.
- MatchParticipant giữ danh tính trong trận, team, stats, trạng thái kết nối, deadline reconnect. PlayerPawn là thực thể hiện diện trong map; dữ liệu không tồn tại xuyên cái chết như Health/Loadout nằm ở pawn.
- Disconnect: xóa toàn bộ input còn giữ, hủy capture/cast chưa commit, đưa ra khỏi tank ngay, giữ pawn hiện tại AFK. Nếu đang giữ cờ thì vẫn giữ cờ. Vẫn nhận damage/chết/hồi sinh.
- Chọn **reconnectGrace = 60 giây** làm cấu hình ban đầu theo điều kiện người thiết kế đặt: không có phí riêng theo từng chỗ giữ nhưng vẫn có chi phí CPU/RAM và đồng bộ của pawn đứng yên. Chưa có benchmark để hứa không ảnh hưởng hiệu năng; sau khi đo có thể nâng lên 120 giây. Không tạo thêm dummy pawn.
- Reconnect trong hạn: nhận lại đúng MatchParticipant/pawn của mình bằng định danh phiên được server xác thực; không tạo bản sao hoặc xếp đội mới. Không dùng tên hiển thị làm bằng chứng nhận lại nhân vật.
- Hết hạn: thả cờ và đồ trước khi xóa pawn, giải phóng slot. Giữ lại record thống kê cần cho bảng kết quả, không giữ pawn AFK vô hạn.
- Người thật cuối cùng bấm rời: reset phòng. Người thật cuối cùng disconnect: chờ grace rồi reset nếu không ai reconnect/vào phòng. Pawn AFK không được tính thành một kết nối người thật còn hoạt động.
- Khi reset: xóa trận cũ, timers, projectile, drops, tank/wreck, boss và tiến độ; dựng lại roster bot theo chế độ thử nghiệm.

## 3. Cờ và capture

- Mỗi đội có một Flag và một FlagBase (bia gắn) trước TeamArea, không nằm trong TeamArea.
- Flag chỉ có AtBase, Carried, Dropped. Capture/return là sự kiện, không phải trạng thái bổ sung.
- Mỗi pawn tối đa 1 cờ, kể cả cờ nhà hay cờ địch; cờ không chiếm slot loadout.
- Tương tác gần cờ rơi để mang lên. Cả hai đội đều có thể mang cờ đó vì mục đích tương ứng.
- Mang cờ nhà: +15% tốc chạy. Mang cờ địch: không bị trừ tốc chạy chỉ vì đang mang cờ.
- Người mang bất kỳ cờ nào không được lên tank; vị trí/cờ hiển thị cho mọi người qua minimap và chỉ hướng trên màn hình. Tàng hình không giấu cờ hay các marker này.
- Chết: thả cờ tại vị trí chết; disconnect chưa hết hạn không tự thả. Không có timer tự trả cờ.
- Người mang cờ nhà đến FlagBase nhà thì cờ snap lên bia. Chạm cờ rơi ngoài map không làm cờ tự bay về.
- Pick/drop cờ có cooldown 2 giây trên người vừa thực hiện; không khóa toàn bộ người khác nhặt cờ rơi.
- CaptureZone là vùng tròn nhỏ trong TeamArea. Không yêu cầu cờ nhà phải AtBase để nộp cờ địch.
- Giữ F 5 giây để capture; vẫn được bắn và dùng item nhưng không giữ tiến độ nếu di chuyển.
- Nhả F, bấm di chuyển, chết, thả cờ, disconnect, teleport hoặc bị đẩy khỏi vị trí hợp lệ: hủy channel và lần sau tính lại từ 0. Damage đơn thuần không hủy.
- Hoàn thành: tăng điểm đội cướp, tăng tiến độ Area1 đội để lọt; chỉ trả cờ đã được nộp về FlagBase chủ sở hữu. Không reset người chơi, đồ, máu hoặc cờ còn lại.
- Server phải bảo đảm vị trí thả có thể tiếp cận. Nếu gặp lỗi rơi ngoài map, đưa tới vị trí hợp lệ gần nhất; đây là xử lý lỗi vị trí, không phải timer tự về.

## 4. Các vùng và hiệu ứng

- Trong TeamArea nhà: giảm trực tiếp 20% damage nhận từ mọi nguồn hợp lệ.
- Trong TeamArea địch: -15% movement speed; không còn debuff outgoing damage.
- Hồi sinh có Invulnerable tối đa 5 giây, miễn damage và mọi hiệu ứng gameplay từ ngoài. Bắn, đánh cận chiến, dùng thẻ hoặc nhặt cờ sẽ xóa bất tử trước khi thực hiện hành động đó.
- Hiệu ứng môi trường cần được đánh giá lại sau khi hết bất tử; không để việc bỏ qua buff/debuff trong lúc bất tử làm mất vĩnh viễn hiệu ứng của vùng đang đứng.
- Một ActiveEffect cho mỗi effectGroup. Apply hiệu ứng mạnh hơn: thay hiệu ứng hiện tại và dùng duration của hiệu ứng mạnh mới. Hiệu ứng yếu hơn bị bỏ qua; không lưu hàng đợi để hồi lại sau khi hiệu ứng mạnh hết.
- **Diễn giải triển khai ban đầu:** hiệu ứng ngang sức không refresh duration; có thể đổi qua cấu hình nếu người thiết kế muốn. Sau khi hiệu ứng hết, một apply mới có thể có hiệu lực.
- Buff có lợi áp dụng cùng quy tắc strongest-wins/no-fallback. Hiệu ứng liên tục do vùng/cờ còn tồn tại có thể apply lại khi điều kiện được đánh giá lại; không khôi phục spell yếu đã bị bỏ qua.
- Tốc độ có sàn tối thiểu theo cấu hình. Các nhóm khác nhau không bị gộp thành một nhóm; buff tốc chạy, slow và resistance là các nhóm riêng.
- Hồi máu trực tiếp, damage, knockback và trạng thái điều khiển không nên được mặc định đồng nhất thành status effect có duration; immunity vẫn phải kiểm tra ở nơi áp dụng tác động tương ứng.

## 5. Damage và vũ khí

- Player có cùng maxHealth; boss/tank có giá trị cao hơn qua cấu hình. Chưa có armor riêng.
- DamageContext: sourceEntityId, creditedParticipantId, sourceTeamId, damageKind, rawAmount, hitPosition, actionId. Không suy ra team bằng màu sprite.
- Bình thường không friendly fire lên player khác; có self-damage từ lựu đạn và một số vụ nổ như đạn tank.
- Tank sống nhận damage từ cả hai đội, kể cả đội sở hữu. Đây là ngoại lệ theo loại mục tiêu, không bật friendly fire toàn bộ lên player.
- Tank nổ là nguồn damage riêng: người ngồi trong bị văng ra và nhận damage chính; vùng quanh tank nhận damage nhỏ hơn. **Đã chốt:** sát thương lan tác động lên cả hai đội, kể cả đồng đội đứng ngoài tank. Damage của vụ nổ này có ngoại lệ với luật no-friendly-fire, vẫn kiểm tra bất tử và resistance.
- Kiểm tra bất tử, quyền gây damage, resistance và attribution trên server. Resistance nhà tính theo vị trí target khi nhận hit; tank damage và player damage không dùng chung mọi điều kiện theo team.
- Súng thường dùng projectile có tốc độ bay; laser có thể dùng hitscan về sau. Đây là hai cách xử lý hit khác nhau. Shotgun phát nhiều pellet trong một trigger.
- Thuộc tính đạn như bounce/pierce lấy từ ShotSpec tại lúc tạo phát bắn; không đọc lại súng đang cầm sau khi projectile đã bay.
- Melee có thể trúng nhiều mục tiêu; thao tác chuột phải tùy từng loại.
- Mỗi GunInstance có magazineAmmo và reserveAmmo riêng; đổi/nhặt/drop không reset ammo. Không nhặt ammo riêng, không gộp đạn giữa hai khẩu.
- Reload: loaded = min(magSize - magazineAmmo, reserveAmmo); chuyển đúng loaded từ reserve sang magazine.
- Gun/melee swap bằng F khi đang equip đúng loại slot: giao dịch chuyển item mới vào, item cũ ra đất, giữ nguyên runtime của cả hai.
- Khi chết, rơi toàn bộ loadout và cờ, không nhân đôi đồ. Tiêu hao trong stack rơi từng món quantity=1. Hồi sinh sau 10 giây tại điểm ngẫu nhiên hợp lệ trong TeamArea.
- Súng hồi sinh theo phase0a..4a có tier [1,1,2,3,4]. Năm mẫu súng là cấu hình, người thiết kế có thể thay. Chỉ cập nhật khi respawn, không đổi khẩu đang được cầm giữa đời sống.

## 6. Loadout, stack và wheel

- Slot 1/2 là súng, slot 3 melee, slot 4 hộp thẻ 5 ô, slot 5 hộp lựu đạn 4 ô.
- Stack tối đa mặc định hiện tại **3** cho từng loại thẻ/lựu đạn; maxStack nằm trong ItemDefinition để chỉnh từng món về sau. Các loại/biến thể khác nhau không stack chung.
- **Đã chốt:** một loại đã đầy 3 được tạo stack thứ hai ở ô trống. allowRepeatedTypeStacks=true. Khi nhặt, tìm các stack cùng loại còn chỗ trước, rồi mới cấp ô trống; một loại có thể chiếm nhiều ô nhưng tổng số ô vẫn là 5/4.
- Nhặt ưu tiên stack tương thích còn chỗ, rồi ô trống theo policy; đầy thì từ chối phần không nhận được, giữ phần dư trên đất. Cooldown điểm spawn chỉ bắt đầu khi item gắn với điểm đó thực sự được lấy hết.
- Nhặt thẻ đầu tiên sẽ chọn thẻ đó. Nhặt loại mới sau đó không thay lựa chọn hiện tại nếu nó còn hợp lệ. Hết stack đang chọn thì chọn ô còn đồ tiếp theo; hộp rỗng thì không dùng được.
- Wheel là UI client, không giữ authoritative inventory. Chuột phải **nhấn một lần** mở wheel và khóa use/fire của chuột trái trên thế giới; vẫn di chuyển được.
- Hover ô: sáng/phóng to; click chuột trái xác nhận chọn và hiện phản hồi lock. Chọn không tự dùng thẻ.
- Kéo chuột trái ra vùng drop ngoài wheel: thả toàn stack. Shift + kéo chuột trái: thả đúng 1 món; số còn lại/ô trống cập nhật theo kết quả server.
- **Mặc định thao tác triển khai:** chuột phải lần nữa hoặc Esc đóng; click chọn giữ wheel mở để có thể chỉnh tiếp. Đổi main slot đóng wheel và giữ lựa chọn đã xác nhận trước khi đổi.
- Drag không đồng thời bị hiểu là click chọn hoặc cast. UI có trạng thái Closed/Open/Dragging, và chờ xác nhận giao dịch trước khi trừ quantity.
- Spell dùng một thẻ khi cast thành công, không dùng mana. Chết khi cast chưa commit thì không tiêu hao, thẻ đó rơi cùng đồ. Thi triển cụ thể theo definition từng thẻ.

## 7. Spawn và tiến độ loot

### 7.1. Các thang độc lập

- gunTier: 1–4; spell rarityStars: theo từng thẻ; dropRank chung: 1–5.
- Spawn chọn category trước: Gun 40%, SpellCard 30%, Grenade 20%, Melee 10%; sau đó chọn rank theo LootProfile rồi chọn item đúng category/rank.
- Trong cùng ô category×rank, dùng itemWeight; khi chưa có trọng số riêng dùng cùng trọng số. Phải kiểm tra ma trận category×rank, không chỉ có item ở mỗi rank.
- Ô trống ở giai đoạn test: ItemPlaceholder ghi category và rank. Không âm thầm roll lại làm lệch xác suất. Cách sử dụng placeholder không là nội dung gameplay phát hành.

### 7.2. Area1 — riêng từng đội

Phase theo số capture đã để lọt; chỉ đội bị ghi điểm tăng. Không giảm phase.

| Phase | Rank1 | Rank2 | Rank3 | Rank4 | Rank5 |
|---|---:|---:|---:|---:|---:|
| 0a | 70 | 30 | 0 | 0 | 0 |
| 1a | 30 | 70 | 0 | 0 | 0 |
| 2a | 30 | 50 | 20 | 0 | 0 |
| 3a | 0 | 60 | 30 | 10 | 0 |
| 4a | 0 | 20 | 60 | 20 | 0 |

### 7.3. Area2 — chung toàn trận

| Phase | Điều kiện OR; chọn phase cao nhất | Rank1 | Rank2 | Rank3 | Rank4 | Rank5 |
|---|---|---:|---:|---:|---:|---:|
| 0b | Bắt đầu | 0 | 50 | 50 | 0 | 0 |
| 1b | min(score) >= 1 OR max(score) >= 2 OR elapsed >= 120s | 0 | 20 | 50 | 30 | 0 |
| 2b | min(score) >= 2 OR max(score) >= 3 OR elapsed >= 300s | 0 | 0 | 45 | 45 | 10 |
| 3b | min(score) >= 3 OR max(score) >= 4 OR elapsed >= 480s | 0 | 0 | 0 | 70 | 30 |

Trận kết thúc thì không kích hoạt thêm sự kiện spawn vì mốc vừa đạt. Đổi phase không biến đổi đồ đang đất ngay lập tức; các spawn/reroll kế tiếp dùng phase mới.

### 7.4. ItemDropLocation và lifetime

- Điểm cố định thuộc LootArea; mỗi điểm gắn tối đa 1 natural ItemDrop.
- Trạng thái Occupied hoặc Cooldown (Initializing chỉ là khởi tạo kỹ thuật).
- Bắt đầu trận: spawn item đầu tiên.
- Occupied quá 60 giây chưa ai nhặt: thay item bằng kết quả roll mới tại cùng điểm, theo phase hiện tại; reset tuổi reroll. Vẫn là Occupied, không chạy cooldown 10–25s.
- Nhặt hết item tại điểm: clear spawnedDropId, lấy một lần random cooldown trong [10,25] giây, chuyển Cooldown. Hết hạn thì spawn mới.
- Item người chơi drop/swap/chết rơi: origin=PlayerDrop, hết hạn sau **180 giây**; không gắn hoặc khóa slot natural spawn.
- BossDrop: giữ origin riêng; lifetime chưa được chốt riêng, cấu hình được. Không tự coi đã xác nhận chung lifetime 180s cho boss.
- Pickup, reroll và despawn đồng thời được serialize trên server theo entity/version để không mất hoặc nhân đôi item.
- World ItemDrop khác ItemPayload trong loadout. Payload được chuyển quyền sở hữu, không copy ammo/quantity. ItemDefinition là dữ liệu dùng chung, không bị sửa ammo trong lúc chơi.

## 8. Boss và tank

### Boss

- Bắt đầu có khi Area2 đạt phase2b. Tối đa một boss đang sống; không có boss từ đầu.
- Chết rơi 1 item rank4 + 1 item rank5 từ cùng catalog chung, ai cũng nhặt được. Boss roll rank được cố định bởi reward, không roll lại rank theo profile của Area2.
- Chờ 120 giây kể từ chết để respawn; HUD mọi client hiển thị countdown dựa trên respawnAt server, không đồng bộ một số đếm giảm theo từng frame.
- Aggro thường chọn kẻ vào vùng; người bắn từ xa nhưng còn trong vùng phản ứng lớn cũng có thể thành mục tiêu. Chọn người gây damage cao trong cửa sổ gần đây, đánh giá theo chu kỳ để tránh đổi liên tục.
- Vượt leash radius hoặc không có target hợp lệ 5 giây: bắt đầu Returning, hồi máu mạnh ngay, ngừng chọn mục tiêu trên đường về.
- Returning vẫn nhận damage, có thể bị giết nếu damage vượt regen. Không reset timer respawn vì bắt đầu Returning; chỉ bắt đầu timer khi boss chết.

### Tank

- Mỗi đội được sinh một tank một lần khi phase2b mở; bãi sinh ngoài TeamArea, lệch bia cờ/cửa ra vào. Không sinh thêm khi respawn boss.
- Hai TankSeat cố định Driver/Gunner, mỗi ghế 0..1 người. Mỗi pawn tối đa một ghế; chỉ đội sở hữu lên được; không mang cờ; đổi ghế chỉ khi ghế kia trống.
- Driver có thể di chuyển một mình, Gunner có thể ngắm/bắn một mình. Một đạn mỗi lần, reload 3 giây, reserve không giới hạn.
- Người disconnect bị đưa ra khỏi xe ngay; giữ pawn AFK ở vị trí xuống xe hợp lệ.
- Alive nhận damage cả hai đội. Client hiển thị các mức hư hại/khói dựa trên health ratio; các ngưỡng cụ thể là cấu hình.
- Chết: eject occupants, tạo TankExplosion damage context, chuyển Wreck. Ghế khóa vĩnh viễn; xác giữ collision che đạn và chặn di chuyển đến hết trận.
- Explosive impulse có thể đẩy wreck của cả hai đội; lực nhỏ, xử lý authority server. Damage lên wreck không làm nó phát nổ lần nữa.
- Bản đồ có nhiều đường thiết yếu; cần kiểm tra kích thước, collision và khả năng đẩy xác thực tế, không chỉ dựa vào giả định hai xác luôn đẩy ra được.

## 9. Web, âm thanh và đồ họa

- Hướng đã đồng ý: GDScript, Compatibility/WebGL2, client web + Godot dedicated server, WebSocket/WSS cho bản đầu. Không dùng ENet-only cho bản trình duyệt.
- Web phát file game; server chạy trận headless. Âm thanh/hình ảnh phát ở client, server gửi sự kiện/ID/vị trí, không phát âm thanh trên headless server.
- Giữ Playback Type web mặc định Sample cho SFX thông thường. Nhiều tiếng chồng nhau là bài toán polyphony/voice budget, không tự đòi Stream.
- Chỉ dùng Stream ở nguồn cần AudioEffects, procedural audio hoặc tính năng không hoạt động đúng ở Sample sau khi kiểm tra. Stream single-thread có thể tăng latency; đo trên bản web trước khi chuyển mặc định toàn project.
- Một trigger shotgun phát một gunshot cue, không phát một tiếng cho mỗi pellet. EventId giúp tránh phát hai lần từ prediction và server echo.
- Xem `web_audio_guidelines.md` và `AGENTS.md` trong project để giữ tiêu chí tương thích trong các lần triển khai tiếp theo.

## 10. Cách đọc sơ đồ và phạm vi triển khai

- Các trang là các góc nhìn của cùng một mô hình; box ghi «ref» lặp lại để tham chiếu, không là class trùng trong code.
- Hình thoi đặc ở phía sở hữu vòng đời; nét liền là association; nét đứt là dependency; tam giác rỗng hướng tới kiểu cha.
- ItemDefinition/Resource có thể dùng chung nhiều trận; ItemPayload và các entity runtime có owner cụ thể. Một payload không đồng thời ở đất và loadout.
- Class diagram là mô hình trách nhiệm, không yêu cầu mỗi box thành autoload hoặc một Node. Dữ liệu nhẹ có thể dùng Resource/RefCounted; UI là scene; Node mạng chỉ truyền ID/dữ liệu được phép, không gửi nguyên object runtime qua RPC.
- Các chỉ số chưa có số cụ thể được đưa vào definition/config; chưa cần tạo thêm class cho từng khẩu súng, từng thẻ hoặc từng phase.

## 11. Các mặc định triển khai và tham số chưa ấn định

1. Hiệu ứng ngang sức không refresh; wheel đóng bằng RMB/Esc và giữ mở sau khi chọn: mặc định triển khai được nêu rõ, có thể sửa.
2. Lifetime BossDrop chưa có số riêng được chốt; tách khỏi PlayerDrop 180s.
3. Các trị số maxHealth, regen boss, aggro radii, sàn tốc độ, ngưỡng khói tank và voice cap là dữ liệu cân bằng, không cần đổi quan hệ class khi chỉnh.

## Nguồn kỹ thuật đã kiểm tra

- https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html
- https://docs.godotengine.org/en/stable/tutorials/audio/audio_streams.html
- https://docs.godotengine.org/en/stable/classes/class_audiostreamplayer.html
- https://docs.godotengine.org/en/stable/classes/class_audiostreamplayer2d.html
- https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html
