extends RefCounted
## Stores selected match difficulty and bot tuning parameters.

enum Difficulty {
	EASY = 0,
	MEDIUM = 1,
	HARD = 2,
}

static var difficulty: int = Difficulty.EASY


static func get_difficulty_name() -> String:
	match difficulty:
		Difficulty.MEDIUM:
			return "Medium"
		Difficulty.HARD:
			return "Hard"
		_:
			return "Easy"


static func cycle_difficulty() -> int:
	difficulty = (difficulty + 1) % 3
	return difficulty


static func get_bot_tuning() -> Dictionary:
	match difficulty:
		Difficulty.MEDIUM:
			return {
				"reaction_delay": 0.40,
				"aim_scatter_deg": 13.0,
				"cooldown_mult": 1.15,
				"damage_mult": 0.80,
				"max_hp": 90,
			}
		Difficulty.HARD:
			return {
				"reaction_delay": 0.18,
				"aim_scatter_deg": 5.5,
				"cooldown_mult": 0.90,
				"damage_mult": 1.05,
				"max_hp": 110,
			}
		_:
			return {
				"reaction_delay": 0.70,
				"aim_scatter_deg": 24.0,
				"cooldown_mult": 1.55,
				"damage_mult": 0.50,
				"max_hp": 72,
			}
