extends RefCounted
## Only active inside the same-origin Outpost website. Standalone Web keeps its own Play button.
var _page: JavaScriptObject
var _callback: JavaScriptObject
var _active := false

func listen(start: Callable) -> void:
	if not OS.has_feature("web"):
		return
	_page = JavaScriptBridge.get_interface("OutpostPage")
	if _page == null:
		return
	# Keep the JS callback alive while the match scene owns this bridge.
	_callback = JavaScriptBridge.create_callback(func(_args: Array) -> void:
		if not _active:
			_active = true
			start.call_deferred()
	)
	_page.ready(_callback)

func finish(game: DemoMatch) -> void:
	if not _active:
		return
	_active = false
	var elapsed := clampi(roundi(game.match_seconds - game.time_left), 0, ceili(game.match_seconds))
	_page.finish(game.scores[0], game.scores[1], elapsed)

func leave() -> void:
	if _active:
		_active = false
		_page.leave()
