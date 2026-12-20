extends Control

var pupsen_hp := 100
var luntik_hp := 100
var turn := 1

var status_label: Label
var attack_button: Button

func _ready() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(520, 260)
	add_child(box)

	var title := Label.new()
	title.text = "Pupsen vs Luntiks"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(status_label)

	attack_button = Button.new()
	attack_button.text = "Атаковать Лунтика"
	attack_button.pressed.connect(_on_attack_pressed)
	box.add_child(attack_button)

	_update_status("Бой начался!")

func _on_attack_pressed() -> void:
	if pupsen_hp <= 0 or luntik_hp <= 0:
		pupsen_hp = 100
		luntik_hp = 100
		turn = 1
		attack_button.text = "Атаковать Лунтика"
		_update_status("Новый раунд!")
		return

	var dmg_to_luntik := randi_range(15, 28)
	luntik_hp = max(0, luntik_hp - dmg_to_luntik)
	var msg := "Ход %d: Пупсень бьёт на %d." % [turn, dmg_to_luntik]

	if luntik_hp > 0:
		var dmg_to_pupsen := randi_range(10, 22)
		pupsen_hp = max(0, pupsen_hp - dmg_to_pupsen)
		msg += " Лунтик отвечает на %d." % dmg_to_pupsen
	else:
		msg += " Лунтик повержен!"
		attack_button.text = "Сыграть ещё раз"

	if pupsen_hp <= 0 and luntik_hp > 0:
		msg += " Пупсень проиграл."
		attack_button.text = "Сыграть ещё раз"

	turn += 1
	_update_status(msg)

func _update_status(extra: String) -> void:
	status_label.text = "Пупсень HP: %d  |  Лунтик HP: %d\n%s" % [pupsen_hp, luntik_hp, extra]
