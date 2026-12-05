# TopdownFlag — Bộ 12 Prop Quân Đội Tối Giản 1 Mặt

- **Nguồn tạo (`art_source`):** `code` (`code-drawn, no image model`) — vẽ từ SVG portable qua `agent-sprite-forge` (`codeart2d/scripts/svg_render.py`, backend `chrome`, zoom `4x`).
- **Phong cách:** Nhìn thẳng 90° từ trên xuống (1 mặt duy nhất), mảng màu phẳng gọn + viền tối `#12171e` ăn khớp với nền `Outpost v4 Minimal` và sàn căn cứ Blue-Black.
- **Kiểm tra QA:** Tất cả 12 SVG đều vượt qua `svg_render.py lint --profile portable --compile` (exit 0).

## Danh sách 12 prop

| ID | Kích thước PNG | Loại va chạm | Gợi ý đặt trong map |
|---|---|---|---|
| `military-rug-olive` | 256×176 | Đi qua (`walkable`) | Lót sàn khu Spawn / chỉ huy |
| `military-rug-tactical` | 256×176 | Đi qua (`walkable`) | Lót sàn doanh trại / hành lang base |
| `military-cot` | 224×128 | Cản (`solid`) | Giường xếp dọc mép ngoài căn cứ |
| `sleeping-mat-pack` | 192×128 | Đi qua (`walkable`) | Chiếu ngủ + balo gần khu Spawn |
| `command-map-table` | 256×176 | Cản (`solid`) | Bàn sa bàn chỉ huy cạnh vòng Capture |
| `footlocker-bench` | 208×120 | Cản (`solid`) | Rương + băng ghế dọc tường trước base |
| `weapon-rack` | 224×104 | Cản (`solid`) | Giá súng áp tường trong căn cứ |
| `medkit-station` | 160×128 | Cản (`solid`) | Trạm y tế gần cửa ra vào |
| `field-generator` | 192×144 | Cản (`solid`) | Máy phát điện ở góc tường base |
| `ammo-pallet` | 192×160 | Cản (`solid`) | Pallet thùng đạn dọc mép ngoài base |
| `comms-radar-dish` | 176×176 | Cản (`solid`) | Đĩa radar ở góc tường căn cứ |
| `gate-barrier` | 224×96 | Cản (`solid`) | Thanh chắn trang trí hai bên rìa cổng |

## Cách đưa vào map khi bạn đã chọn xong

1. Mở `military-decor-preview.png` và `map-context-preview.png` để lựa món ưng ý.
2. Copy các file `.png` đã chọn từ `props/` sang `assets/Chosen assets from raw assets and gen assets/`.
3. Trong `game/arena/outpost_v4_minimal.tscn`, có thể tắt `MinimalVisuals → Draw Furniture Placeholders` rồi đặt `Sprite2D` (hoặc `StaticBody2D` + `Sprite2D` + `CollisionShape2D` cho món `solid`).
