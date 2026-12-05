# Bộ tile xanh lá — giữ nguyên texture gốc

Thư mục này chứa 40 ảnh `Tile_01.png` đến `Tile_40.png`, cùng atlas `Tileset.png`, đổi từ tông tím sang tông xanh lá. Các ảnh giữ nguyên tên, kích thước, vị trí pixel, các sắc độ của texture và alpha. Ảnh gốc trong thư mục cha không bị sửa. Không sao chép file `.import`; Godot sẽ tự tạo dữ liệu import cho các ảnh mới.

- Tile: **32 × 32 pixel**.
- Atlas: **256 × 160**, gồm **8 cột × 5 hàng**.
- TileSet dùng ngay: **`GreenGround.tres`**, đã khai báo đủ 40 ô atlas.
- Báo cáo kiểm tra đổi màu: `recolor-check.json`.

Đổi màu bằng phép xoay hue của Piskel MCP, giữ nguyên saturation và value trong HSV, không vẽ lại texture. Bảng màu là ánh xạ một-một:

| Màu gốc | Màu xanh |
|---|---|
| `#714058` | `#4c7140` |
| `#8f5765` | `#578f57` |
| `#ab7377` | `#73ab7d` |
| `#3b063a` | `#2d3b06` |

## Dùng ngay trong scene chính hiện tại

Project đang dùng Godot 4.7 và renderer GL Compatibility. Scene chính là `res://scenes/world.tscn`. Resource đã được kiểm tra bằng Godot **4.7.2** trong project thử riêng: nạp được atlas, đủ 40 tile, TileMapLayer đặt được ô và không có physics layer cho sàn.

1. Mở `world.tscn`. Trong Scene tree, chọn node `World`, thêm **TileMapLayer**, đặt tên **Ground**. Dùng node này để vẽ nền; `TileSet` là bộ gạch mà node sử dụng.
2. Trong Inspector của `Ground`, giữ **Position = (0, 0)** và **Scale = (1, 1)**. Tìm **Texture > Filter**, chọn **Nearest** để pixel không bị mờ. Tìm **Z Index**, đặt **-10** để nền nằm dưới Player và các hộp.
3. Tại thuộc tính **Tile Set**, kéo file `GreenGround.tres` từ FileSystem vào, hoặc chọn **Load** rồi mở file này. Resource đã có Tile Size và Texture Region Size đều là **32 × 32**; không cần cắt atlas lại.
4. Trong scene hiện tại có **MeshInstance2D** đang làm nền xanh trơn. Tắt thuộc tính **Visible** của node đó để thấy nền tile mới. Giữ nguyên Player và các node box hiện có.
5. Chọn `Ground`, mở tab **TileMap** bên dưới editor. Trong atlas, chọn ô **(0, 0)** ở góc trái trên — tương ứng `Tile_01.png`. Dùng công cụ **Rectangle** kéo từ ô map **(0, 0)** đến **(39, 23)** để vẽ thử **40 cột × 24 hàng**; đó là vùng **1280 × 768 đơn vị world**, đủ phủ vùng nhìn ban đầu 1280 × 720.
6. Để nền đỡ lặp, chọn ba ô đầu hàng trên **(0, 0), (1, 0), (2, 0)**, bật **Randomization** và để **Scattering = 0**, rồi dùng Rectangle hoặc Paint. Godot sẽ chọn một trong ba tile cho mỗi ô; Scattering = 0 tránh bỏ trống ô.
7. **Ctrl+S**, nhấn **F6** chạy scene đang mở; **F5** chạy scene chính của project. Nếu không thấy nền, kiểm tra Visible/Enabled của Ground, Tile Set đã được gán, vị trí vùng vừa vẽ và MeshInstance2D cũ đã ẩn.

Không kéo giãn ảnh Tileset.png thành một Sprite2D khổng lồ để làm nền. Với TileMapLayer, bạn mở rộng map bằng cách vẽ thêm ô; tile vẫn giữ kích thước 32 × 32. Có thể điều chỉnh Camera2D/zoom khi cần thay đổi độ lớn hiển thị của cả world.

## Nếu muốn tự tạo TileSet để hiểu cách hoạt động

1. Thêm TileMapLayer và chọn **New TileSet** tại Tile Set trong Inspector.
2. Mở resource vừa tạo, đặt **Tile Size = (32, 32)** trước khi tạo atlas.
3. Mở tab **TileSet**, kéo **Green/Tileset.png** vào danh sách nguồn atlas và chấp nhận tạo tile tự động.
4. Chọn atlas source, kiểm tra **Texture Region Size = (32, 32)**, **Margins = (0, 0)**, **Separation = (0, 0)**. Để **Use Texture Padding** mặc định.
5. Lưu TileSet thành một file `.tres` riêng để nhiều layer/scene dùng chung. Khi dùng `GreenGround.tres` đã chuẩn bị thì bỏ qua các bước này.

Ô `Tile_NN` có tọa độ atlas: `x = (NN - 1) % 8`, `y = floor((NN - 1) / 8)`. Ví dụ `Tile_09` là `(0, 1)`, `Tile_13` là `(4, 1)`.

## Chia lớp khi phát triển map

```text
World
├── Ground          TileMapLayer, z_index = -10: nền chính
├── GroundDetails   TileMapLayer, z_index = -9: chi tiết nền
├── Walls           TileMapLayer: tường/vật cản có collision
├── Player
└── Các hộp/vật thể đang có
```

`GreenGround.tres` không có physics layer hay collision polygon: đây là nền để đi lên. Khi làm tường, hãy cấu hình collision cho các tile tường trên TileSet phù hợp; ảnh nền không tự sinh va chạm chỉ vì nhìn có cạnh đá. Tránh gán collision hình vuông cho toàn bộ các tile sàn, vì sẽ chặn người chơi.

Các tile viền và hố có vùng trong suốt. Nếu đặt chúng lên GroundDetails phía trên một lớp nền đã lấp kín, phần trong suốt vẫn lộ nền bên dưới. Để có khoảng trống thật trong hình ảnh, cần xóa/thay ô tương ứng trên Ground; hố chặn đường hay gây rơi là một quy tắc gameplay riêng.

Terrains/autotiling chưa được cấu hình trong resource này. Bạn vẫn vẽ mọi tile thủ công được. Chỉ dùng công cụ Terrain Connect sau khi đã khai báo terrain và các cạnh/góc cho atlas.

TileMapLayer với atlas PNG dùng được trong GL Compatibility/WebGL 2.0 và phù hợp để dựng nền. Không tạo một Sprite2D hoặc một scene riêng cho từng ô nền. Giữ số layer vừa đủ cho nền, chi tiết và vật cản.

Tài liệu chính thức:

- [Tạo TileSet và atlas](https://docs.godotengine.org/en/latest/tutorials/2d/using_tilesets.html)
- [Vẽ bằng TileMapLayer, nhiều layer và Randomization](https://docs.godotengine.org/en/latest/tutorials/2d/using_tilemaps.html)

Chỉ thêm bộ tile/resource/hướng dẫn mới; `world.tscn` và thiết lập project chưa bị chỉnh sửa.
