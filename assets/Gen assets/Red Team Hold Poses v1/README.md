# Red Team Hold Poses v1

Năm khung tay rỗng cho nhân vật đội đỏ trong TopdownFlag. Hình gốc để thử thiết kế trang phục được tạo bằng ImageGen. Năm PNG cuối được chỉnh trực tiếp trên lưới pixel của các khung Hero tương ứng.

- Canvas 64 × 64 px. Pivot thân ở (32, 32), hướng gốc xuống dưới (+Y).
- Dùng cùng WeaponMount và cùng offsets như Hero. `mount_profiles.json` ghi tọa độ góc trên trái của sprite súng trong canvas 64 × 64 cho từng dáng.
- Chất liệu khăn trùm đỏ gạch, mặt nạ vải và giáp xám than. Các pixel da tay theo mẫu được giữ để hình nắm súng khớp ở cả năm dáng.
- Rifle và MachineGun dùng chung dáng tay trong bộ gốc. Hai tên file cho phép chọn riêng theo loại vũ khí.
- PNG lưu ở tỷ lệ 1×. Dùng Nearest trong Godot để giữ mép pixel.
