class_name Place3D
extends Node
## What is special about one place of the chapter. Story runs what they all share.

var story: Story
var camp: Camp3D
var hero: Hero3D
var echo: Echo3D
var screen: Screen
var sounds: Sounds
var clock: float = 0.0


func _init(of: Story) -> void:
	story = of
	camp = of.camp
	hero = camp.hero
	echo = camp.echo
	screen = of.screen
	sounds = of.sounds


## Puts the things in, once.
func build() -> void:
	pass


## The first moments, when somebody comes in on foot.
func enter() -> void:
	pass


## Puts the things back after a fall. from: where the hero stands again.
func restore(_from: float) -> void:
	pass


func tick(_delta: float) -> void:
	pass


## Tracks were read right.
func answered(_id: String) -> void:
	pass


## 0..1: how much of a noise is heard here.
func hearing() -> float:
	return 1.0


## The robot's own way here. Returns whether it did something.
func robot(_p: Pilot) -> bool:
	return false


func robot_pace(_x: float) -> float:
	return 1.0


func say(text: String, who: String = "", rest: float = 0.35) -> void:
	await screen.say(text, who, rest)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false, true).timeout
