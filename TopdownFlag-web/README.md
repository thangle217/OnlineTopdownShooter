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

## Chạy thử tuần 2

1. Mở `/register`, tạo tài khoản với mật khẩu tối thiểu 12 ký tự. Sau khi đăng ký, website đưa bạn vào hồ sơ.
2. Chọn **Chạy trận mẫu** rồi **Bắt đầu trận mẫu**. Website tạo lượt `started` và hiển thị tỉ số mẫu Xanh 2–1 Đỏ.
3. Chọn **Lưu kết quả mẫu**. API chốt lượt thành `finished` và website mở trang chi tiết. Từ **Xem lịch sử**, bạn có thể mở lại trận sau khi tải lại trang hoặc đăng nhập lại.

Express tự áp dụng migration khi khởi động. SQLite mặc định đặt tại `data/topdownflag.sqlite`. Có thể đặt `TOPDOWNFLAG_DB` thành đường dẫn riêng để thử nghiệm với cơ sở dữ liệu khác. Khi triển khai qua HTTPS sau reverse proxy, đặt `TOPDOWNFLAG_ORIGIN` thành origin công khai của website.

Các endpoint tài khoản, trận và thống kê nằm dưới `/api`. API tạo trận nhận thêm trường tùy chọn `source` với giá trị `sample` hoặc `game`. Trận mẫu được gắn nhãn trong lịch sử và được tính trong thống kê tuần 2. [Kế hoạch triển khai](../TopdownFlag-Web-Plan.md)

Phần lưu mật khẩu dùng scrypt, phiên đăng nhập dùng cookie HttpOnly và SQLite lưu mã băm của token phiên. [OWASP Password Storage](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html#scrypt) · [OWASP Session Management](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html)

## Kiểm tra và phát hành

Chạy `npm ci` và `npm run check` trong thư mục web. Lệnh check chạy ESLint, test API với SQLite tạm và build React. Test kiểm tra phiên đăng nhập, quyền đọc và ghi lịch sử, lưu lại cùng kết quả, phân trang và khả năng mở lại dữ liệu sau khi khởi động lại Express.

GitHub Actions chạy các bước này khi push hoặc mở pull request. Workflow xuất Web Demo từ Godot 4.7.2, build image chứa cả Express và game, rồi kiểm tra API, trang đăng ký và tệp WASM trong container. Khi push vào `main`, GitHub Actions phát hành image đã kiểm tra lên GHCR theo tag commit và `latest`. [Workflow GitHub Actions](../.github/workflows/topdownflag-web.yml)

Image `ghcr.io/thientran06/onlinetopdownshooter-web` dùng cổng `3001`. Khi chạy trên máy chủ, gắn volume bền vững vào `/app/data` để giữ SQLite. Đặt `TOPDOWNFLAG_ORIGIN` theo tên miền HTTPS và chuyển tiếp yêu cầu qua reverse proxy tới cổng `3001`. [Tài liệu phát hành Docker image](https://docs.github.com/en/actions/tutorials/publish-packages/publish-docker-images)

## Cập nhật game

Bản tích hợp ban đầu được xuất từ commit [4e4ab49](https://github.com/thangle217/OnlineTopdownShooter/commit/4e4ab49).

1. Mở [OnlineTopdownShooter](https://github.com/thangle217/OnlineTopdownShooter) bằng Godot 4.7.2 Standard có Web export templates tương ứng.
2. Xuất preset **Web Demo** dạng release vào `public/game/index.html`. Giữ toàn bộ tệp JS, WASM và PCK cùng thư mục với HTML.
3. Chạy `npm run prepare:game`. Lệnh nối trạng thái tải xong và lỗi tải của Godot với trang chơi. Bản game xuất có thể tạo lại và được bỏ qua trong Git.

Nút **Chơi thử** tải iframe theo yêu cầu và dùng vòng đời trận sẵn có của Web Demo. Tuần 2 dùng dữ liệu mẫu để chạy luồng lưu kết quả. Tuần 3 nối sự kiện kết thúc trận từ Godot.
