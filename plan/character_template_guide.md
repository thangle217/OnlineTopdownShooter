# Scene nhân vật dùng chung, đổi skin và súng bằng dữ liệu

Mục tiêu: dùng chung scene nhân vật cho player, bot và các skin; thay hình nhân vật, dáng tay và hình súng mà vẫn giữ cấu trúc node. Các hình mới cần cấu hình pivot và điểm cầm phù hợp, đặc biệt khi kích thước PNG khác nhau.

## Những gì đã kiểm tra trong bộ asset của bạn

Thư mục gốc là `res://assets/Raw downloaded assets/craftpix-000123-tds-modern-pixel-game-kit/tds-modern-hero-weapons-and-props/`.

| Thư mục | Ảnh nhân vật dùng để lắp súng | Súng rời | Kích thước súng |
|---|---|---|---|
| Hero_Rifle | Hero_Rifle_Empty.png | Rifle.png | 4×13 |
| Hero_Pistol | Hero_Pistol_Empty.png | Pistol.png | 3×9 |
| Hero_MachineGun | Hero_MachineGun_Empty.png | MachineGun.png | 9×13 |
| Hero_Flamethrower | Hero_Flamethrower_Empty.png | Flamethrower.png | 16×33 |
| Hero_GrenadeLauncher | Hero_GrenadeLauncher_Empty.png | Grenade Launcher.png | 10×36 |

Các ảnh nhân vật trên đều **64×64**. `Empty` đã có đầu/thân/tay ghép trong cùng một PNG; nó chỉ bỏ phần súng. Marker2D đặt vị trí gắn súng, không di chuyển được các pixel tay đã vẽ sẵn trong ảnh.

Rifle và MachineGun có ảnh Empty giống nhau sau khi bỏ qua RGB của pixel hoàn toàn trong suốt. Vì vậy chúng có thể dùng chung một dáng tay `rifle`, dù súng khác kích thước. Các dáng còn lại có hình Empty khác; nên lưu preset tương ứng.

## Cấu trúc scene

Tạo `character_view.tscn` với root **Node2D**, đặt tên `CharacterView`:

```text
CharacterView                 Node2D; texture_filter = Nearest
└── AimPivot                  Node2D; tâm quay/ngắm
    └── ArtSpace              Node2D; Rotation Degrees = -90
        ├── BodyPose          Sprite2D; Z Index = 0
        └── WeaponMount       Marker2D; Z Index = 1
            └── WeaponArt     Node2D; hiệu chỉnh hướng riêng của ảnh súng
                ├── Gun       Sprite2D
                └── Muzzle    Marker2D; đầu nòng/điểm sinh đạn
```

Sau đó tạo `character_template.tscn`:

```text
CharacterTemplate             CharacterBody2D
├── CollisionShape2D
└── CharacterView             instance của character_view.tscn
```

Giữ Scale của actor là `(1,1)` lúc căn. Nếu cần phóng hình, có thể scale `CharacterView` đồng đều; kích thước collision được chỉnh riêng theo gameplay. Các tọa độ trong hướng dẫn là pixel gốc, trước khi scale.

