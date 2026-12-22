# TopdownFlag Web

Trang `/` giới thiệu bối cảnh Outpost, cảm hứng và luật Cướp cờ. Nút **Chơi ngay** mở `/play`, nơi người chơi có thể mở trận demo với bot, xem phím nhanh và bật toàn màn hình.

## Thiết kế landing page

Bản đầu dùng ảnh gameplay hai lần, chữ hệ thống và các thẻ hướng dẫn đồng dạng. Bản mới dùng key art để giới thiệu thế giới Outpost, mở sang phần địa hình tương tác rồi mới cho xem gameplay. Barlow Condensed tạo nhịp cho tiêu đề, Be Vietnam Pro dùng cho nội dung tiếng Việt. Chuyển động khi cuộn và khi rê chuột được giảm theo cài đặt của hệ điều hành.

- Venator dùng key art, tiêu đề lớn và nhịp sáng–tối rõ giữa các chương. [Case study Phenomenon Studio](https://phenomenonstudio.com/projects/venator-promo-site-for-a-futuristic-crypto-game)
- Star Seeker giữ màn mở đầu tập trung vào một khung cảnh và một hành động chính. [Thiết kế của Deividas Blažonis](https://dribbble.com/shots/27099174-Star-Seeker-5v5-Hero-Shooter-Game-Landing-Page-UI-UX-Design)
- ARC Raiders ưu tiên thế giới trò chơi, còn VALORANT dành từng phần cho cách chơi và các thành phần của game. [ARC Raiders](https://arcraiders.com/) · [VALORANT](https://playvalorant.com/en-us/)

### Ảnh minh họa Outpost

Hai ảnh được tạo bằng ImageGen tích hợp. Hero dùng `src/art/outpost-hero.webp` và biến thể dung lượng thấp `src/art/outpost-hero-small.webp`. Hình địa hình dùng `src/art/outpost-aerial.webp`.

<details>
<summary>Prompt tạo ảnh</summary>

**Hero**

Create a single cinematic 16:9 AAA video game key art background for an original indie capture-the-flag arena called Outpost. No text, no signs, no numbers, no logos, no typography, no UI. Intent: an evocative film still used as a website hero, visually striking at desktop scale. Setting: a remote brutalist floodgate outpost built in a narrow basalt ravine, post-industrial 1980s engineering, golden dry autumn grasses, old floodlights, concrete sluice towers and steel walkways. Camera below shoulder height with strong foreground-midground-background separation, 28mm anamorphic, broad dark sedimentary rock and quiet obscured empty space on the LEFT 40% for website typography. Bright soft cream sky above distant industrial buildings from the middle to the right. One masked adult flag runner in angular angular but grounded dark slate padded clothing, seen from behind, occupies the right third in medium wide framing, gripping a long pole with a single iconic large tattered burnt-orange flag snapping horizontally to the right. No weapons needed. Subject and flag contained in horizontal 56–88% area to survive responsive crop; flag stays inside frame. Weathered materials, believable small details, dramatic but readable, clouds of pale steam rising from floodgate on the right, natural late-afternoon side light, high-end practical cinematic production art, restrained grade of muted charcoal, olive-beige concrete and vermilion. Vogue editorial art direction, reliable anatomy, distinct silhouette and architectural geometry. Avoid lens effects, glowing HUDs, neon sci-fi, busy battlefield action, blood, vignette baked into the picture, plasticky rendering, illustration text. Compose LANDSCAPE.

**Địa hình**

Original cinematic video game environment matte painting, landscape 16:9, no typography, no UI, no logos, no marks. Show a near-overhead oblique aerial view from a low flying drone of a brutalist industrial concrete sluice outpost, two equipment yards on either bank of a near-black teal drainage channel, a single central narrow bridge joining the yards, abandoned sheds and rows of geometric barriers. Unmistakable shapes: bridge at exact horizontal center, empty western yard on center-left, distinct eastern concrete block on center-right, all visible. Large coherent composition like a handsome architecture photograph, large readable geometry, no people, no guns, no explosions. Dark wet concrete, dry ochre grass, a little grey steam at right edge only, patchy amber side sunlight and slate shadows. Grounded post-industrial Outpost location for a fictional indie 2D capture-the-flag game. Tactile matte surfaces, short perspective shadows, high detail where composition needs it, crisp center. Asset will be an interactive, tilting location visual on an editorial game website. Do not add interactive pin symbols, routes or key text, and do not create an infographic. Wide frame.

</details>

## Chạy local

Dùng Node.js 24 LTS và npm. Từ thư mục này chạy:

```powershell
npm install
npm run dev
```

Mở [website local](http://localhost:5173). Vite phục vụ React, Express phục vụ `/api` và tập tin game trên cổng 3001. Để chạy phiên bản build bằng Express:

```powershell
npm run build
npm start
```

Mở [website qua Express](http://localhost:3001).

## Chơi và lưu kết quả

Xuất Godot theo mục Cập nhật game bên dưới trước khi mở /play. Bản chạy cục bộ cần cả Express và bộ tệp Godot. Thư mục dist chỉ chứa giao diện React.

- Khách chọn Chơi thử để vào Outpost và xem kết quả ngay tại trang.
- Khi đăng nhập, mỗi lần vào trận sẽ được cấp mã lượt riêng. Hoàn thành trận sẽ lưu tỉ số và thời lượng vào SQLite rồi chuyển sang trang chi tiết. Hồ sơ chỉ tính những trận game đã hoàn thành.
- Nếu mất kết nối lúc lưu, giữ nguyên trang và bấm Thử lưu lại. Nếu phiên đã hết hạn, đăng nhập lại bằng đúng tài khoản ban đầu. Thoát trận giữa chừng sẽ không tính vào thống kê.
- Đường dẫn /play?mode=sample dùng riêng cho kiểm thử. Kết quả mẫu không tính trong hồ sơ.
- Express tự áp dụng migration khi khởi động. SQLite mặc định nằm trong data/topdownflag.sqlite. Dùng TOPDOWNFLAG_DB để chọn vị trí khác. Sau reverse proxy HTTPS, đặt TOPDOWNFLAG_ORIGIN bằng origin công khai của website.
- Bản hiện tại chạy trận đấu bot trên trình duyệt. Kết quả do máy người chơi báo chỉ dùng cho lịch sử cá nhân. Xem [lộ trình server](../docs/server-outpost.md) về trận nhiều người.

## Kiểm tra và phát hành

Chạy `npm ci` và `npm run check` trong thư mục web. Lệnh check chạy ESLint, test API với SQLite tạm và build React. Test kiểm tra phiên đăng nhập, quyền đọc và ghi lịch sử, lưu lại cùng kết quả, phân trang và khả năng mở lại dữ liệu sau khi khởi động lại Express.

GitHub Actions chạy các bước này khi push hoặc mở pull request. Workflow xuất Web Demo từ Godot 4.7.2, build image chứa cả Express và game, rồi kiểm tra API, trang đăng ký và tệp WASM trong container. Khi push vào `main`, GitHub Actions phát hành image đã kiểm tra lên GHCR theo tag commit và `latest`. [Workflow GitHub Actions](../.github/workflows/topdownflag-web.yml)

Image `ghcr.io/thangle217/onlinetopdownshooter-web` dùng cổng `3001`. Khi chạy trên máy chủ, gắn volume bền vững vào `/app/data` để giữ SQLite. Đặt `TOPDOWNFLAG_ORIGIN` theo tên miền HTTPS và chuyển tiếp yêu cầu qua reverse proxy tới cổng `3001`. [Tài liệu phát hành Docker image](https://docs.github.com/en/actions/tutorials/publish-packages/publish-docker-images)

## Cập nhật game

1. Dùng Godot 4.7.2 Standard và Web export template tương ứng. Từ thư mục gốc của repo, xuất preset **Web Demo** dạng release vào `TopdownFlag-web/public/game/index.html`. Giữ toàn bộ HTML, JS, WASM và PCK cùng thư mục.
2. Trong TopdownFlag-web chạy `npm run prepare:game` sau mỗi lần xuất để cài script giao tiếp. Git bỏ qua toàn bộ public/game/. Quy trình GitHub Actions tự thực hiện hai bước này.
3. Vào /play để thử tích hợp. Đường dẫn /game/index.html vẫn có nút Play riêng.

[Play.jsx](src/Play.jsx) tạo lượt, nạp iframe và chờ Godot sẵn sàng. [Script nhúng](src/outpost-bridge.js) và [WebRound](../game/playtest/web_round.gd) trao đổi sự kiện phiên bản 1 gồm ready, start, started, finished, left và error. Mỗi iframe dùng một runId. Khi chơi lại, website tạo lượt mới.
