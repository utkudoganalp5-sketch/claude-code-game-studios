class_name CutscenePlayer
extends Node
## Plays a list of steps from the chapter's JSON inside the running game, without a cut.
## Usage: await cutscenes.play(steps)

signal bars_wanted(on: bool)
signal line_wanted(text: String, seconds: float)
## Whoever says the line is seen close. mood may be empty.
signal speaker_wanted(who: String, text: String, mood: String)
signal fade_wanted(to: float, seconds: float)
signal cue_wanted(cue: String)
## A chapter card over the dark: its number and its name. Empty puts it away.
signal card_wanted(title: String, name: String)
## A memory opens or closes: the screen warms.
signal memory_wanted(on: bool)

const POSES: Dictionary[String, SilhouetteRig.Pose] = {
	"stand": SilhouetteRig.Pose.STAND, "kneel": SilhouetteRig.Pose.KNEEL, "lie": SilhouetteRig.Pose.LIE,
}
const WALK_LIMIT := 12.0
## Silence after a spoken line before the next step.
const BREATH := 0.35

var player: Player
var camera: FollowCamera
## The sand Kerem of the memories.
var ghost: SilhouetteRig
## Whoever stands with Kerem in a memory.
var other: SilhouetteRig
var sounds: SoundBank
var playing: bool = false
var _skip: bool = false


## Ends the running scene early: every step still happens, without its waits.
func skip() -> void:
	_skip = playing
	if playing:
		sounds.hush()


func play(steps: Array) -> void:
	playing = true
	_skip = false
	player.script_direction = 0.0
	player.go(Player.State.SCRIPTED)
	for step: Dictionary in steps:
		await _run(step)
	line_wanted.emit("", 0.0)
	card_wanted.emit("", "")
	speaker_wanted.emit("", "", "")
	player.script_direction = 0.0
	player.rig.pose = SilhouetteRig.Pose.STAND
	player.go(Player.State.FREE)
	playing = false


func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not _skip:
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()


func _run(step: Dictionary) -> void:
	var seconds: float = 0.0 if _skip else float(step.get("time", 0.0))
	match step["do"]:
		"bars":
			bars_wanted.emit(step["on"])
		"pose":
			player.rig.pose = POSES[step["pose"]]
			player.rig.reset_scarf()
		"camera":
			camera.frame(Vector2(step["x"], step["y"]), step["zoom"], seconds)
			await _wait(seconds)
		"drift":
			camera.frame(Vector2(step["x"], step["y"]), step["zoom"], seconds)
		"camera_follow":
			camera.follow(seconds)
		"fade":
			fade_wanted.emit(float(step["to"]), seconds)
			await _wait(seconds)
		"say":
			if not _skip:
				seconds = maxf(seconds, sounds.speak(step["text"]) + BREATH)
			line_wanted.emit(step["text"], seconds)
			if not _skip:
				speaker_wanted.emit(step.get("who", "narrator"), step["text"], step.get("mood", ""))
			await _wait(seconds)
		"card":
			card_wanted.emit(step.get("title", ""), step.get("name", ""))
			await _wait(1.0 if step["on"] and not _skip else 0.0)
		"wait":
			await _wait(seconds)
		"walk":
			if step.has("only_beyond") and player.global_position.x <= float(step["only_beyond"]):
				return
			await _walk(float(step["to"]), 0.4 if step.get("slow", false) else 1.0)
		"cue":
			cue_wanted.emit(step["name"])
		"ghost":
			ghost.global_position = Vector2(step["x"], player.global_position.y)
			ghost.facing = float(step.get("facing", -1.0))
			ghost.pose = SilhouetteRig.Pose.STAND
			memory_wanted.emit(true)
			ghost.stride = 0.0
			ghost.fade = 1.0
			ghost.visible = true
			ghost.reset_scarf()
			SandBurst.make(ghost, Vector2(0, -35), Vector2(14, 34), 60)
		"ghost_walk":
			await _figure_walk(ghost, float(step["to"]), seconds)
		"other_walk":
			await _figure_walk(other, float(step["to"]), seconds)
		"ghost_pose":
			ghost.pose = POSES[step["pose"]]
		"other":
			other.global_position = Vector2(step["x"], player.global_position.y)
			other.facing = float(step.get("facing", -1.0))
			other.fade = 0.0
			other.stride = 0.0
			other.reset_scarf()
			memory_wanted.emit(true)
			other.visible = true
			create_tween().tween_property(other, "fade", 0.95, 1.0)
			SandBurst.make(other, Vector2(0, -50), Vector2(20, 50), 70)
		"ghost_end":
			memory_wanted.emit(false)
			for figure: SilhouetteRig in [ghost, other]:
				if figure.visible:
					SandBurst.make(figure, Vector2(0, -40), Vector2(14, 38), 60)
					create_tween().tween_property(figure, "fade", 0.0, 0.8)
		_:
			push_warning("Unknown cutscene step: %s" % step["do"])


func _walk(to: float, pace: float) -> void:
	var left := WALK_LIMIT
	while absf(to - player.global_position.x) > 8.0 and left > 0.0 and not _skip:
		player.script_direction = signf(to - player.global_position.x) * pace
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
	player.script_direction = 0.0


func _figure_walk(who: SilhouetteRig, to: float, seconds: float) -> void:
	var from := who.global_position.x
	var time := 0.0
	who.facing = signf(to - from)
	while time < seconds and not _skip:
		await get_tree().physics_frame
		var delta := get_physics_process_delta_time()
		time += delta
		var x := lerpf(from, to, clampf(time / seconds, 0.0, 1.0))
		who.advance(x - who.global_position.x)
		who.stride = move_toward(who.stride, clampf(absf(to - from) / seconds / 235.0, 0.45, 1.0), delta * 3.0)
		who.global_position.x = x
	who.global_position.x = to
	who.stride = 0.0
