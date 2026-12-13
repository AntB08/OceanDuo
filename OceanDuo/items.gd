extends "res://scripts/items.gd"

func open_chest() -> bool:
	# The host opens the chest when it accepts the matching flotsam pickup.
	if Game.has_meta("duo_guest"):
		return true
	return super.open_chest()
