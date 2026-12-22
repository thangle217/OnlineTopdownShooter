# TopdownFlag

Game cướp cờ góc nhìn từ trên xuống tại Outpost. Bản hiện tại chạy trận với bot trên máy người chơi. Mỗi trận kéo dài tối đa 10 phút, đội ghi 5 điểm trước sẽ thắng.

- **Chơi trên máy** — Mở project.godot trong Godot 4.7.2 và nhấn F5.
- **Chơi qua web** — Làm theo [hướng dẫn xuất game và chạy React, Express, SQLite](TopdownFlag-web/README.md). Sau khi đăng nhập, chơi hết trận để xem kết quả trong hồ sơ.
- **Đưa lên server** — Xem [lộ trình phát hành và multiplayer](docs/server-outpost.md).
- **Kiểm thử** — Chạy `npm ci` rồi `npm run check` trong TopdownFlag-web. Các bài kiểm thử Godot nằm trong tests/. Bản xuất Web dùng Compatibility và một luồng.
