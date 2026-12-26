class_name SoundMenu
extends GridContainer
## Optionen unter "Sound": drei Lautstaerken, Musikstil und Art der Stimmen. Der Titel spielt gleich weiter vor.

signal closed

const KINDS := {"musik": ["Musik", "Music"], "effekte": ["Effekte", "Effects"], "stimmen": ["Stimmen", "Voices"]}
const TUNES := {"a": ["Orchester", "Orchestra"], "b": ["8 Bit", "8 bit"]}
const TONGUES := {"text": ["wie der Text", "same as text"], "en": ["Englisch", "English"], "de": ["Deutsch", "German"]}
const NAMES := {"ton": ["Textton", "Text tone"], "acht": ["8 Bit", "8 bit"], "wort": ["gesprochen", "spoken"], "aus": ["aus", "off"]}

var tune := TitleButton.new()
var voice := TitleButton.new()
var tongue := TitleButton.new()
var back := TitleButton.new("Zurück", 20, "grey", "door")
var _bars := {}
var _notes := {}


func setup(title: Title) -> void:
	columns = 2
	for side: String in ["h", "v"]:
		add_theme_constant_override(side + "_separation", 7)
	for kind: String in KINDS:
		var box := PanelContainer.new()
		_notes[kind] = Label.new()
		_bars[kind] = HSlider.new()
		title._make_slider(box, _notes[kind], _bars[kind], 11, Sound.loud(kind))
		_bars[kind].value_changed.connect(_louder.bind(kind))
		_add(box)
	for b: Plank in [tune, voice, tongue, back]:
		_add(b)
	tune.pressed.connect(func() -> void:
		Sound.set_tune("a" if Sound.tune() == "b" else "b")
		label())
	voice.pressed.connect(func() -> void:
		Sound.set_style(Sound.STYLES[(Sound.STYLES.find(Sound.style()) + 1) % Sound.STYLES.size()])
		_say()
		label())
	tongue.pressed.connect(func() -> void:
		var all := Sound.TONGUES
		Sound.set_tongue(all[(all.find(Lang.read("stimmsprache", "text")) + 1) % all.size()])
		_say()
		label())
	back.pressed.connect(func() -> void: closed.emit())
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			Sound.hush())
	label()


func _add(c: Control) -> void:
	c.custom_minimum_size.x = 340
	add_child(c)


func _louder(value: float, kind: String) -> void:
	Sound.set_loud(kind, int(value))
	if kind == "effekte":
		Sound.play("schwert")
	elif kind == "stimmen":
		_say()
	label()


func _say() -> void:
	Sound.voice("tarin", tr("Zündet die Warnfeuer an! Kein Tor fällt, solange wir dahinter stehen!"), "schrei")


func label() -> void:
	var en := int(Lang.english())
	for kind: String in KINDS:
		_notes[kind].text = "%s: %d" % [KINDS[kind][en], Sound.loud(kind)]
	tune.text = ["Musikstil: %s", "Music style: %s"][en] % TUNES[Sound.tune()][en]
	voice.text = ["Stimmen: %s", "Voices: %s"][en] % NAMES[Sound.style()][en]
	tongue.text = ["Gesprochen wird: %s", "Spoken language: %s"][en] % TONGUES[Lang.read("stimmsprache", "text")][en]
	tongue.visible = Sound.style() == "wort"
