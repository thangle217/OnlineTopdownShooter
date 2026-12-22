# TopdownFlag project preferences

The user is designing a solo Godot GDScript 2D top-down web multiplayer capture-the-flag game. Read `plan/game_rules_v1.md` before changing gameplay rules. The original `plan/class_diagram.drawio` is a reference; put redesigned diagrams in separate files unless the user requests replacing it.

## Asset folders

- Put new generated art in `assets/Gen assets`. Source packs downloaded from the web go in `assets/Raw downloaded assets`.
- The user selects assets and moves them into `assets/Chosen assets from raw assets and gen assets`. Main game scenes, resources, and scripts should load production assets from that folder.
- Base held sprites on the inventory icon's silhouette, proportions and colors. Preserve the original weapon's changes in width and characteristic details when adapting it to top-down. Use the sniper `held_v2` sprites as a reference for crisp pixel edges and restrained shading. The original Violet pistols are the reference for simple, icon-faithful pistol sprites.
- Use the distinct ItemDropLocation definitions in `game/playtest/demo_loot.tscn` as the approved pool for Outpost, including respawns. Keep `game/weapons/pickups/outpost_catalog.tres` in sync without duplicates. New prototypes stay out of live loot until selected.
- Balance against 200 HP. When the user names an approved gun as a model, read its current .tres and inherited defaults, including any nested beam, charge or burst data. Copy relevant combat, timing, spread, ammo, movement, projectile and trail tuning into an independent resource. Explicit user overrides take priority, then the named model, then the generic defaults below. Keep the original intact and fit the new art, grip and muzzle separately.
- When importing a gun, set its Gun Type, Held Texture Scale, Grip In Texture, and Muzzle In Texture on its resource. Fit the actual sprite to both existing team poses and verify that rotating the pawn keeps the shot at the visible muzzle. Leave optional fine-tuning to the user.
- For new guns, start with Projectile Scale 8, Impact Scale 6, Projectile Speed 3000 px/s, Projectile Range 2500 px, Trail Length 280 px, Trail Width 14 px, and Trail Linger Duration 0.15 s. Use the user's per-gun instructions where provided and choose reasonable values for the remaining fields. Preserve tuning on existing resources.
- For ordinary bullet and impact art, share a warm yellow-orange palette across guns. Give every gun its own projectile silhouette and impact shape or animation, following the distinct rifle sprites as a reference. Share finished weapon FX only when the user explicitly requests it, such as for the Violet upgrades. Follow the user's visual direction for special weapons.

## Web graphics and audio

- Target Compatibility renderer and WebGL 2.0. Check new rendering features, shaders, plugins and assets against the project's actual Godot version and web export before depending on them.
- The user explicitly wants warnings about incompatible graphics features and specific performance risks when adding them. Distinguish unsupported features from supported but potentially expensive ones; measure browser performance when possible and do not invent benchmark results.
- Do not introduce RenderingDevice/compute-only or Forward+/Mobile-only requirements into mandatory web gameplay visuals. Prefer simple sprites/atlases and bounded effects initially.
- Keep normal web SFX on Sample initially. Overlapping sounds are a polyphony/voice-allocation issue and are not by themselves a reason to switch the whole project to Stream. Evaluate Stream per source when AudioEffects or other unsupported Sample features are actually required.
- Account for web audio user-gesture/autoplay behavior and audio latency. See `plan/web_audio_guidelines.md` for details and official sources.
- Headless server runs authoritative gameplay; rendering and playback belong to clients. Do not transmit audio samples as gameplay synchronization.

## Design status

- Treat items marked CẦN CHỐT in the rules as unresolved, not as approved defaults.
- Diagram classes represent responsibilities, not a mandate to create an autoload or separate Node for every box. Reuse configured item/effect definitions rather than subclassing every item or phase.
- Preserve gun ammunition and item quantity during pickup/swap/drop. Keep room/match state isolated and server-authoritative.
