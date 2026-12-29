class_name StudioPanel
extends CanvasLayer
## The maker's own way through the game: any place, any ending, no dying from blows.
## Only in the "studio" export (its main scene is studio.tscn). The players' export leaves this
## folder out, and nothing outside it knows about it. In Turkish, for the one person who uses it.

## What waits at each checkpoint, chapter by chapter, in the order of the scene's Checkpoints.
const PLACES: Array[Array] = [
	["Baştan: giriş, adını yazma", "Yola çıkış", "Dere yatağı", "Kuyu izi", "Yüksek düzlük", "Çöken kabuk", "Köprü izi", "Alçak geçit ve ilk Husk", "Kervanın konak yeri", "Ağırlık kapısı", "Uyuyan Husk'lar", "Salon", "Bölüm sonu devi", "Devden sonra: çıkış"],
	["Baştan", "Uçurum izi", "Uçurumdan sonra", "Gölge Pazarı", "Aynalar", "Mühürlü kapı", "Çöken kabuk", "Kazıcı (yeni düşman)", "Bölüm sonu: Tartıcı", "Kuyunun ağzı"],
	["Baştan: kuyunun dibi", "İlk çan", "Eski köy", "Husk sokağı", "Sarnıç", "Çıkıntı", "Çatı katı", "Güneş köprüsü", "Köprüden sonra", "Bölüm sonu: Yankı", "Çıkış"],
	["Baştan", "Rüzgârlı sokak", "Gölge tezgâhı", "Uyuyanlar ve Kazıcı", "Rüzgâr kuyusu", "Kuma yazılan ad", "Babanın çatısı", "Tutulan kepenk", "Meydan", "Fırtınadan kaçış", "Kaçışın ortası"],
	["Baştan", "İki ayna", "Çift ayak izi", "İkinci kapı", "Gölgenden kaçış", "Lambalar", "Taht salonu ve geçit", "Gölgenle düello", "Eli'nin odası"],
	["Baştan", "Lambayla köprü", "Uyuyanlar ve Kazıcı", "Rüzgâr sokağı", "Pelerin izi", "Dev", "Terazi: teklif ve seçim"],
]
const ENDINGS: Dictionary[String, String] = {
	"give": "Son 1: Gölgeni ver", "stay": "Son 2: Eli'yle kal", "all": "Son 3: Tüccarın izi",
}
## Not an ending: only what comes after one.
const FAREWELL := "farewell"
const SAVE := "user://studio.json"
const LAST_CHAPTER := 6

## Kept through the restart that every jump begins with.
static var _wanted: Dictionary = {}
static var tough: bool = false
static var well_read: bool = true

var _chosen: int = 1
var _was_paused: bool = false
var _main: Main

@onready var _panel: Control = %StudioPanel
@onready var _open: Button = %StudioOpen
@onready var _chapters: Container = %StudioChapters
@onready var _places: Container = %StudioPlaces
@onready var _endings: Container = %StudioEndings
@onready var _tough: Button = %StudioTough
@onready var _read: Button = %StudioRead


func _enter_tree() -> void:
	_main = get_node("../Main") as Main
	_main.save.path = SAVE # before the game reads it


func _ready() -> void:
	_panel.visible = false
	_open.pressed.connect(show_panel.bind(true))
	(%StudioClose as Button).pressed.connect(show_panel.bind(false))
	(%StudioAgain as Button).pressed.connect(func() -> void: jump(_main.save.chapter, _main.save.checkpoint))
	(%StudioNext as Button).pressed.connect(_to_next)
	_tough.pressed.connect(func() -> void:
		tough = not tough
		_say_switches())
	_read.pressed.connect(func() -> void:
		well_read = not well_read
		_say_switches())
	for number: int in range(1, LAST_CHAPTER + 1):
		_button(_chapters, "Bölüm %d" % number).pressed.connect(_choose.bind(number))
	for ending: String in ENDINGS:
		_button(_endings, ENDINGS[ending]).pressed.connect(jump.bind(LAST_CHAPTER, PLACES[-1].size() - 1, ending))
	_button(_endings, "Teşekkür ekranı").pressed.connect(jump.bind(LAST_CHAPTER, PLACES[-1].size() - 1, FAREWELL))
	_say_switches()
	if not _wanted.is_empty():
		_arrive.call_deferred()


