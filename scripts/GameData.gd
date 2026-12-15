extends Node

# Argent et équipement
signal coins_changed

var coins : int = 0:
	set(value):
		coins = value
		coins_changed.emit()
var has_new_armor = false
var has_sword = false
# Dragon boss
var dragon_defeated := false
var dragon_trophy_collected := false
var defeated_bosses: Array = []
var lord_defeated: bool = false
var claimed_gold : Dictionary = {}   # coins / slimes that already gave their gold: never again
# Pouvoirs
var has_double_jump = false
var has_dash = false
var has_ground_slam = false
var opened_gates : Dictionary = {}   # gates that were opened once: they stay open for good

# Checkpoint
var checkpoint_pos : Vector2 = Vector2(-999, -999)
var current_checkpoint_order : int = 0
var activated_checkpoints = []
var checkpoint_scene : String = ""
var spawn_at_checkpoint : bool = false
var completed_scenes : Array = []
var teleport_arrival : bool = false
var hard_mode : bool = false              # saved with the run
var hard_mode_unlocked : bool = false     # permanent: survives "New Game"
const PRINCESS_NAME := "Zoulikha"   # change the spelling here, it is used everywhere
var throne_opened : bool = false
var adam_unlocked : bool = false   # permanent: the "unlocked" message is shown only once, ever
# One entry per secret page. Page 0 is the first entry, etc.
const SECRET_PAGES: Array[String] = [
	"""""",
	"""""",
	"""""",
	"""""",
	"""""",
	"""""",
	"""""",
	"""""",
	"""""",
	"""""",
]

func collect_secret(index: int) -> void:
	if collected_secrets.has(index):
		return
	collected_secrets.append(index)
	if all_secrets_found():
		hard_mode_unlocked = true
	save_game()

func mark_scene_completed(path: String) -> void:
	path = to_scene_path(path)
	if path.is_empty() or completed_scenes.has(path):
		return
	completed_scenes.append(path)
	save_game()


func is_scene_completed(path: String) -> bool:
	return completed_scenes.has(to_scene_path(path))


func teleport_to(path: String) -> void:
	path = to_scene_path(path)
	if not is_scene_completed(path):
		return
	returning_from_house = false
	current_checkpoint_order = 0   # so the next checkpoint in that scene is accepted
	teleport_arrival = false
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred(path)



# Kept even after "New Game": secret pages found and "game finished" flag
var collected_secrets : Array = []
var game_completed : bool = false

const SAVE_PATH := "user://save.cfg"

# Maison du vieux
var return_position : Vector2 = Vector2.ZERO
var returning_from_house : bool = false
var return_scene : String = ""

# objectifs principal
signal objective_changed



const OBJECTIVES: Array[String] = [
	"Talk to the old man",
	"Buy a sword",
	"Buy a new armor",
	"Defeat the dragon",
	"Bring the trophy to the old man",
	"Reach Varek's castle",
	"Defeat Varek",
	"Find the princess",
	"Confront the old man"
]

var objective_index: int = 0

func get_objective() -> String:
	return OBJECTIVES[min(objective_index, OBJECTIVES.size() - 1)]

func complete_objective(index: int) -> void:
	if index >= objective_index:
		objective_index = index + 1
		objective_changed.emit()
		save_game()


func _ready() -> void:
	# Secrets and "game finished" are needed by the main menu, before any game is loaded
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		collected_secrets = cfg.get_value("meta", "collected_secrets", [])
		game_completed = cfg.get_value("meta", "game_completed", false)
		hard_mode_unlocked = cfg.get_value("meta", "hard_mode_unlocked", false)
		adam_unlocked = cfg.get_value("meta", "adam_unlocked", false)


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)   # keeps the sections we do not touch (error ignored if there is no file yet)
	cfg.set_value("progress", "coins", coins)
	cfg.set_value("progress", "has_new_armor", has_new_armor)
	cfg.set_value("progress", "has_sword", has_sword)
	cfg.set_value("progress", "has_double_jump", has_double_jump)
	cfg.set_value("progress", "checkpoint_pos", checkpoint_pos)
	cfg.set_value("progress", "checkpoint_scene", checkpoint_scene)
	cfg.set_value("progress", "current_checkpoint_order", current_checkpoint_order)
	cfg.set_value("progress", "throne_opened", throne_opened)
	cfg.set_value("progress", "activated_checkpoints", activated_checkpoints)
	cfg.set_value("progress", "dragon_defeated", dragon_defeated)
	cfg.set_value("progress", "dragon_trophy_collected", dragon_trophy_collected)
	cfg.set_value("progress", "defeated_bosses", defeated_bosses)
	cfg.set_value("progress", "lord_defeated", lord_defeated)
	cfg.set_value("progress", "objective_index", objective_index)
	cfg.set_value("progress", "completed_scenes", completed_scenes)
	cfg.set_value("meta", "collected_secrets", collected_secrets)
	cfg.set_value("meta", "game_completed", game_completed)
	cfg.set_value("meta", "hard_mode_unlocked", hard_mode_unlocked)
	cfg.set_value("progress", "hard_mode", hard_mode)
	cfg.set_value("progress", "claimed_gold", claimed_gold)
	cfg.set_value("progress", "opened_gates", opened_gates)
	cfg.set_value("meta", "adam_unlocked", adam_unlocked)
	cfg.save(SAVE_PATH)


