# Sprite trang trí tiền đồn

Bộ này có 24 PNG nền trong suốt, chia thành 12 vật dụng quân đội trong `military/` và 12 mẫu cây, đá, cỏ, đất trong `nature/`. Các ảnh `military-preview.png` và `nature-preview.png` là bảng duyệt ở tỷ lệ 2×.

- **Quân đội:** thùng tiếp tế, thùng chắn cầu, hòm đạn mở, cụm thùng gỗ, bàn để súng, khay lựu đạn, bàn radio, bạt và túi đồ, cụm phuy, bao cát, hộp đồ nghề và cuộn cáp.
- **Địa hình:** hai tán cây lá rộng, tán thông, bụi cây, cặp đá, tảng đá, cụm sỏi, vụn marble, cỏ khô, lau sậy, mảng đất trống và mảng phù sa.

`sprites.json` ghi kích thước và tọa độ tâm từng PNG. Chọn file trong hai thư mục sprite để đưa sang Chosen assets. Khi đặt vào Godot, có thể dùng `Sprite2D` với `Texture Filter = Nearest`. Các ảnh ở thư mục này dùng để duyệt art, chưa có collider hay định nghĩa gameplay.

Ảnh nguồn do ImageGen tích hợp tạo theo palette concept map. File prompt nằm trong `source/`.
