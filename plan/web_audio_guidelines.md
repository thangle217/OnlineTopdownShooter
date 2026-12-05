# WebGL2 và âm thanh — hướng triển khai TopdownFlag

Cập nhật 07/11/2026. Tài liệu hướng dẫn, chưa phải kết quả benchmark hoặc tính năng đã triển khai.

## Kết luận âm thanh ban đầu

Giữ web Playback Type là **Sample** cho tiếng súng, đạn va chạm, bước chân, nổ, UI và các clip SFX thông thường. Việc nhiều tiếng chồng nhau không yêu cầu đổi sang Stream. Godot hỗ trợ polyphony; max_polyphony mặc định 1 trên một AudioStreamPlayer có thể cắt tiếng cũ khi phát tiếp. Để các emitter có vị trí khác nhau phát cùng lúc, dùng pool player phù hợp hoặc các emitter riêng thay vì đổi vị trí của một player duy nhất.

Stream là đường xử lý âm thanh của Godot, không đồng nghĩa tải âm thanh qua mạng hoặc tự động có khả năng chồng âm tốt hơn. Dùng nó cho nguồn cần AudioEffects/reverb/procedural audio hoặc tính năng bị hạn chế ở Sample. Chuyển theo từng nguồn trước; Stream single-thread có thể tăng độ trễ, cần kiểm tra web thực tế. Nhạc nền không mặc nhiên cần Stream chỉ vì file dài; định dạng/giải mã tài nguyên và Playback Type là hai lựa chọn cần phân biệt.

Nếu sau này gameplay cần lọc âm khi bị hiệu ứng, ducking hoặc bus effects phức tạp, kiểm tra khả năng xử lý bằng Sample, clip đã bake hiệu ứng hoặc Stream cho nguồn đó. Không hứa một limiter/compressor bus sẽ xử lý cả các nguồn Sample vì AudioEffects trên đường Sample bị giới hạn.

## AudioManager đề xuất

- SoundCueDefinition: cueId, clip/variants, category, playbackType override, priority, maxVoices, hearingDistance, baseVolume.
- AudioManager.playCue(cueId, worldPosition, actionId); releaseVoice(); selectVoiceToSteal(); onUserGesture().
- Pool voices theo emitter/khoảng cách; giới hạn tổng và theo loại, ưu tiên súng của mình/cờ/cảnh báo quan trọng hơn bước chân xa. Các mức voice cap là cấu hình thử nghiệm, không phải số đã đo là tối ưu.
- Cull âm ngoài khoảng nghe trước khi phát; không phát một voice cho mỗi pellet shotgun hay mỗi tick damage.
- Deduplicate cùng actionId nếu client đã phát dự đoán rồi lại nhận server echo. Shot bị server từ chối cần được xử lý ở quy trình prediction, không phát tiếp vô hạn.
- Biến thể clip, volume/pitch vừa phải để tránh lặp; kiểm tra hỗ trợ trên trình duyệt mục tiêu. Giảm clipping bằng chuẩn hóa clip, gain và giới hạn voice, không chỉ tăng âm lượng rồi thêm effects.
- Có một thao tác Play/Start của người dùng để khởi tạo âm thanh theo hạn chế autoplay của trình duyệt.
- AudioStreamPlayer cho UI/nhạc không định vị; AudioStreamPlayer2D cho SFX cần hướng/khoảng cách. Kiểm tra positional audio ở Sample trên bản web; nếu có lỗi, chỉ đổi nguồn liên quan hoặc dùng hướng/volume do client tính.
- Server headless chỉ phát gameplay event cho client; không chạy phần phát âm thanh.

## Đồ họa ưu tiên cho bản đầu

| Hạng mục | Hướng dùng |
|---|---|
| Nhân vật, vũ khí, boss, tank | Sprite/AnimatedSprite2D, texture atlas; chỉ cần client hiển thị. |
| Map | TileMapLayer/sprite atlas, collision đơn giản; tránh một node riêng cho mọi chi tiết trang trí. |
| Khói tank, muzzle flash, nổ | Sprite animation ngắn trước; particle số lượng có giới hạn sau khi đo. |
| Tàng hình, flash trúng đạn | CanvasItem shader/alpha đơn giản, giữ đúng khả năng nhìn thấy cờ/marker. |
| Ánh sáng/bóng | Có thể tương thích nhưng phải giới hạn số lượng/phạm vi và đo; không mặc định thêm đèn/bóng cho từng viên đạn. |
| Blur toàn màn hình, distortion, glow | Kiểm tra hỗ trợ phiên bản và đo overdraw/bandwidth; có phương án tắt ở cấu hình thấp. Không coi mọi glow đều không tương thích Compatibility. |

Không dùng compute shader/RenderingDevice hoặc hiệu ứng chỉ có Forward+/Mobile cho tính năng bắt buộc của client web. Shader CanvasItem vẫn cần chạy thử trên WebGL2; chạy được trên desktop Compatibility chưa đủ chứng minh tương thích trình duyệt.

CPUParticles có chi phí CPU, GPU particles có yêu cầu hỗ trợ riêng; không đổi qua CPU rồi mặc định cho là rẻ hơn. Kiểm tra loại node và Godot version cụ thể trước khi quyết định.

## Khi thêm asset hoặc hiệu ứng mới

1. Xác định nó có hỗ trợ Compatibility và WebGL2 trong phiên bản Godot đang dùng không.
2. Phân biệt **không hỗ trợ** với **hỗ trợ nhưng có thể tốn tài nguyên**; cảnh báo đúng trường hợp cụ thể.
3. Kiểm tra texture memory, texture kích thước lớn, trong suốt/overdraw, số light/particle, số physics body và số node.
4. Chạy bản web trong trình duyệt mục tiêu, gồm cảnh đông player/projectile/drop và nhiều âm cùng lúc; đo frame time và audio latency, không chỉ FPS trung bình.
5. Nếu phải bật threads: kiểm tra hosting/cross-origin isolation và audio latency; không tự bật chỉ để chữa một hiệu ứng chưa được đo.
6. Cảnh báo người dùng trước khi nhận một asset có yêu cầu không tương thích hoặc trước thay đổi tốn kém rõ ràng. Khi chưa có benchmark, ghi là rủi ro cần đo, không kết luận chắc chắn sẽ lag.

## Tài liệu gốc

- [Web export và audio playback](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)
- [Audio streams / Playback Type](https://docs.godotengine.org/en/stable/tutorials/audio/audio_streams.html)
- [AudioStreamPlayer và max_polyphony](https://docs.godotengine.org/en/stable/classes/class_audiostreamplayer.html)
- [AudioStreamPlayer2D](https://docs.godotengine.org/en/stable/classes/class_audiostreamplayer2d.html)
- [So sánh renderer](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)
