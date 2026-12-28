class_name CutscenePlayer
extends Node
## Plays a list of steps from the chapter's JSON inside the running game, without a cut.
## Usage: await cutscenes.play(steps)

signal bars_wanted(on: bool)
signal line_wanted(text: String, seconds: float)
## Whose name stands over the line; empty for nobody.
signal speaker_wanted(who: String)
signal fade_wanted(to: float, seconds: float)
signal cue_wanted(cue: String)
## A chapter card over the dark: its number and its name. Empty puts it away.
signal card_wanted(title: String, name: String)
## A memory opens or closes: the screen warms.
signal memory_wanted(on: bool)

const POSES: Dictionary[String, SilhouetteRig.Pose] = {
	"stand": SilhouetteRig.Pose.STAND, "kneel": SilhouetteRig.Pose.KNEEL, "lie": SilhouetteRig.Pose.LIE,
}
## Who can be called on by name, as the figure they wear.
const FIGURES: Dictionary[String, SilhouetteRig.Kind] = {
	"eli": SilhouetteRig.Kind.KEREM, "merchant": SilhouetteRig.Kind.MERCHANT, "sand": SilhouetteRig.Kind.SAND_KEREM,
	"child": SilhouetteRig.Kind.SAND_CHILD, "villager": SilhouetteRig.Kind.VILLAGER,
}
## Moods a line may name, and how the figure holds itself while it says it.
const MOODS: Dictionary[String, SilhouetteRig.Feeling] = {
	"calm": SilhouetteRig.Feeling.CALM, "tender": SilhouetteRig.Feeling.SAD, "sad": SilhouetteRig.Feeling.SAD,
	"afraid": SilhouetteRig.Feeling.AFRAID, "stern": SilhouetteRig.Feeling.STERN, "sly": SilhouetteRig.Feeling.STERN,
	"cry": SilhouetteRig.Feeling.CRY,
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
## Set by the chapter: the evening as it is now, 0..1.
var sky_mood: Callable = func() -> float: return 0.0
var playing: bool = false
## Actors on the stage by name. A chapter may put its own figure here before a scene.
var cast: Dictionary[String, SilhouetteRig] = {}
## Opens the patch of sand with the player's name: (mode, seconds), to be awaited. Set by Main.
var name_sand: Callable
## Music of the story instead of the level's; empty when the level's plays.
var score: StringName = &""
## The evening the scene wants, 0..1; below 0 the chapter decides.
var mood_held: float = -1.0
var _skip: bool = false
var _speaker: SilhouetteRig
var _spoken: float = 0.0


## The figure that lends its body to a voice, if one is on the stage.
func figure_of(who: String) -> SilhouetteRig:
	var found: Array[SilhouetteRig] = []
	match who:
		"hero":
			return player.rig
		"kerem":
			found = [cast.get("eli"), ghost, cast.get("sand"), other]
		"merchant":
			found = [cast.get("merchant"), other]
		"stranger":
			return cast.get("villager")
	for figure: SilhouetteRig in found:
		if figure and figure.is_visible_in_tree() and figure.fade > 0.3 and (who == "merchant") == (figure.kind == SilhouetteRig.Kind.MERCHANT):
			return figure
	return null


func _speak(who: String, mood: String, seconds: float) -> void:
	_hush()
	_speaker = figure_of(who)
	_spoken = seconds
	if _speaker:
		_speaker.feeling = MOODS.get(mood, SilhouetteRig.Feeling.CALM)


func _hush() -> void:
	if is_instance_valid(_speaker):
		_speaker.talk = 0.0
		_speaker.feeling = SilhouetteRig.Feeling.CALM
	_speaker = null


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_speaker):
		return
	_spoken -= delta
	# Syllables come in groups, with the mouth closed between them.
	_speaker.talk = maxf(0.0, sin(_spoken * 23.0)) * clampf(0.75 + 0.6 * sin(_spoken * 5.1), 0.15, 1.0) if _spoken > 0.0 else 0.0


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
	speaker_wanted.emit("")
	_hush()
	mood_held = -1.0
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
			if float(step["to"]) > 0.5: # nobody speaks out of the dark
				speaker_wanted.emit("")
				_hush()
			fade_wanted.emit(float(step["to"]), seconds)
			await _wait(seconds)
		"say":
			if not _skip:
				seconds = maxf(seconds, sounds.speak(step["text"]) + BREATH)
			line_wanted.emit(step["text"], seconds)
			if not _skip:
				speaker_wanted.emit(step.get("who", ""))
				_speak(step.get("who", ""), step.get("mood", ""), seconds - BREATH)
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
		"walk_on":
			_walk(float(step["to"]), 0.4)
		"place":
			player.velocity = Vector2.ZERO
			player.global_position.x = float(step["x"])
			player.rig.facing = float(step.get("facing", 1.0))
			player.reset_physics_interpolation()
			player.rig.reset_scarf()
		"music":
			score = &"" if step["name"] == "none" else StringName(step["name"])
		"sky":
			if mood_held < 0.0 or seconds <= 0.0:
				mood_held = float(step["mood"]) if seconds <= 0.0 else sky_mood.call()
			if seconds > 0.0:
				create_tween().tween_property(self, "mood_held", float(step["mood"]), seconds)
		"actor":
			_enter(step)
		"actor_pose":
			cast[step["id"]].pose = POSES[step["pose"]]
		"actor_walk":
			if step.get("wait", true):
				await _figure_walk(cast[step["id"]], float(step["to"]), seconds)
			else:
				_figure_walk(cast[step["id"]], float(step["to"]), seconds)
		"actor_end":
			create_tween().tween_property(cast[step["id"]], "fade", 0.0, seconds)
		"name":
			# Writing and wiping are the player's own, so skipping doesn't pass over them.
			if name_sand.is_valid():
				line_wanted.emit("", 0.0)
				if step["mode"] != "show":
					speaker_wanted.emit("")
					_hush()
					await name_sand.call(step["mode"], seconds)
				elif not _skip:
					name_sand.call("show", seconds)
		"memory":
			memory_wanted.emit(step["on"])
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


## Puts an actor on the stage, on the ground the hero stands on.
func _enter(step: Dictionary) -> void:
	var id: String = step["id"]
	if not cast.has(id):
		var figure := SilhouetteRig.new()
		figure.kind = FIGURES[id]
		get_parent().add_child(figure)
		cast[id] = figure
	var actor := cast[id]
	actor.global_position = Vector2(step["x"], player.global_position.y)
	actor.reset_physics_interpolation()
	actor.facing = float(step.get("facing", 1.0))
	actor.stride = 0.0
	actor.pose = SilhouetteRig.Pose.STAND
	actor.visible = true
	actor.reset_scarf()
	actor.fade = 1.0
	if step.has("rise") and not _skip:
		actor.fade = 0.0
		create_tween().tween_property(actor, "fade", 1.0, float(step["rise"]))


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
