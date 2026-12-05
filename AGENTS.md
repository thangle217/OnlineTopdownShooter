# TopdownFlag project preferences

The user is designing a solo Godot GDScript 2D top-down web multiplayer capture-the-flag game. Read `plan/game_rules_v1.md` before changing gameplay rules. The original `plan/class_diagram.drawio` is a reference; put redesigned diagrams in separate files unless the user requests replacing it.

## Asset folders

- Put new generated art in `assets/Gen assets`. Source packs downloaded from the web go in `assets/Raw downloaded assets`.
- The user selects assets and moves them into `assets/Chosen assets from raw assets and gen assets`. Main game scenes, resources, and scripts should load production assets from that folder.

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
