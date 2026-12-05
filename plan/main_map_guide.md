# Outpost v4 trong Godot

**F5** chạy [outpost_playtest.tscn](../game/playtest/outpost_playtest.tscn). Scene này lắp [outpost_v4.tscn](../game/arena/outpost_v4.tscn), pawn, hai pistol, camera, HUD và dummy. Xem [hướng dẫn bản chơi thử](playtest_guide.md) nếu cần lần theo script.

| Thành phần | Cách xem và chỉnh |
| --- | --- |
| **Artwork** | Bản đồ **17.370 × 7.335** đơn vị world. Ảnh gốc **1.930 × 815 px** được chia thành tám Sprite2D liền nhau, mỗi sprite dùng scale **9×**, Nearest và z-index âm. Các ảnh nằm trong [Chosen assets → Outpost v4 Visuals](<../assets/Chosen assets from raw assets and gen assets/Outpost v4 Visuals/>). |
| **Walls / CoverCrates / Furniture / Bounds** | Các `StaticBody2D` với `CollisionShape2D` khớp vùng ảnh. Nodes nằm trên layer World. Mở scene map, chọn collider trong cây và chỉnh trong Inspector. Bật **Debug → Visible Collision Shapes** để thấy khi chơi. |
| **River** | Bốn `CollisionPolygon2D` nằm trên layer Deep Water. Pawn va với nước, đạn bay qua. Hai cầu và sân boss là ba đường đi bộ. |
| **Objectives / Crossings** | Các `Area2D` và `Marker2D` cho vùng đội, nộp cờ, bia cờ, spawn, boss và lối qua sông. Scene lưu hình và tọa độ. Phần luật cướp cờ và server sẽ gắn vào các mốc này sau. |
| **Điểm xuất phát chơi thử** | Scene playtest đặt Player ở `(1665, 558)`, dummy ở `(2520, 549)`. Đi sang phải để ra cổng trên base xanh. Đổi vị trí qua Inspector của các instance trong playtest. |

Ảnh nền chứa art của cờ, đồ đạc và các tường hiện tại. Khi dời một vật đã nằm trong nền, sửa phần ảnh lẫn collider. Khi thêm vật mới, dùng một scene riêng chứa sprite và collider. Xem [concept đã chỉnh nước/bờ đá](<../assets/Gen assets/TopdownFlag Wide Map Concepts/Outpost Expanded v4/blue-black-v4-playtest.png>).

Tuyến va chạm khác nhau được chọn bằng **Collision Mask**. Player đọc **World + Actors + Deep Water**. Gun đặt **Shot Collision Mask = World + Actors**. Nếu đổi kích thước bản đồ, cập nhật nhóm Bounds và giới hạn **Right / Bottom** của camera trong scene playtest cùng lúc.
