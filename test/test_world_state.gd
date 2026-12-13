extends GutTest


const TEST_FLAG: StringName = &"test_flag"
const TEST_ABILITY: StringName = &"test_ability"


func before_each() -> void:
	WorldState.new_game()


func test_flag_and_ability_updates_are_idempotent() -> void:
	watch_signals(WorldState)

	WorldState.set_flag(TEST_FLAG)
	WorldState.set_flag(TEST_FLAG)
	WorldState.set_flag(TEST_FLAG, false)
	WorldState.set_flag(TEST_FLAG, false)
	WorldState.gain_ability(TEST_ABILITY)
	WorldState.gain_ability(TEST_ABILITY)

	assert_false(WorldState.has_flag(TEST_FLAG))
	assert_true(WorldState.has_ability(TEST_ABILITY))
	assert_signal_emit_count(WorldState, "flag_changed", 2)
	assert_signal_emit_count(WorldState, "ability_gained", 1)


func test_tide_signal_only_emits_when_tide_changes() -> void:
	watch_signals(WorldState)

	WorldState.tide = GameTypes.Tide.LOW
	WorldState.tide = GameTypes.Tide.HIGH
	WorldState.tide = GameTypes.Tide.HIGH

	assert_eq(WorldState.tide, GameTypes.Tide.HIGH)
	assert_signal_emit_count(WorldState, "tide_changed", 1)


func test_checkpoint_signal_only_emits_for_a_new_checkpoint() -> void:
	watch_signals(WorldState)

	WorldState.set_checkpoint(Ids.R1, Ids.SPAWN_CHECKPOINT)
	WorldState.set_checkpoint(Ids.R2, Ids.SPAWN_CHECKPOINT)
	WorldState.set_checkpoint(Ids.R2, Ids.SPAWN_CHECKPOINT)

	assert_eq(WorldState.checkpoint_room, Ids.R2)
	assert_eq(WorldState.checkpoint_spawn, Ids.SPAWN_CHECKPOINT)
	assert_signal_emit_count(WorldState, "checkpoint_changed", 1)


func test_new_game_restores_the_initial_session_state() -> void:
	WorldState.set_flag(TEST_FLAG)
	WorldState.gain_ability(TEST_ABILITY)
	WorldState.set_checkpoint(Ids.R2, Ids.SPAWN_CHECKPOINT)
	WorldState.tide = GameTypes.Tide.HIGH
	watch_signals(WorldState)

	WorldState.new_game()

	assert_eq(WorldState.tide, GameTypes.Tide.LOW)
	assert_eq(WorldState.checkpoint_room, Ids.R1)
	assert_eq(WorldState.checkpoint_spawn, Ids.SPAWN_CHECKPOINT)
	assert_false(WorldState.has_flag(TEST_FLAG))
	assert_false(WorldState.has_ability(TEST_ABILITY))
	assert_signal_emit_count(WorldState, "tide_changed", 1)
	assert_signal_emit_count(WorldState, "state_reset", 1)
