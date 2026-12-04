extends GameScreen
## Game Over (GDD §5.5; ROADMAP M1-T3, decision 0007). GameFlow has already
## reset the run. After a pause, a tap or confirm goes back to the title
## (`continued`), where the next run starts on floor 1.

## Seconds before the prompt shows and a tap counts, so that a tap or Z press
## meant for the game (e.g. for the attack bar) does not skip this screen.
const PROMPT_DELAY := 1.0
const HEADING_COLOR := Color(0.9, 0.22, 0.27)


func _ready() -> void:
	add_background()
	add_label("GAME OVER", 56, HEADING_COLOR, Vector2(0, 108), 640, HORIZONTAL_ALIGNMENT_CENTER)
	add_label("Seviye, altın ve eşyalar korunmaz; oyun 1. kattan yeniden başlar.", 14, DIM_COLOR,
			Vector2(0, 188), 640, HORIZONTAL_ALIGNMENT_CENTER)
	var prompt := add_label("Başlığa dönmek için dokun", 24, ACCENT_COLOR, Vector2(0, 236), 640,
			HORIZONTAL_ALIGNMENT_CENTER)
	prompt.name = "Prompt"
	continue_after(PROMPT_DELAY, prompt)
