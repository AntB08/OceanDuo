extends "res://scripts/steam_bridge.gd"

# Steam transport stays active. Keep co-op out of single-player records.
func push_stats(boards: bool, earned: Array = []) -> void:
	if not Game.has_meta("duo"):
		super.push_stats(boards, earned)

func sync_achievements() -> void:
	if not Game.has_meta("duo"):
		super.sync_achievements()

func unlock(id: String) -> void:
	if not Game.has_meta("duo"):
		super.unlock(id)

func _upload(board: String, score: int) -> void:
	if not Game.has_meta("duo"):
		super._upload(board, score)

func _pump_uploads() -> void:
	if not Game.has_meta("duo"):
		super._pump_uploads()

func _process(dt: float) -> void:
	if Game.has_meta("duo"):
		if ready_ok:
			_steam.run_callbacks()
	else:
		super._process(dt)
