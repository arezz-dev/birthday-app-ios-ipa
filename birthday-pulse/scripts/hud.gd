extends CanvasLayer

signal restart_requested

@onready var score_label: Label = $ScoreLabel
@onready var best_label: Label = $BestLabel
@onready var game_over_panel: Control = $GameOverPanel
@onready var restart_button: Button = $GameOverPanel/RestartButton

func _ready() -> void:
	restart_button.pressed.connect(_on_restart_pressed)
	game_over_panel.visible = false

func set_score(score: int, best: int) -> void:
	score_label.text = str(score)
	best_label.text = "BEST %d" % best

func show_game_over(score: int, best: int) -> void:
	set_score(score, best)
	game_over_panel.visible = true

func hide_game_over() -> void:
	game_over_panel.visible = false

func _on_restart_pressed() -> void:
	restart_requested.emit()
