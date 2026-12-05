# Kế hoạch sản xuất TopdownFlag

Đích của đồ án là một trận CTF 5v5 chơi trên trình duyệt, có hai đội, bot cho phòng thử, toàn bộ danh mục item đã duyệt, boss, tank và Godot dedicated server. Bản thử đầu chỉ cần hai người vào cùng map, di chuyển, bắn, rơi đồ và ghi điểm. Khi vòng này chạy được qua mạng, mỗi nhóm nội dung tiếp theo sẽ đi qua cùng các bước tích hợp và kiểm thử.

[Luật gameplay](game_rules_v1.md) là nguồn cho quy tắc đã chốt. [Hướng dẫn map](main_map_guide.md) giải thích scene hiện có. [Hướng dẫn scene nhân vật](character_template_guide.md) giải thích cách đặt pivot, tay và nòng. Các mốc trong kế hoạch là đề xuất thứ tự. Bạn sẽ duyệt danh mục, art và thông số thử trước khi đưa chúng vào bản chính.

## Bài học từ các game đã phát hành

| Nguồn của đội phát triển | Áp dụng vào TopdownFlag | Cách kiểm tra |
|---|---|---|
| Riot thử giả thuyết về hướng tiếp cận bằng greybox. Với Split, vị trí giữa map từng hút quá nhiều giao tranh khỏi mục tiêu. [The Creation of Split](https://playvalorant.com/en-us/news/dev/the-creation-of-split/) | Doi cát và boss tạo lý do tranh giữa map. Giữ cờ là mục tiêu chiến thắng và đo bố cục trước khi trang trí. | Ghi thời gian từ spawn đến cờ, điểm giao tranh đầu, lượt dùng đường trên/giữa/dưới và lần bị giữ ở cửa căn cứ. Chạy lại khi có hai xác tank. |
| Blizzard mô tả CTF Blitz đặt cờ gần giữa để tăng nhịp. [Overwatch CTF Blitz](https://overwatch.blizzard.com/en-us/news/23896787/) | Dùng khoảng cách giữa FlagBase, cửa tường và CaptureZone để tinh chỉnh nhịp. Thử di chuyển một mốc mỗi lần để biết thay đổi đến từ đâu. | Tách thời gian chạy khỏi 5 giây giữ F. Đo cả hai phía và từng đường. |
| Respawn giảm tỷ lệ loot tier cao để lần tìm thấy đồ hiếm còn có giá trị. [Apex Legends — Marked](https://www.ea.com/games/apex-legends/apex-legends/news/marked-patch-notes) | Giữ bảng phase Area1/Area2 và drop rank đã chốt. Ghi log khi từng rank xuất hiện, ai nhặt và ở đâu. | Kiểm tra tần suất roll với seed, đo thời điểm có Rank 4/5 và ai kiểm soát đồ tốt. Tách log đồ boss khỏi điểm spawn thường. |
| Riot nhấn mạnh VFX phải diễn đạt hành động/trạng thái và giữ độ rõ trong giao tranh. [Riot — Visual Effects](https://www.riotgames.com/en/artedu/visual-effects) | Dùng hình dạng, màu, nhịp và âm thanh riêng cho báo trước, tác động và kết thúc. Ưu tiên cờ và vùng nguy hiểm khi hiệu ứng chồng nhau. | Pause trước, đúng và sau lúc ảnh hưởng có hiệu lực. So mép chỉ báo với vùng gameplay ở tỷ lệ chơi thật. |
| VALORANT mô phỏng có thẩm quyền ở server, kết hợp dự đoán cục bộ và sửa theo kết quả server. [Riot — Netcode](https://www.riotgames.com/en/news/peeking-valorants-netcode) · [Hit registration](https://playvalorant.com/en-gb/news/dev/the-state-of-hit-registration/) | Server xử lý input và gửi trạng thái ngay từ bản mẫu. Nội suy người chơi từ xa, rồi thử dự đoán và đối soát pawn local khi có số đo đường truyền. | Ghi RTT, khoảng cách sửa vị trí, thời lượng tick và dung lượng snapshot. Chọn tick rate dựa trên số đo của game này. |

## Code, art và mạng nối với nhau thế nào

| Thành phần | Trách nhiệm | Ví dụ |
|---|---|---|
| **Definition** (Godot Resource) | Thông số và ID dùng chung. Inspector là nơi chỉnh dữ liệu. | GunDefinition có family, tier, dropRank, băng đạn, chu kỳ bắn và visual ID. SpellDefinition có rarity, nhắm mục tiêu, thời gian niệm và hiệu ứng. |
| **Dữ liệu trong trận** | Mỗi pawn, item và phiên có trạng thái riêng. | GunInstance giữ ammo. ItemDrop giữ vị trí, phiên bản và payload. MatchParticipant giữ team/stats qua lần hồi sinh pawn. |
| **Scene gameplay** | Hình học và điểm gắn các thực thể trong map. | Collider tường, FlagBase, CaptureZone, spawn, vị trí ghế tank và gốc đặt vùng hiệu ứng. |
| **Scene hiển thị** | Tra visual ID để chọn sprite, pose, icon, VFX và SFX. | CharacterView thay da/pose; wheel đọc slot/stack; pickup vẽ icon hoặc sprite và vòng chung. |
| **Server** | Duy trì trạng thái trận và quyết định kết quả theo tick. | Kiểm tra người gửi, khoảng cách, ammo, cooldown, hit, cờ, phase và đồng hồ. Gửi snapshot trạng thái và event đã xác nhận. |
| **Client Web** | Đọc input, vẽ UI và thế giới. | Nội suy pawn từ xa, vẽ đạn/tia lóe, cập nhật wheel theo dữ liệu nhận được, phát âm thanh bằng event ID. |

Khi reload, thay số đạn của GunInstance. GunDefinition vẫn dùng chung giữa những khẩu cùng mẫu và giữa các trận. Dùng ID ổn định để dữ liệu gameplay và art có thể cập nhật độc lập. [Godot — Resources](https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html)

**Một lần bấm bắn.** Client gửi hướng ngắm và input → server tìm pawn của phiên gửi, kiểm tra gun instance và tạo ShotSpec → mô phỏng đạn/hit và trừ ammo → gửi kết quả. Client dùng mã khẩu và sự kiện để đặt recoil, tia lóe tại Muzzle, âm thanh và hit marker. Marker miệng súng được hiệu chỉnh cùng art. Một trigger shotgun có nhiều pellet và một cue âm thanh.

**Một lần nhặt rồi ném grenade.** Player gửi tương tác với drop ID → server kiểm tra khoảng cách và ô trống rồi chuyển payload vào stack → world drop và wheel cập nhật theo xác nhận. Khi ném, server mô phỏng đường bay, fuse và vùng tác động. Client tra grenade ID để đổi hình cầm tay sang hình bay, nằm đất và hiệu ứng nổ hoặc khói.

## Danh mục asset và tiêu chí hoàn thành

Khi bắt đầu nội dung, tạo bảng catalog với một hàng cho mỗi item hoặc biến thể. Ghi ID, family, tier/rarity, rank, pose, icon, hình cầm, hình bay/rơi, VFX/SFX, nguồn/quyền dùng và tình trạng. Đi theo bốn bước **Phác → Duyệt ở 1× → Tích hợp → Thử trong bản Web**. Mỗi item phải có một kết quả thử hoàn chỉnh từ lúc xuất hiện trên map đến lúc được sử dụng.

| Nhóm | Art và scene | Gameplay và phép thử |
|---|---|---|
| **Hai mẫu nhân vật** | Hai skin overhead cùng tỷ lệ thân. Tạo pose tay rỗng cho pistol, rifle, SMG, shotgun, sniper, melee, grenade và cast theo nhu cầu. Dùng chung pose khi hai tay khớp grip. Kiểm tra ma trận hai skin × mỗi khẩu × các góc xoay chính, cả hai màu đội. | CharacterView lắp body, hai tay, weapon, in-front layer và Muzzle. Hai skin chạy với cùng footprint. Đổi slot, đổi pose, xoay và recoil vẫn khớp canvas. |
| **Mỗi khẩu súng** | Icon loadout, sprite cầm, hình dưới đất; grip chính/phụ, muzzle, recoil/reload theo family. Biến thể khác silhouette cần kiểm tra ảnh và anchor riêng. | Dùng chung ammo, reload, cadence, đạn và hit. Projectile có tốc độ; hitscan cho mẫu phù hợp về sau. Kiểm tra shotgun, tường, bounce/pierce và ammo qua swap/drop. |
| **Mỗi thẻ phép** | Minh họa mặt thẻ, crop wheel, dấu niệm, báo tầm/vùng, cue áp dụng và hết hạn. Thử trước một hiệu ứng lên pawn và một hiệu ứng vùng. | Chọn mục tiêu → niệm → kiểm tra → commit → trừ một thẻ. Thử chết giữa niệm, hết stack, ưu tiên hiệu ứng mạnh nhất, bất tử và cờ khi tàng hình. |
| **Mỗi grenade** | Icon, hình trên tay, sprite lúc ném/bay, sprite nằm đất, cue đếm, nổ hoặc khói. Làm silhouette dễ phân biệt ở 1×. | Equip → ném → bay/nảy → fuse → tác động. Làm mẫu nổ và khói trước. Chốt khói ảnh hưởng tầm nhìn thế nào, thử self-damage và nhiều vùng tác động cùng lúc. |
| **Mỗi melee** | Icon, hình cầm/đất, pose, đường vung, cue thời điểm chạm và hiệu ứng chuột phải nếu có. | Wind-up/active/recovery theo definition. Kiểm tra đa mục tiêu, hướng, chướng ngại, mỗi mục tiêu nhận đúng số hit thiết kế, và vùng đánh trùng chỉ báo. |
| **Pickup cho mọi item** | Sprite riêng hoặc crop dễ đọc, vòng theo category/rank, cue tương tác và túi đầy. Kiểm tra trên grass, sand và water. | Phân biệt natural drop, player drop và boss drop. Kiểm tra hai người tranh một món, reroll đồng thời pickup, xử lý stack dư, swap và cooldown khi điểm thực sự trống. |
| **Tank và xác tank** | Sprite thân/tháp tách rời, dấu hiệu phe/ghế, các mức hư hại, khói, đạn game, nổ và xác giữ vùng che. | Ngồi lái và ngồi ngắm riêng, đổi ghế, eject khi disconnect/nổ, từ chối người mang cờ. Reload 3s, spawn một lần mỗi phe. Thử vụ nổ gây damage theo vùng, collision xác và impulse đẩy xác. |
| **Boss gorilla** | Duyệt asset overhead có sẵn, tỷ lệ, tay/vũ khí, cue hành động, trúng, quay về, chết và HUD hồi sinh. | Aggro và vùng phản ứng, chọn mục tiêu, leash, Returning regen, boss Rank 4/5, xuất hiện phase2b và hồi sinh 120s. Thử đường chạy cờ khi boss còn sống. |
| **Cờ, môi trường, HUD** | Art cờ trên bia, mang, rơi; chú thích minimap, capture progress, hiệu ứng hồi sinh, màn hình lobby/score/results/reconnect; art nền và props theo lớp. | Thử capture cùng tick, hết giờ, reset, modifier TeamArea, bố cục khi có đầy đủ hiệu ứng và thiếu/mất kết nối. |

Giữ file Piskel có layer để sửa pixel, giữ PNG xuất cho Godot và lưu pivot, grip, muzzle trong Resource. Sprite Forge có thể đóng gói PNG đã duyệt sang atlas/SpriteFrames. Các hiệu ứng có vùng phải được đo ở đúng tỷ lệ, cùng với collider hoặc phạm vi của luật game. [Hướng dẫn scene nhân vật](character_template_guide.md)

## Các mốc triển khai

| Mốc | Việc làm | Điều kiện qua mốc |
|---|---|---|
| **0. Map và sandbox** | Dựng terrain, tường, biên, hai căn cứ, 10 spawn, hai CaptureZone, hai FlagBase và BossSpawn. Chạy bằng pawn cục bộ. | F5 chạy được. Kiểm tra bề rộng cửa, khoảng trống tại cờ/spawn và đường đi. Duyệt quy tắc qua sông và tỷ lệ trước khi trang trí. |
| **1. Một asset hoàn chỉnh đi qua mọi lớp** | Chốt catalog v1, tên ID, thư mục nguồn và output. Ghép một skin, một pose, một khẩu, một icon, một pickup, một VFX/SFX. Dựng skin thứ hai cùng canvas. | Đổi art trong Inspector, xoay thử và xác nhận cầm đúng. Có ví dụ hoàn chỉnh làm mẫu cho các khẩu về sau. |
| **2. Hai trình duyệt cùng map** | Tạo entry point headless và Web, WebSocketMultiplayerPeer, phòng thử. Cấp peer, spawn pawn, gửi input có sequence, server di chuyển và gửi snapshot. | Hai tab thấy nhau, giống nhau khi va tường. Đóng tab dọn input. Tab vào trễ nhận đúng trạng thái ban đầu. |
| **3. Một trận CTF trọn vòng** | Waiting → Countdown → Playing → Results. Thêm cờ, capture, điểm, thời gian, một khẩu, damage, respawn và một drop. Gắn HUD tối thiểu. | Hai tab ghi điểm, chết, hồi sinh và đồng ý kết quả. Test giữ F, hủy, cờ nhà chưa về, chết mang cờ, hai đội cùng đạt điểm thứ 5 và hết giờ. |
| **4. Loot, loadout và đủ art súng/nhân vật** | Hoàn thiện catalog 5 family, các tier và ma trận pose. Cài loadout, wheel cơ bản, bảng phase, điểm spawn và timer. | Tranh nhặt chỉ chuyển payload một lần. Ammo giữ qua swap/drop. Cùng loại có thể sang ô khác khi stack đầy. Thử roll, đổi phase, reroll 60s, cooldown 10–25s, đồ từ người chơi hết hạn 180s. |
| **5. Phép, grenade và melee** | Làm một đại diện mỗi kiểu rồi mở rộng toàn catalog. Gắn các hiệu ứng, thao tác wheel/click/drag và HUD. | Mỗi món đi đủ từ spawn qua equip đến áp tác động và dọn. Kiểm tra wheel khóa fire/use, đầy slot, cast bị ngắt, miễn nhiễm và nhiều hiệu ứng cùng lúc. |
| **6. Boss và tank** | Tích hợp phase2b, boss AI, hai bãi tank, điều khiển xe và xác. Chỉnh nơi loot, cover và đường phụ theo thử nghiệm. | Boss respawn đúng, tank sinh một lần/phe. Thử đủ hai ghế, disconnect, mang cờ và hai xác xe ở những điểm hẹp. |
| **7. Phòng, bot, reconnect và UI** | Thêm 3 bot/phe ở chế độ thử, xếp đội, thay bot khi có người, session reconnect, reset trận và HUD đầy đủ. | Join giữa trận, hồi đúng pawn, hết hạn giải phóng chỗ và thả đồ/cờ đúng một lần. Hai phòng chạy độc lập về roster, score, phase và timer. |
| **8. Web build và server thử** | Export Web và Linux headless. Thử local rồi đưa lên VPS. Web phát HTML/WASM/PCK qua HTTPS, proxy WSS đến Godot. Đo tải đầu, FPS, tick, RTT và bandwidth. | Có người từ mạng khác chơi xong trận. Thử đủ 10 client, rớt mạng, nhiều hiệu ứng. Lưu lệnh chạy, log, phiên bản build và cách quay lại build trước. |
| **9. Cân bằng và bàn giao** | Tổng hợp số đo map, combat, loot và âm thanh. Chỉnh theo từng nhóm, kiểm tra lại, viết cách chơi và cách chạy hai bản. | Chạy lặp các tình huống đã chốt, dọn asset nháp khỏi export và bàn giao catalog với checklist. |

## Server và kiểm thử Web

1. **Local.** Một tiến trình Godot headless, hai bản Web. Ghi log theo peer, room, tick. Input là yêu cầu, event là điều đã xảy ra một lần, snapshot là trạng thái mới nhất. Dữ liệu trận nằm trong RAM. Tính việc lưu lâu khi cần tài khoản hoặc lịch sử.
2. **Mô phỏng.** Dùng cùng map và collider ở client/server. Bước vật lý chạy đều, snapshot có thể thưa hơn. Thử di chuyển theo xác nhận của server và nội suy hình ảnh trước, sau đó đo tác dụng của prediction/reconciliation. WebSocket qua TCP có thể khiến cập nhật mới chờ gói trước, nên cần kiểm tra tốc độ gửi và độ lớn gói. [Godot — Multiplayer](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html) · [WebSockets](https://docs.godotengine.org/en/stable/tutorials/networking/websocket.html)
3. **Quyền quyết định.** Server tra từ peer tới session, tới participant và pawn. Client gửi input và ID mục tiêu. Server quyết định vị trí, damage, đồ, cờ, phase, thời gian và kết quả. Khi vào trễ/reconnect gửi snapshot đầy đủ và mốc thời gian. Client chỉ nhận những phần dữ liệu mà nó được xem, gồm các stack riêng của mình.
4. **Triển khai.** Giữ Compatibility/WebGL 2.0. Dùng một VPS chạy web và tiến trình game độc lập trong bản thử. Đo CPU, RAM, lưu lượng và tick khi đủ 10 client trước khi tăng số phòng. [Godot — Web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) · [Dedicated server](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_dedicated_servers.html)
5. **Hình và âm thanh.** Dùng atlas nearest, giới hạn số projectile/VFX đang hoạt động, lượng particle và lớp trong suốt chồng nhau. Giữ Sample cho SFX thông thường. Đo polyphony ở pha đông người và ưu tiên âm báo cờ/cảnh báo. Thử Stream ở nguồn có yêu cầu tính năng âm thanh cụ thể. [Hướng dẫn audio của project](web_audio_guidelines.md)

## Việc thực hành của hai bên

| Nhóm | Mình làm mẫu và giải thích | Bạn duyệt và thực hành |
|---|---|---|
| Map | Chỉ TileSet, collider, Marker2D và số đo đường. | Sơn lại một đoạn bờ, dịch một marker, bật collision debug, thử hai đường về cờ. |
| Art và pose | Làm mẫu một skin và một khẩu. Chỉ pivot, grip, muzzle, lớp tay và tỷ lệ art. | Căn một khẩu thuộc family khác trong Inspector, chỉnh một frame Piskel rồi import lại. |
| Item và VFX/SFX | Đưa một definition từ icon qua pickup đến tác động. Chỉ mốc animation nào phát hiệu ứng và mốc nào server áp luật. | Thêm một biến thể catalog, thay icon hoặc cue cảnh báo và thử ở cả hai đội. |
| Gameplay | Vẽ luồng input → xác thực → đổi trạng thái → event. Chỉ cách đọc log và sửa thông số. | Đổi một giá trị trong Inspector, dự đoán kết quả rồi F5, tái hiện một tình huống biên. |
| Mạng | Chỉ lệnh chạy Web/headless, cách xem RTT, tick và test reconnect. | Mở hai tab, rời/vào lại một tab, quan sát pawn và đối chiếu log với màn hình. |

Mỗi mốc bàn giao kèm scene/script liên quan, vị trí chỉnh dữ liệu trong Inspector, một thao tác thực hành và các trường hợp đã thử. Các quyết định đầu tiên cần duyệt là luật qua sông, hai skin, danh mục item v1 và các pose phải tách riêng. Chốt aggro boss, lifetime BossDrop, kích thước tank, ngưỡng khói, sàn tốc độ và ngân sách VFX/SFX sau khi có bản thử đủ để đo.
