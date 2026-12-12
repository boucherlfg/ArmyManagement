extends Control

@onready var label: Label = $Label

func _ready() -> void:
	print("Game started")

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		label.text = "Clicked at %s" % event.position