# True if there is a game to continue (used by the "Continue" button)
func has_save() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return false
	return cfg.get_value("progress", "checkpoint_scene", "") != ""


func load_game() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return false
	coins = cfg.get_value("progress", "coins", 0)
	has_new_armor = cfg.get_value("progress", "has_new_armor", false)
	has_sword = cfg.get_value("progress", "has_sword", false)
	has_double_jump = cfg.get_value("progress", "has_double_jump", false)
	has_dash = cfg.get_value("progress", "has_dash", false)
	has_ground_slam = cfg.get_value("progress", "has_ground_slam", false)
	checkpoint_pos = cfg.get_value("progress", "checkpoint_pos", Vector2(-999, -999))
	checkpoint_scene = cfg.get_value("progress", "checkpoint_scene", "")
	current_checkpoint_order = cfg.get_value("progress", "current_checkpoint_order", 0)
	throne_opened = cfg.get_value("progress", "throne_opened", false)
	activated_checkpoints = cfg.get_value("progress", "activated_checkpoints", [])
	dragon_defeated = cfg.get_value("progress", "dragon_defeated", false)
	dragon_trophy_collected = cfg.get_value("progress", "dragon_trophy_collected", false)
	defeated_bosses = cfg.get_value("progress", "defeated_bosses", [])
	lord_defeated = cfg.get_value("progress", "lord_defeated", false)
	objective_index = cfg.get_value("progress", "objective_index", 0)
	completed_scenes = cfg.get_value("progress", "completed_scenes", [])
	collected_secrets = cfg.get_value("meta", "collected_secrets", [])
	game_completed = cfg.get_value("meta", "game_completed", false)
	hard_mode = cfg.get_value("progress", "hard_mode", false)
	hard_mode_unlocked = cfg.get_value("meta", "hard_mode_unlocked", false)
	claimed_gold = cfg.get_value("progress", "claimed_gold", {})
	opened_gates = cfg.get_value("progress", "opened_gates", {})
	adam_unlocked = cfg.get_value("meta", "adam_unlocked", false)
	return true


func continue_game() -> void:
	if checkpoint_scene.is_empty() and not load_game():
		return
	if checkpoint_scene.is_empty():
		return
	spawn_at_checkpoint = true
	get_tree().change_scene_to_file(checkpoint_scene)


func start_new_game() -> void:
	collected_secrets = []
	coins = 0
	has_new_armor = false
	has_sword = false
	has_double_jump = false
	has_dash = false
	has_ground_slam = false
	checkpoint_pos = Vector2(-999, -999)
	checkpoint_scene = ""
	current_checkpoint_order = 0
	activated_checkpoints = []
	completed_scenes = []
	return_position = Vector2.ZERO
	returning_from_house = false
	return_scene = ""
	dragon_defeated = false
	dragon_trophy_collected = false
	defeated_bosses = []
	throne_opened = false
	lord_defeated = false
	objective_index = 0
	spawn_at_checkpoint = false
	hard_mode = false
	claimed_gold = {}
	opened_gates = {}
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		cfg.erase_section("progress")   # "meta" (secrets, game finished) stays
		cfg.save(SAVE_PATH)


# Turns "uid://..." (what the inspector stores) into a normal "res://..." path
func to_scene_path(path: String) -> String:
	if path.begins_with("uid://"):
		var id := ResourceUID.text_to_id(path)
		if ResourceUID.has_id(id):
			return ResourceUID.get_id_path(id)
	return path


func all_secrets_found() -> bool:
	return SECRET_PAGES.size() > 0 and collected_secrets.size() >= SECRET_PAGES.size()
# Unique id of a coin / slime: its scene + its path inside that scene
func gold_id(node: Node) -> String:
	var scene := node.get_tree().current_scene
	if scene == null:
		return ""
	return scene.scene_file_path + ":" + str(scene.get_path_to(node))


func is_gold_claimed(id: String) -> bool:
	return id != "" and claimed_gold.has(id)


func claim_gold(id: String) -> void:
	if id != "":
		claimed_gold[id] = true

func remember_gate(id: String, open: bool) -> void:
	if id == "":
		return
	if open and not opened_gates.has(id):
		opened_gates[id] = true
		save_game()
	elif not open and opened_gates.has(id):
		opened_gates.erase(id)
		save_game()


func is_gate_open(id: String) -> bool:
	return id != "" and opened_gates.has(id)


# Shared look for every dialogue box: centered at the bottom, dark, rounded, golden border
func style_dialogue_panel(panel: Control, width: float = 760.0, height: float = 150.0, bottom_margin: float = 36.0) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.05, 0.05, 0.93)
	style.border_color = Color(0.85, 0.7, 0.4)
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	style.shadow_size = 8
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -width / 2.0
	panel.offset_right = width / 2.0
	panel.offset_top = -bottom_margin - height
	panel.offset_bottom = -bottom_margin