func _physics_process(_delta: float) -> void:
	if tough and _main.chapter and not get_tree().paused and _main.chapter.player.state != Player.State.DEAD:
		_main.chapter.player.health = maxi(_main.chapter.player.health, _main.chapter.player.full_health())


func show_panel(on: bool) -> void:
	if on:
		_was_paused = get_tree().paused
		_choose(_main.save.chapter)
	_panel.visible = on
	_open.visible = not on
	get_tree().paused = on or _was_paused
	(%StudioAgain as Button).disabled = _main.chapter == null
	(%StudioNext as Button).disabled = _main.chapter == null


## Goes to a place, or straight into an ending. The game starts anew, so nothing is left running.
func jump(chapter: int, place: int, ending: String = "") -> void:
	_wanted = {"chapter": chapter, "place": place, "ending": ending}
	get_tree().paused = false
	get_tree().reload_current_scene()


func _to_next() -> void:
	var save := _main.save
	if save.checkpoint + 1 < PLACES[save.chapter - 1].size():
		jump(save.chapter, save.checkpoint + 1)
	elif save.chapter < LAST_CHAPTER:
		jump(save.chapter + 1, 0)


func _arrive() -> void:
	var to := _wanted
	_wanted = {}
	prepare(_main.save, to["chapter"], to["place"], well_read or to["ending"] == "all")
	_main.start(false)
	if to["ending"] == FAREWELL:
		_main.chapter.ended.emit("all")
	elif to["ending"] != "":
		_play_ending(to["ending"])


## A save as it would be there, with every earlier track read right, or every one wrong.
static func prepare(save: SaveStore, chapter: int, place: int, right: bool) -> void:
	var written := save.written # the name in the sand comes along
	save.clear()
	save.written = written
	save.begin_chapter(chapter)
	save.checkpoint = place
	for number: int in range(1, chapter + 1):
		var scene := Main.CHAPTERS[number - 1].instantiate()
		var here := (scene.get_node("Checkpoints").get_child(place) as Node2D).position.x if number == chapter else INF
		for spot: TraceSpot in scene.get_node("Traces").get_children():
			if spot.position.x < here and (number < LAST_CHAPTER or spot.trace_id not in ChapterWind.LAST):
				save.readings[spot.trace_id] = right
				if right:
					save.learn(spot.trace_id)
		scene.free()
	save.store()


## Runs through what comes before the ending without its waits, then plays the ending itself.
func _play_ending(ending: String) -> void:
	var chapter := _main.chapter as ChapterWind
	chapter._choosing = true
	chapter._eli.following = false
	chapter.player.global_position.x = chapter._plaza.global_position.x
	await get_tree().physics_frame
	await _rush("bargain")
	if ending == "all":
		await _rush("memory_all_right")
		await chapter.cutscenes.play(chapter.data["cutscenes"]["memory_his_right"])
		chapter.ended.emit("all")
	else:
		chapter._end_with(ending)


func _rush(scene: String) -> void:
	var cutscenes := _main.chapter.cutscenes
	cutscenes.skip.call_deferred()
	await cutscenes.play(_main.chapter.data["cutscenes"][scene])


func _choose(number: int) -> void:
	_chosen = clampi(number, 1, LAST_CHAPTER)
	for i: int in _chapters.get_child_count():
		(_chapters.get_child(i) as Button).modulate.a = 1.0 if i == _chosen - 1 else 0.5
	for old: Node in _places.get_children():
		_places.remove_child(old)
		old.queue_free()
	for place: int in PLACES[_chosen - 1].size():
		_button(_places, "%d. %s" % [place + 1, PLACES[_chosen - 1][place]]).pressed.connect(jump.bind(_chosen, place))


func _say_switches() -> void:
	_tough.text = "Darbelerden ölme: %s" % ("açık" if tough else "kapalı")
	_read.text = "Önceki izler: %s" % ("doğru okundu" if well_read else "yanlış okundu")


func _button(into: Container, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 50.0
	button.clip_text = true
	into.add_child(button)
	return button
