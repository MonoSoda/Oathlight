class_name SoundMenu
extends GridContainer
## Optionen unter "Sound": drei Lautstaerken, Musikstil und Art der Stimmen. Der Titel spielt gleich weiter vor.

const KINDS := {"musik": ["Musik", "Music"], "effekte": ["Effekte", "Effects"], "stimmen": ["Stimmen", "Voices"]}
const TUNES := {"a": ["Orchester", "Orchestra"], "b": ["8 Bit", "8 bit"]}
const NAMES := {"laute": ["Laute und Textton", "Sounds and text tone"], "ton": ["nur Textton", "text tone only"]}

var tune := TitleButton.new()
var voice := TitleButton.new()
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
	for b: TitleButton in [tune, voice]:
		b.calm = true
		_add(b)
	tune.pressed.connect(func() -> void:
		Sound.set_tune("a" if Sound.tune() == "b" else "b")
		label())
	voice.pressed.connect(func() -> void:
		Sound.set_style("ton" if Sound.style() == "laute" else "laute")
		_say()
		label())
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			Sound.hush())
	label()


func _add(c: Control) -> void:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(c)


func _louder(value: float, kind: String) -> void:
	Sound.set_loud(kind, int(value))
	if kind == "effekte":
		Sound.play("schwert")
	elif kind == "stimmen":
		_say()
	label()


func _say() -> void:
	Sound.voice("tarin", tr("Zündet die Warnfeuer an! Kein Tor fällt, solange wir dahinter stehen!"), "ruft")


func label() -> void:
	var en := int(Lang.english())
	for kind: String in KINDS:
		_notes[kind].text = "%s: %d" % [KINDS[kind][en], Sound.loud(kind)]
	tune.text = ["Musikstil", "Music style"][en]
	tune.value = TUNES[Sound.tune()][en]
	voice.text = ["Stimmen", "Voices"][en]
	voice.value = NAMES[Sound.style()][en]
