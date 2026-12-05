# Coastal Terrain v1

Bộ tile top-down 32 × 32 px để xem thử cho TopdownFlag. Cát vàng mật ong, cỏ xanh lá và nước xanh ngọc có 16 biến thể nền mỗi loại. Có thêm 42 ô chuyển tiếp thẳng, cong, góc và chéo.

Trong Godot, thêm một TileMapLayer, gán `coastal_terrain.tres` vào **Tile Set** rồi đặt **Texture Filter** thành **Nearest**. TileSet này dùng để sơn tay. Giữ layer ở scale 1,1 nếu muốn một ô atlas chiếm 32 × 32 px trong world.

| Hàng atlas (đếm từ 0) | Nội dung |
|---|---|
| 0 | Cỏ, 16 ô |
| 1 | Cát, 16 ô |
| 2 | Nước, 16 ô |
| 3 | Cỏ → cát |
| 4 | Cát → nước |
| 5 | Cỏ → nước |

Ở các hàng chuyển tiếp, cột 1–14 là chỉ số nhị phân của bốn góc theo thứ tự trên trái, trên phải, dưới trái, dưới phải. 0 là loại đứng trước mũi tên, 1 là loại đứng sau. Ví dụ cột 3 là 0011, hai góc trên thuộc loại đầu và hai góc dưới thuộc loại sau. Chọn ô sao cho các góc trên cạnh chung khớp với ô kề. Với các vùng rộng, có thể dùng nút Randomization trong Godot và chỉ chọn các ô cùng một hàng nền. TileSet chứa art tĩnh, phần đi được và collision tiếp tục do scene map quyết định.

Ảnh nguồn tạo bằng ImageGen tích hợp trong Codex. Agent Sprite Forge kiểm tra atlas và các mối nối. Bài kiểm tra bổ sung kiểm tra 3.096 cặp cạnh hợp lệ, với độ chênh tối đa 3 trên 255 mỗi kênh màu.
