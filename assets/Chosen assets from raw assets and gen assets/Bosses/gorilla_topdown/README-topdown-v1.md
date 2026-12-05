# Military gorilla - strict top-down v1

One static 160 x 160 RGBA sprite, aiming toward screen-down. 4x nearest-neighbor preview. Native Piskel has five layers in render order: body/back, minigun, left arm, right arm, helmet/head foreground.
The two arms and minigun can be moved as separate pieces; body and helmet are separate static layers. The body underneath is fully drawn. The foreground helmet layer preserves the correct overlap when arms move near the head. Rig metadata records placement, facing, hand targets and draw order; no gameplay or aiming controller is added.
No walk, idle or death animation is created for this top-down version. Existing three-quarter assets are preserved.
Ordinary PNG sprites/layers are suitable for the Compatibility/WebGL 2.0 target; there are no new shader or effect dependencies.
The built-in image_gen tool created the four original parts using the user screenshot for overhead camera and the previous gorilla for identity. Piskel MCP assembles the editable native project. The source design sheet and exact prompt are included.
