class_name SoundMenu
extends GridContainer
## Optionen unter "Sound": drei Lautstaerken, Kampfmusik und Art der Stimmen, jeweils mit Hoerprobe.

signal closed

const KINDS := {"musik": ["Musik", "Music"], "effekte": ["Effekte", "Effects"], "stimmen": ["Stimmen", "Voices"]}
const TUNES := {"a": ["Orchester", "Orchestra"], "b": ["8 Bit", "8 bit"]}
const NAMES := {
	"summen": ["Murmeln", "Murmur"], "vokale": ["Silben", "Syllables"], "blips": ["Weiche Töne", "Soft tones"],
	"marimba": ["Marimba", "Marimba"], "instrument": ["Instrumente", "Instruments"], "ticken": ["Ticken", "Ticking"], "aus": ["aus", "off"],
}

var tune := Plank.new()
var voice := Plank.new()
var back := Plank.new("Zurück", 20, "grey")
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
	for b: Plank in [tune, voice, back]:
		_add(b)
	tune.pressed.connect(func() -> void:
		Sound.set_tune("a" if Sound.tune() == "b" else "b")
		Sound.taste()
		label())
	voice.pressed.connect(func() -> void:
		var all := Sound.STYLES.keys()
		Sound.set_style(all[(all.find(Sound.style()) + 1) % all.size()])
		_say()
		label())
	back.pressed.connect(func() -> void: closed.emit())
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			Sound.untaste()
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
	Sound.voice("chronik", tr("Der erste Frost kam früh. Mit ihm kamen Trommeln aus den Bergen, von allen Seiten."))


func label() -> void:
	var en := int(Lang.english())
	for kind: String in KINDS:
		_notes[kind].text = "%s: %d" % [KINDS[kind][en], Sound.loud(kind)]
	tune.text = ["Kampfmusik: %s", "Battle music: %s"][en] % TUNES[Sound.tune()][en]
	voice.text = ["Stimmen: %s", "Voices: %s"][en] % NAMES[Sound.style()][en]
