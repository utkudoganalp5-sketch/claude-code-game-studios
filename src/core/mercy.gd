class_name Mercy
extends RefCounted
## Eases a place that keeps killing the player, without a word. Forgets at the next checkpoint.
## Design: design/gdd/quiet-guidance.md.

## Deaths at one checkpoint before anything changes, and until it changes no more.
const FROM := 2
const FULL := 5
## At full ease: how a foe's numbers are multiplied.
const CHASE := 0.8
const WINDUP := 1.35
const RECOVER := 1.3

var _checkpoint: int = -1
var _deaths: int = 0


## Notes a death after this checkpoint.
func note(checkpoint: int) -> void:
	if checkpoint != _checkpoint:
		_checkpoint = checkpoint
		_deaths = 0
	_deaths += 1


## 0 is the game as designed, 1 as gentle as it gets.
func ease_at(checkpoint: int) -> float:
	return clampf((_deaths - FROM) / float(FULL - FROM), 0.0, 1.0) if checkpoint == _checkpoint else 0.0


## One more blow the hero can take, once half way there.
func spare_health(checkpoint: int) -> int:
	return 1 if ease_at(checkpoint) >= 0.5 else 0


## The foe's numbers, eased. The file's own are left alone.
func soften(tuning: SusuzTuning, checkpoint: int) -> SusuzTuning:
	var much := ease_at(checkpoint)
	if much <= 0.0:
		return tuning
	var gentle := tuning.duplicate() as SusuzTuning
	gentle.chase_speed *= lerpf(1.0, CHASE, much)
	gentle.windup_time *= lerpf(1.0, WINDUP, much)
	gentle.recover_time *= lerpf(1.0, RECOVER, much)
	return gentle