Body, dáng tay và súng nằm chung dưới AimPivot nên chúng quay cùng nhau. Root CharacterBody2D giữ phần di chuyển/va chạm. Node2D truyền phép quay/di chuyển cho node con; Marker2D là điểm đánh dấu có dấu cộng trong editor: [Node2D](https://docs.godotengine.org/en/latest/classes/class_node2d.html), [Marker2D](https://docs.godotengine.org/en/latest/classes/class_marker2d.html).

Asset này hướng xuống dưới theo trục **+Y**. `look_at()` lại đưa trục **+X** về phía mục tiêu. Vì vậy đặt `ArtSpace.rotation_degrees = -90` một lần; cả body và súng bên trong vẫn được căn theo hình gốc hướng xuống.

## Làm mẫu Rifle trước

1. Gán `Hero_Rifle_Empty.png` cho `BodyPose`. Đặt **Centered = Off**, **Position = (-32,-32)**. Tọa độ `(32,32)` trên PNG trở thành tâm `(0,0)` của ArtSpace.
2. Gán `Rifle.png` cho `Gun`, đặt **Centered = Off**. Giữ `WeaponArt` ở `(0,0)`, Rotation `0`, Scale `(1,1)`.
3. Đặt **WeaponMount.position = (-3,8)**.
4. Đặt **Gun.position = (-2,-3)**. Đây là âm của điểm cầm được chọn trên PNG súng: **grip_px = (2,3)**.
5. Đặt **Muzzle.position = (0,10)**. Nó được tính bằng `muzzle_px - grip_px`, với điểm đầu nòng `(2,13)` nằm ngay ngoài mép dưới của PNG 4×13.
6. Đặt Texture Filter của CharacterView thành **Nearest**. Giữ Gun nằm trên BodyPose theo Z Index như sơ đồ: với các ảnh của bộ này, thứ tự đó khớp ảnh mẫu.

Kết quả vị trí góc trên-trái của súng là:

```text
WeaponMount.position + Gun.position
= (-3,8) + (-2,-3)
= (-5,5)                  so với tâm nhân vật
= (27,37)                 nếu tính từ góc trên-trái ảnh nhân vật 64×64
```

Đây là vị trí đã ráp khớp hoàn toàn với `Hero_Rifle.png` của bộ asset. Không dùng ảnh Hero_Rifle.png làm BodyPose rồi lắp thêm súng, vì ảnh đó đã chứa súng.

## Bảng vị trí mẫu đã đo từ asset

Điều kiện: BodyPose ở `(-32,-32)`, cả hai Sprite2D tắt Centered, không scale riêng súng, ảnh súng hướng xuống. Cột dưới là vị trí của **góc trên-trái ảnh súng**, không phải điểm Grip.

| Mẫu | Góc trên-trái súng trong ảnh nhân vật 64×64 | Góc trên-trái súng so với tâm ArtSpace | Thứ tự tốt nhất | Đối chiếu ảnh có súng |
|---|---|---|---|---|
| Rifle | (27,37) | (-5,5) | súng trên body | khớp hoàn toàn |
| Pistol | (30,40) | (-2,8) | súng trên body | khớp hoàn toàn |
| MachineGun | (23,38) | (-9,6) | súng trên body | khớp hoàn toàn |
| Flamethrower | (23,19) | (-9,-13) | súng trên body | khác 2 pixel nhìn thấy |
| GrenadeLauncher | (20,15) | (-12,-17) | súng trên body | khác 2 pixel nhìn thấy |

Phép so sánh bỏ qua RGB của pixel alpha=0. Hai mẫu cuối có sai khác nhỏ trong art nên đây là tọa độ xuất phát tốt; kiểm tra tay/viền ở zoom cao nếu cần khớp chính xác tuyệt đối.

Ví dụ **MachineGun có thể giữ WeaponMount=(-3,8) như Rifle**, nhưng dùng `grip_px=(6,2)`, nên `Gun.position=(-6,-2)`. Tổng là `(-9,6)` như bảng. Đây là cách một dáng tay dùng được với nhiều hình súng khác kích thước.

## Lưu dữ liệu để dùng cùng scene

Tách ba nhóm dữ liệu:

- **Skin nhân vật**: danh sách các dáng Empty mà skin đó hỗ trợ.
- **Dáng cầm của skin**: ảnh Empty, pivot của ảnh và vị trí/rotation của WeaponMount trong hệ tọa độ nhân vật.
- **Hình súng**: texture, dáng cầm yêu cầu, grip_px, muzzle_px và góc hiệu chỉnh ảnh súng.

Godot Resource phù hợp cho dữ liệu cấu hình dùng lại, có thể tạo và lưu `.tres` trong Inspector: [Resources](https://docs.godotengine.org/en/latest/tutorials/scripting/resources.html).

Các script dưới là mã mẫu để bạn tự tạo file tương ứng. Chúng chỉ quản lý hình và hướng ngắm, không thay hệ thống súng/đạn/loadout hay điều khiển mạng.

### `hold_pose_preset.gd`

```gdscript
class_name HoldPosePreset
extends Resource

@export var id: StringName = &"rifle"
@export var body_texture: Texture2D
@export var body_pivot_px := Vector2(32, 32)
@export var mount_position := Vector2(-3, 8)
@export var mount_rotation_degrees := 0.0
```

### `character_skin.gd`

```gdscript
class_name CharacterSkin
extends Resource

@export var poses: Array[HoldPosePreset] = []

func get_pose(id: StringName) -> HoldPosePreset:
    for pose in poses:
        if pose != null and pose.id == id:
            return pose
    return null
```

### `weapon_visual_preset.gd`

```gdscript
class_name WeaponVisualPreset
extends Resource

@export var texture: Texture2D
@export var pose_id: StringName = &"rifle"
@export var grip_px := Vector2(2, 3)
@export var muzzle_px := Vector2(2, 13)
@export var art_rotation_degrees := 0.0
```

`art_rotation_degrees=0` cho bộ hình đang hướng xuống này. Nếu một hình súng mới hướng sang phải, đặt góc hiệu chỉnh +90 để đưa hướng +X của nó về +Y trong ArtSpace; vị trí grip và muzzle vẫn được nhập theo PNG gốc.

### `character_view.gd` — gắn vào root CharacterView

```gdscript
extends Node2D

@export var skin: CharacterSkin
@export var weapon_visual: WeaponVisualPreset

@onready var aim_pivot: Node2D = $AimPivot
@onready var body_pose: Sprite2D = $AimPivot/ArtSpace/BodyPose
@onready var weapon_mount: Marker2D = $AimPivot/ArtSpace/WeaponMount
@onready var weapon_art: Node2D = $AimPivot/ArtSpace/WeaponMount/WeaponArt
@onready var gun_sprite: Sprite2D = $AimPivot/ArtSpace/WeaponMount/WeaponArt/Gun
@onready var muzzle: Marker2D = $AimPivot/ArtSpace/WeaponMount/WeaponArt/Muzzle

func _ready() -> void:
    apply_visuals()

func apply_visuals() -> void:
    if skin == null or weapon_visual == null:
        return
    var pose := skin.get_pose(weapon_visual.pose_id)
    if pose == null:
        body_pose.visible = false
        weapon_mount.visible = false
        push_warning("Skin thiếu dáng cầm: %s" % weapon_visual.pose_id)
        return

    body_pose.visible = true
    weapon_mount.visible = true
    body_pose.texture = pose.body_texture
    body_pose.centered = false
    body_pose.position = -pose.body_pivot_px
    weapon_mount.position = pose.mount_position
    weapon_mount.rotation_degrees = pose.mount_rotation_degrees
    weapon_art.rotation_degrees = weapon_visual.art_rotation_degrees
    gun_sprite.texture = weapon_visual.texture
    gun_sprite.centered = false
    gun_sprite.position = -weapon_visual.grip_px
    muzzle.position = weapon_visual.muzzle_px - weapon_visual.grip_px

func equip_visual(value: WeaponVisualPreset) -> void:
    weapon_visual = value
    if is_node_ready():
        apply_visuals()

func set_skin(value: CharacterSkin) -> void:
    skin = value
    if is_node_ready():
        apply_visuals()

func aim_at(world_target: Vector2) -> void:
    if aim_pivot.global_position.distance_squared_to(world_target) > 0.001:
        aim_pivot.look_at(world_target)

func get_muzzle_position() -> Vector2:
    return muzzle.global_position
```

Script cập nhật khi chạy scene hoặc khi gọi các hàm trên; nó không tự chạy trong editor. Lúc căn hình lần đầu, chỉnh trực tiếp các node như ví dụ Rifle. Khi lưu preset xong, chạy thử để kiểm tra bộ dữ liệu.

Tạo các Resource trong Inspector sau khi đã lưu các script `class_name` và để Godot nhận diện chúng:

1. Tạo HoldPosePreset, chọn `Hero_Rifle_Empty.png`, giữ pivot `(32,32)`, mount `(-3,8)`, id `rifle`. Lưu `hero_rifle_pose.tres`.
2. Tạo CharacterSkin, thêm preset đó vào mảng `poses`. Lưu `hero_skin.tres`.
3. Tạo WeaponVisualPreset cho Rifle: texture Rifle.png, pose_id `rifle`, grip `(2,3)`, muzzle `(2,13)`. Lưu `rifle_visual.tres`.
4. Gán skin và weapon_visual vào CharacterView. Chạy thử.
5. Tạo `machinegun_visual.tres`, vẫn pose_id `rifle`, texture MachineGun.png, grip `(6,2)`. Đặt muzzle bằng cách xem đúng đầu nòng trên hình MachineGun; một mốc thử dọc trục nòng là `(6,13)`.
6. Thêm các pose khác và weapon visual tương ứng. Khi thêm nhân vật mới, tạo một CharacterSkin mới với bộ hình/pivot/mount của nhân vật đó; tiếp tục instance cùng CharacterTemplate.

Các Resource được dùng chung. Khi recoil hoặc ngắm, thay transform của các node trong instance; không sửa `pose.mount_position` hay texture trong Resource để làm chuyển động tạm thời, vì các nhân vật khác có thể dùng cùng resource.

## Điều khiển ngắm và các lỗi thường gặp

Trong [player.gd](../game/player/player.gd), hàm `aim_at()` hiện quay node `Visual` theo chuột và bù góc cho sprite hướng +Y. Nếu triển khai cấu trúc CharacterView ở trên, controller có thể gọi:

```gdscript
$CharacterView.aim_at(get_global_mouse_position())
```

Pawn thử gọi khi xử lý input trong `_physics_process()`. Bot có thể truyền mục tiêu AI. Nhân vật mạng từ xa dùng hướng ngắm đã đồng bộ. Điểm sinh đạn lấy từ Muzzle của vũ khí đang cầm. Phần xác thực phát bắn online thuộc gameplay/server. Xem [hướng dẫn bản chơi thử](playtest_guide.md) để chỉnh cấu trúc hiện tại.

Nếu súng chỉ khớp ở một góc rồi lệch khi quay, kiểm tra BodyPose và WeaponMount có cùng ArtSpace/AimPivot, có quay root thêm lần nữa, hoặc có nhập tọa độ world vào vị trí local. Không gọi look_at riêng trên từng Sprite súng.

Không lấy tâm hình PNG làm điểm cầm mặc định: súng 3×9, 4×13 và 16×33 có tâm ảnh rất khác vị trí tay. `Centered=Off` cùng grip_px tránh việc thay texture làm đổi điểm gắn.

## Giới hạn của tay vẽ sẵn và art mới

Một điểm Grip chỉ đảm bảo khớp tay chính. Với dáng hai tay, khoảng cách từ tay chính tới tay phụ đã được vẽ cố định; súng mới còn cần vị trí foregrip phù hợp. Nếu tay phụ lệch, dùng pose khác, vẽ thêm Empty mới hoặc tách tay thành sprite riêng. Marker không tự bẻ tay và scale súng để ép vừa tay sẽ làm thay đổi tỷ lệ art.

Để dùng các bộ art tách rời như gorilla vừa tạo, có thể mở rộng CharacterView với HandsForeground/HeadForeground ở trên layer súng, còn BodyBack ở dưới. Với bộ Hero này, cứ bắt đầu bằng Empty + súng; các layer tách rời là bước mở rộng khi cần tay chuyển động độc lập.

Ảnh Shot có sẵn của Hero thường đã chứa súng và hiệu ứng. Khi thay art súng, dùng Empty + súng rời + flash từ thư mục Effects gắn vào Muzzle; tránh bật thêm ảnh nhân vật có súng khác trong cùng lúc. AnimatedSprite2D/SpriteFrames có thể dùng cho flash nếu cần: [AnimatedSprite2D](https://docs.godotengine.org/en/latest/classes/class_animatedsprite2d.html).

Scene và các Resource trên chỉ là phần hình ảnh. Tốc độ bắn, đạn, tier, sát thương và loadout vẫn do hệ thống gameplay quản lý. Dùng Sprite2D/Marker2D/Resource thông thường phù hợp với Compatibility/WebGL 2.0, không cần shader hoặc IK để lắp các mẫu Empty này.

Hướng dẫn này không sửa Player/World hoặc tạo sẵn scene mới trong project; bạn có thể làm từng bước để hiểu cách căn và lưu preset.
