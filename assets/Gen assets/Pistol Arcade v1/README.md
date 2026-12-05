# Pistol Arcade v1

Hai bộ sprite thử cho TopdownFlag. Mỗi bộ gồm `held.png`, `projectile.png` và `surface_impact.png`.

| Mẫu | PNG cầm tay | Góc trên trái trên khung tay 64 × 64 | Muzzle trên khung tay | Projectile | Va chạm một lượt |
|---|---|---|---|---|---|
| Standard | 5 × 11 | (29, 40) | (31, 51) | Viên chữ nhật vàng cam 11 × 5 px | Tia vuông, 107 ms |
| Energy | 7 × 13 | (28, 40) | (31, 53) | Tia elip xanh lõi trắng 9 × 5 px | Xung vòng xanh, 113 ms |

Art trên tay quay xuống (+Y). Projectile vẽ sang phải (+X). Sheet va chạm có ba ô 24 × 24 px theo chiều ngang, giữ điểm tiếp xúc ở (12, 12). Thời lượng từng frame và tọa độ có trong `sprite_layout.json`. Dùng Nearest cho các PNG. Khi thử lắp art cầm tay, để sprite súng ở trên sprite thân giống khung Hero gốc.
