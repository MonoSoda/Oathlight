class_name Story
extends RefCounted
## Feldzug: Reihenfolge der Missionen, Entscheidungen und ihre Folgen.

const PATH: Array[int] = [0, 4, 2, 1, 5, 6, 8, 9, 10] # Feuerkette, Nummern aus Levels.LIST
const BEACONS := 9 # so viele Tuerme hat die Kette, wenn der Feldzug fertig ist
const WAVES := 3
const LESSON := 7 # die Uebung, gehoert nicht zum Feldzug
const GENERALS: Array[int] = [5, 6, 8, 9] # Missionen, in denen ein General besiegt wird
const FINAL := 10 # Mission gegen Vharoth

static var _now := {}


## Getroffene Entscheidung oder leer.
static func choice(id: String) -> String:
	return _now[id] if id in _now else Lang.read(id, "")


static func choose(id: String, what: String) -> void:
	_now[id] = what
	Lang._store(id, what)


## Wer am Ende neben Tarin steht
static func friends() -> Array[String]:
	var out: Array[String] = ["sileth", "rauna", "odrun"]
	if choice("pikk") == "verschont":
		out.append("pikk")
	if choice("ysmeth") == "frei":
		out.append("ysmeth")
	if choice("pikk") != "verschont" or choice("urshka") in ["buendnis", "heimkehr"]:
		out.append("urshka")
	return out


## step ist der Platz auf dem Pfad, nicht die Nummer der Mission.
static func open(step: int) -> bool:
	return step == 0 or Lang.won(PATH[step]) or Lang.won(PATH[step - 1]) or Lang.read("alles_offen", false)


## "Kapitel 2: Krummbach", im Wellenmodus nur der Name der Burg.
static func named(level: int) -> String:
	var title := TranslationServer.translate(Levels.LIST[level]["title"])
	var step := PATH.find(level)
	return title if step < 0 else TranslationServer.translate("Kapitel %d: %s") % [step + 1, title]


## Titelbild nach Stand des Feldzugs: 0 Anfang, 1 bis 4 besiegte Generaele, 5 Sieg.
static func stage() -> int:
	if "stage" in _now:
		return _now["stage"]
	if FINAL >= 0 and Lang.won(FINAL):
		return 5
	var n := 0
	for i in GENERALS:
		n += int(Lang.won(i))
	return mini(n, 4)


## Die naechste noch nicht gewonnene Mission.
static func next_step() -> int:
	for i in PATH.size():
		if not Lang.won(PATH[i]):
			return i
	return PATH.size() - 1


## Kapitelkarte vor der Mission
static func card(level: int) -> Dictionary:
	return {
		0: {"chapter": "Erstes Kapitel", "title": "Das Tal am Grauen Fluss", "place": "Westufer, unterhalb von Eichenhof", "time": "Herbst im Jahr 201 des Eids"},
		12: {"chapter": "Erstes Kapitel", "title": "Das Flusstal", "place": "Am Grauen Fluss, unterhalb von Eichenhof", "time": "Der Morgen nach der Nacht, in der die Feuer erloschen"},
		4: {"chapter": "Zweites Kapitel", "title": "Krummbach", "place": "Am Krummen Fluss, eine Tagesreise nach Osten", "time": "Sechs Tage später, im Regen"},
		2: {"chapter": "Drittes Kapitel", "title": "Die Kristallstraße", "place": "Auf dem Weg zum Wachturm", "time": "Spätherbst im Jahr 201 des Eids"},
		1: {"chapter": "Viertes Kapitel", "title": "Die Wacht am Raureifhügel", "place": "Raureifwacht, am Fuß der Berge", "time": "Die Nacht des ersten Frosts"},
		5: {"chapter": "Fünftes Kapitel", "title": "Haus Silberlaub", "place": "Im Riesenwald der Elfen", "time": "Neumond, elf Tage nach dem Frost"},
		6: {"chapter": "Sechstes Kapitel", "title": "Die kalte Esse", "place": "Zwergenstadt am Vulkan Aschenhorn", "time": "Wintersonnenwende im Jahr 201 des Eids"},
		8: {"chapter": "Siebtes Kapitel", "title": "Die Salzebene", "place": "Orkland, einen Tag hinter den Bergen", "time": "Das erste Gewitter im Jahr 202 des Eids"},
		9: {"chapter": "Achtes Kapitel", "title": "Der vergessene Turm", "place": "Im Moor am Rand der alten Karten", "time": "Eine Nacht ohne Mond im Jahr 202 des Eids"},
		10: {"chapter": "Letztes Kapitel", "title": "Die dunkle Feste", "place": "Jenseits des letzten Passes", "time": "Die längste Nacht im Jahr 202 des Eids"},
	}.get(level, {"chapter": "Wellenmodus", "title": "Die Eidwacht", "place": "Älteste Burg des Bundes", "time": "Drei Tore, zehn Wellen"})


## Szenen zu Beginn einer Mission. Orte stehen in den Zahlen aus levels.gd oder als Dorfname.
static func opening(level: int, terrain: Terrain, mission: Mission) -> Array:
	var grow := 1.0 if terrain.castle else Levels.GROW
	var where := func(what: Variant) -> Vector2:
		if what is Vector2:
			return what * grow
		for v in mission.villages:
			if v.title == what:
				return v.at.lerp(v.post, 0.45)
		return terrain.start
	var out: Array = []
	for s: Dictionary in _tale(level):
		var shot := s.duplicate(true)
		if s.has("crew"): # Die Kamera zeigt den Helden mit seinen Trupps, wo immer sie gerade stehen
			var band := mission.relief.crew(s["crew"])
			var mid := Vector2.ZERO
			for m in band:
				mid += m.pos / band.size()
			s = s.merged({"from": [mid / grow] + s["from"].slice(1), "to": [mid / grow] + s["to"].slice(1)}, true)
		for key: String in ["from", "to"]:
			var k: Array = s[key]
			var at: Vector2 = k[0] if s.get("follow", false) else where.call(k[0])
			shot[key] = Vector4(at.x, at.y, k[1], k[2])
		for c: Dictionary in shot.get("cast", []):
			c["at"] = where.call(c["at"])
			if c.has("way"):
				c["way"] = c["way"].map(func(p: Vector2) -> Vector2: return p * grow)
				var ahead: Vector2 = c["way"][0] - c["at"]
				c["face"] = atan2(ahead.x, ahead.y)
			if c.has("look"): # dorthin schaut er, wenn er angekommen ist
				c["look"] = where.call(c["look"])
		if s.has("mark"):
			shot["name_at"] = where.call(s.get("mark_at", s["to"][0]))
			for v in mission.villages:
				if v.title == s["mark"]:
					shot["name_at"] = v.at
					if v.towered and not v.main:
						shot["post"] = v.post
		out.append(shot)
	return out


## Szenen mitten im Kapitel, gleiche Form wie opening, aber schon mit Orten der Karte.
static func scene(id: String, mission: Mission) -> Array:
	if id == "krummbach":
		var e := mission.elder.pos
		return [
			{"from": Vector4(e.x, e.y - 2, 44, 0.35), "to": Vector4(e.x, e.y, 26, 0.1), "secs": 4.5, "text": "Niemand greift zur Waffe. Vor der größten Hütte steht ein alter Goblin mit einem Hornstab und wartet."},
			{"from": Vector4(e.x, e.y, 15, -0.2), "to": Vector4(e.x, e.y, 12, 0.0), "secs": 4.0, "who": "pikk", "mood": "brummt", "mien": "zorn", "act": 1, "text": "Na endlich. Ich bin Pikk. Tritt dir die Füße ab, Mensch, wir haben gerade gefegt."},
			{"from": Vector4(e.x, e.y, 13, 0.15), "to": Vector4(e.x, e.y, 15, 0.0), "secs": 5.0, "who": "pikk", "mien": "zorn", "act": 1, "text": "Als bei uns der Fluss kam, haben wir auch gerufen. Drei Tage lang. Da kam keiner vom Bund. Aber er kam."},
		]
	if id == "aldwin":
		var f := mission.reclaim.at
		var lead := mission.captain()
		var t := lead.pos if lead else f + Vector2(0, 9)
		return [
			{"from": Vector4(f.x, f.y + 2, 34, 0.35), "to": Vector4(f.x, f.y - 3, 44, 0.1), "secs": 5.0, "text": "Tarin hebt das Schwert an die kalte Schale. Einen Atemzug lang geschieht nichts. Dann springt die Flamme über."},
			{"from": Vector4(f.x, f.y - 5, 38, 0.1), "to": Vector4(f.x, f.y - 7, 30, -0.05), "who": "aldwin", "text": "Na also. Erst Eile, dann Feuer, dann Nachdenken. In dieser Reihenfolge hast du es bei mir nie gelernt, Tarin."},
			{"from": Vector4(t.x, t.y, 20, 0.3), "to": Vector4(t.x, t.y, 15, 0.05), "who": "tarin", "mood": "erschrickt", "mien": "staunt", "text": "Aldwin? Ich habe dich fallen sehen."},
			{"from": Vector4(f.x, f.y - 6, 32, -0.15), "to": Vector4(f.x, f.y - 4, 40, 0.1), "secs": 7.0, "who": "aldwin", "text": "Gefallen bin ich, das stimmt. Aber wer hier Wache hielt, bleibt im Feuer, solange es brennt. Neun Türme gibt es, und acht sind dunkel geworden. Diesen hier hast du zurück."},
			{"from": Vector4(f.x, f.y - 4, 40, 0.1), "to": Vector4(f.x, f.y - 2, 54, 0.25), "secs": 7.0, "who": "aldwin", "text": "Unter ihnen schläft etwas, das nicht aufwachen darf. Darum musst du sie alle wieder anzünden, einen nach dem anderen. Nur deine Flamme kann das."},
			{"from": Vector4(t.x, t.y, 16, -0.2), "to": Vector4(t.x, t.y, 19, 0.0), "secs": 4.5, "who": "aldwin", "text": "Aber erst einmal hörst du auf mich. Sie haben das Licht gesehen, und sie kommen zurück. An die Tore, Junge! Und die Schützen auf den Zaun!"},
		]
	var p := mission.hunt.boss.pos if mission.hunt else (mission.tally.boss.pos if mission.tally else (mission.moor.tower() if mission.moor else (mission.relief.throne() if mission.relief else mission.duel.ring())))
	var c := mission.captain()
	var hero := c.pos if c else p + Vector2(0, 14)
	var out: Array = []
	if id == "begegnung":
		out = [
			{"follow": true, "from": Vector4(0, -1, 17, -0.3), "to": Vector4(0, -1, 13, -0.08), "secs": 4.5,
				"cast": [{"kind": "ysmeth", "at": p + Vector2(0, -5), "way": [p + Vector2(0, 2)], "face": 0.0, "pace": 0.35, "stay": true}],
				"who": "ysmeth", "mood": "lacht", "text": "Drei Tage habt ihr gebraucht? Ich hatte schon angefangen, mich zu langweilen."},
			{"from": Vector4(p.x, p.y - 1, 26, 0.2), "to": Vector4(p.x, p.y - 1, 20, 0.05),
				"cast": [{"kind": "darkelf", "at": p + Vector2(-7, -3), "face": 0.3}, {"kind": "darkelf", "at": p + Vector2(7, -3), "face": -0.3}],
				"who": "ysmeth", "mien": "froh", "text": "Uns hat dieser Bund einst im Dunkeln stehen lassen. Seht euch um, meine Lieben, so hell ist er noch. Macht ihn aus."},
			{"from": Vector4(hero.x, hero.y, 20, 0.35), "to": Vector4(hero.x, hero.y, 16, 0.1), "who": "tarin", "mood": "zornig", "text": "Ysmeth Halblicht! Wo du dich auch verkriechst, wir bringen das Feuer mit."},
		]
	elif id == "gestellt":
		out = [
			{"from": Vector4(p.x, p.y - 1, 24, -0.2), "to": Vector4(p.x, p.y - 1, 15, -0.05), "secs": 4.0,
				"cast": [{"kind": "ysmeth", "at": p, "face": 0.0, "stay": true}], "does": {"ysmeth": Squad.RAGE}, "text": "Zum dritten Mal steht sie vor euch, und diesmal ist kein Schatten mehr übrig."},
			{"follow": true, "from": Vector4(-1, -1, 18, 0.15), "to": Vector4(-1, -1, 15, 0.0),
				"cast": [{"kind": "sileth", "at": p + Vector2(9, 5), "way": [p + Vector2(3, 1)], "face": PI, "stay": true}], "who": "sileth", "mien": "staunt", "text": "Wartet! Senkt die Bögen! Sie ist nicht die Einzige, die euch belogen hat."},
		]
	elif id == "frei":
		var g := mission.tally.cage.at
		var o := mission.friend()
		var q := o.pos if o else g + Vector2(0, 6)
		out = [
			{"from": Vector4(g.x, g.y, 26, -0.3), "to": Vector4(g.x, g.y, 20, -0.1), "secs": 3.0, "text": "Das Gitter fällt. Dahinter ist es dunkel, und jemand räuspert sich."},
			{"from": Vector4(q.x, q.y - 1, 18, 0.25), "to": Vector4(q.x, q.y - 1, 13, 0.0),
				"cast": [{"kind": "odrun", "at": q, "face": 0.0, "stay": true}], "who": "odrun", "mien": "zorn", "text": "Na endlich. Vier Monate habe ich auf diese Tür geschimpft. Gebt mir meinen Hammer, dann glüht hier gleich mehr als nur der Berg."},
			{"from": Vector4(hero.x, hero.y, 20, -0.2), "to": Vector4(hero.x, hero.y, 16, 0.0), "who": "tarin", "mood": "lacht", "text": "Odrun Kettengrund, nehme ich an. Bleib in unserer Nähe. Den Rest der Rechnung stellen wir Merrowin gemeinsam."},
		]
	elif id == "zaehler":
		out = [
			{"from": Vector4(p.x, p.y - 1, 26, -0.25), "to": Vector4(p.x, p.y - 1, 17, -0.05), "secs": 4.0,
				"cast": [{"kind": "merrowin", "at": p, "face": 0.0, "stay": true}], "who": "merrowin", "mien": "denkt", "text": "Ah, der Hauptmann. Einen Augenblick bitte, ich schreibe noch den letzten Namen zu Ende. So. Mit wem darf ich weitermachen?"},
			{"from": Vector4(hero.x, hero.y, 20, 0.3), "to": Vector4(hero.x, hero.y, 16, 0.1), "who": "tarin", "mood": "zornig", "text": "Mit deinem eigenen!"},
		]
	elif id == "buchende":
		out = [
			{"from": Vector4(p.x, p.y - 1, 26, 0.25), "to": Vector4(p.x, p.y - 1, 16, 0.0), "secs": 5.0,
				"cast": [{"kind": "merrowin", "at": p, "face": 0.0, "stay": true}, {"kind": "odrun", "at": p + Vector2(8, 6), "way": [p + Vector2(4.5, 3)], "face": PI, "stay": true}],
				"does": {"merrowin": Squad.SHOCK}, "text": "Die Feder fällt ihm aus der Hand. Zum ersten Mal seit hundert Jahren bleibt eine Seite leer."},
			{"from": Vector4(p.x, p.y - 1, 17, -0.2), "to": Vector4(p.x, p.y - 1, 14, 0.0), "secs": 5.0, "text": "Weiter vorn im Buch steht ein Ort, den keine Karte kennt: Hellgrund. Einundneunzig Namen. Daneben, klein: „Vom Rat nie abgeholt.“"},
		]
	elif id == "forderung":
		var host := [{"kind": "urshka", "at": p + Vector2(0, -3), "face": 0.0, "stay": true}, {"kind": "orc", "at": p + Vector2(-13, -14), "face": 0.4, "stay": true}, {"kind": "orc", "at": p + Vector2(13, -14), "face": -0.4, "stay": true}]
		out = [
			{"from": Vector4(p.x, p.y - 6, 54, 0.3), "to": Vector4(p.x, p.y - 4, 38, 0.08), "secs": 4.0, "cast": host, "text": "Auf der Salzebene schweigen die Trommeln. Das hat hier noch niemand erlebt."},
			{"from": Vector4(p.x, p.y - 4, 20, -0.15), "to": Vector4(p.x, p.y - 4, 15, 0.0), "who": "urshka", "mien": "denkt", "act": 1, "text": "Zwei Lager habt ihr genommen, und keins davon von hinten. Gut. Dann müssen nicht noch mehr sterben. Schickt mir euren Hauptmann. Nur ihn."},
			{"from": Vector4(p.x, p.y - 4, 16, 0.15), "to": Vector4(p.x, p.y - 4, 19, 0.0), "who": "urshka", "mood": "knurrt", "mien": "zorn", "act": 1, "text": "Im Hungerjahr standen wir vor euren Toren. Ihr habt sie zugelassen. Er hat uns aufgenommen. Vergiss das nicht, wenn du mir gegenüberstehst."},
			{"from": Vector4(hero.x, hero.y, 20, 0.3), "to": Vector4(hero.x, hero.y, 16, 0.1), "who": "tarin", "mien": "zorn", "act": 1, "text": "Ein Kreis, zwei Klingen, und alle anderen sehen zu. Einverstanden."},
		]
	elif id == "zweikampf":
		var u := mission.duel.boss.pos
		out = [
			{"from": Vector4(p.x, p.y, 58, 0.45), "to": Vector4(p.x, p.y, 44, 0.15), "secs": 3.5, "cast": [{"kind": "urshka", "at": u, "face": 0.0, "stay": true}], "text": "Beide Heere schließen den Kreis. Der Regen trommelt auf das Salz."},
			{"from": Vector4(u.x, u.y - 1, 19, -0.2), "to": Vector4(u.x, u.y - 1, 14, 0.0), "who": "urshka", "mood": "lacht", "text": "Wenn ich aushole, siehst du es kommen. Ich schlage niemanden, der nicht hinsieht."},
		]
	elif id == "verschont":
		out = [
			{"from": Vector4(p.x, p.y - 4, 24, 0.25), "to": Vector4(p.x, p.y - 4, 16, 0.0), "cast": [{"kind": "urshka", "at": p + Vector2(0, -4), "face": 0.0, "stay": true}], "who": "urshka", "mood": "knurrt", "mien": "zorn", "text": "Bleib liegen, dann bleibst du leben. Holt euren Hauptmann ab! Wenn er wieder stehen kann, soll er wiederkommen."},
		]
	elif id == "wolf":
		var r := mission.friend()
		var q := r.pos if r else hero
		out = [
			{"from": Vector4(q.x, q.y - 1, 22, 0.3), "to": Vector4(q.x, q.y - 1, 13, 0.05), "secs": 3.5, "cast": [{"kind": "rauna", "at": q, "face": 0.0}], "who": "rauna", "mood": "knurrt", "mien": "staunt", "act": 2, "text": "Nicht jetzt! Bitte nicht jetzt ... Geht weg von mir!"},
			{"from": Vector4(q.x, q.y - 1, 15, -0.1), "to": Vector4(q.x, q.y - 1, 21, 0.1), "secs": 3.5, "cast": [{"kind": "rauna", "at": q, "face": 0.0, "beast": true}], "text": "Wo Rauna eben noch stand, steht ein Wolf, so hoch wie ein Pferd. In seinem Blick ist noch jemand."},
			{"from": Vector4(hero.x, hero.y, 20, 0.3), "to": Vector4(hero.x, hero.y, 16, 0.1), "who": "tarin", "mien": "trauer", "act": 1, "text": "Niemand geht hier weg. Rauna! Hör auf meine Stimme. Wir bleiben bei dir."},
		]
	elif id == "gespraech":
		out = [
			{"from": Vector4(p.x, p.y - 1, 30, 0.25), "to": Vector4(p.x, p.y - 1, 18, 0.0), "secs": 4.5,
				"cast": [{"kind": "urshka", "at": p + Vector2(-3, -2), "face": 1.2, "stay": true}, {"kind": "captain", "at": p + Vector2(3, 0), "face": -1.6, "stay": true}],
				"does": {"urshka": Squad.GRIEF}, "text": "Urshka lässt ihre Glefe sinken. Hinter ihr hebt kein einziger Ork die Waffe."},
		]
	elif id == "verrat":
		var n := mission.level["camp"] as Vector2
		out = [
			{"from": Vector4(n.x, n.y + 8, 46, -0.3), "to": Vector4(n.x, n.y + 10, 30, 0.0), "secs": 4.0,
				"cast": [{"kind": "qarrith", "at": n + Vector2(0, 4), "way": [n + Vector2(0, 12)], "face": 0.0, "pace": 0.35, "stay": true}, {"kind": "imp", "at": n + Vector2(-13, 1), "face": 0.0, "stay": true}, {"kind": "undead", "at": n + Vector2(14, -2), "face": 0.0, "stay": true}],
				"text": "Da klatscht jemand. Langsam und sehr höflich."},
			{"from": Vector4(n.x, n.y + 11, 17, 0.15), "to": Vector4(n.x, n.y + 11, 13, 0.0), "who": "qarrith", "mood": "kichert", "mien": "froh", "act": 8, "text": "Ein Zweikampf! Und so fair, ich hatte beinahe Tränen in den Augen. Qarrith mein Name, sehr erfreut. Ich soll euch alle umbringen. Verzeihung, das klang jetzt sehr direkt."},
			{"from": Vector4(p.x, p.y - 3, 20, -0.2), "to": Vector4(p.x, p.y - 3, 15, 0.0), "cast": [{"kind": "urshka", "at": p + Vector2(0, -3), "face": 0.5, "stay": true}], "who": "urshka", "mood": "bruellt",
				"text": "Wir hatten eine Abmachung, Dämon!" if choice("urshka") != "buendnis" else "Mein Volk steht heute beim Bund, Dämon! Sag das deinem Herrn!"},
			{"from": Vector4(n.x, n.y + 11, 15, 0.0), "to": Vector4(n.x, n.y + 11, 18, -0.1), "who": "qarrith", "mien": "denkt", "act": 1, "text": "Hattet ihr, ja. Er hat sie nie halten wollen. Das hätte ich vielleicht nicht sagen sollen. Nun denn: alle zusammen, bitte!" if choice("urshka") != "buendnis" else "Verständlich. Er wollte euch ja ohnehin an Somnar verfüttern. Das hätte ich vielleicht nicht sagen sollen. Nun denn: alle zusammen, bitte!"},
		]
	elif id == "abgang":
		out = [
			{"follow": true, "from": Vector4(0, -1, 17, 0.2), "to": Vector4(0, -1, 14, 0.0),
				"cast": [{"kind": "qarrith", "at": mission.level["camp"] + Vector2(0, 14), "face": 0.0, "stay": true}], "who": "qarrith", "mien": "staunt", "text": "Das war beeindruckend. Ehrlich. Vharoth hat Angst vor euch, wisst ihr das? Oh. Bitte vergesst, dass ich das gesagt habe."},
			{"from": Vector4(hero.x, hero.y, 20, 0.3), "to": Vector4(hero.x, hero.y, 16, 0.1), "who": "tarin", "mood": "fragt", "text": "Er hat Angst. Dann gehen wir jetzt nachsehen, wovor."},
		]
	elif id == "laternen":
		out = [
			{"from": Vector4(p.x, p.y + 8, 74, 0.35), "to": Vector4(p.x, p.y + 6, 54, 0.1), "secs": 5.0, "text": "Die Dunkelheit reißt auf wie ein altes Tuch. Dahinter steht ein Turm, den keine Karte des Bundes mehr kennt."},
			{"from": Vector4(hero.x, hero.y, 20, 0.3), "to": Vector4(hero.x, hero.y, 16, 0.1), "who": "tarin", "mood": "denkt", "text": "Ein Wachturm des Bundes. Warum steht der in keinem Buch?"},
		]
	elif id == "turm":
		var q := p + Vector2(0, 14)
		out = [
			{"from": Vector4(q.x, q.y, 34, -0.3), "to": Vector4(q.x, q.y - 1, 18, -0.05), "secs": 4.5,
				"cast": [{"kind": "qarrith", "at": q + Vector2(0, -3), "way": [q], "face": 0.0, "pace": 0.35, "stay": true}], "who": "qarrith", "mood": "kichert", "mien": "froh", "act": 8, "text": "Willkommen, willkommen! Ihr habt die Laternen angezündet, wie aufmerksam. Es war doch sehr dunkel hier. Das war allerdings Absicht."},
			{"from": Vector4(hero.x, hero.y, 20, 0.3), "to": Vector4(hero.x, hero.y, 16, 0.1), "who": "tarin", "text": "Wir suchen das Wachbuch dieses Turms, Qarrith."},
			{"from": Vector4(q.x, q.y - 1, 16, 0.15), "to": Vector4(q.x, q.y + 3, 40, 0.0), "secs": 5.0,
				"cast": [{"kind": "qarrith", "at": q, "face": 0.0, "stay": true}, {"kind": "qarrith", "at": q + Vector2(-9, 3), "face": 0.0, "stay": true}, {"kind": "qarrith", "at": q + Vector2(9, 3), "face": 0.0, "stay": true}, {"kind": "qarrith", "at": q + Vector2(4.5, -4), "face": 0.0, "stay": true}],
				"who": "qarrith", "mood": "gluckst", "text": "Das darf ich euch nicht geben. Aber fangen dürft ihr mich gern. Einen von uns jedenfalls. Und achtet bitte nicht auf das, was ich sage."},
		]
	elif id == "wachbuch":
		var q := p + Vector2(0, 15)
		var both := [{"kind": "qarrith", "at": q + Vector2(-2.4, 0), "face": 0.8, "stay": true}, {"kind": "captain", "at": q + Vector2(2.4, 1), "face": -1.2, "stay": true}]
		out = [
			{"from": Vector4(q.x, q.y, 40, 0.3), "to": Vector4(q.x, q.y, 22, 0.05), "secs": 4.5, "cast": both, "text": "Qarrith setzt sich auf die Stufen des Turms. Er holt ein altes Buch aus dem Mantel und schlägt die letzte Seite auf."},
			{"from": Vector4(q.x - 1, q.y - 1, 15, -0.2), "to": Vector4(q.x - 1, q.y - 1, 13, 0.0), "secs": 7.0, "cast": both, "who": "qarrith", "mien": "trauer", "text": "„Wächter Vharoth, neunzigste Nacht. Ein Heer steht vor Hellgrund. Meine Frau und meine Tochter sind im Tal. Schickt Hilfe. Der Laufbote heißt Tarin Wehrfeld.“"},
			{"from": Vector4(q.x + 1, q.y, 15, 0.25), "to": Vector4(q.x + 1, q.y, 13, 0.05), "secs": 6.0, "cast": both, "who": "tarin", "mood": "erschrickt", "text": "Der versiegelte Brief. Ich war vierzehn. Ich habe ihn abgegeben und nie gefragt, was darin stand."},
			{"from": Vector4(q.x - 1, q.y - 1, 14, 0.0), "to": Vector4(q.x - 1, q.y - 1, 17, -0.15), "secs": 7.0, "cast": both, "who": "qarrith", "mien": "trauer", "act": 1, "text": "Der Rat hat ihn gelesen. Dann ließ er den Pass verriegeln, mit dem Tal auf der falschen Seite. So waren alle anderen sicher. Den Brief haben sie verbrannt."},
			{"from": Vector4(q.x, q.y + 2, 24, 0.2), "to": Vector4(q.x, q.y + 6, 44, 0.35), "secs": 7.0, "cast": both, "who": "qarrith", "mien": "trauer", "act": 1, "text": "Hier unten war er zu Hause, sein Feuerturm stand oben am Pass. Ohne Wächter erlöschen alle neun Feuer. Also blieb er dort und sah zu, bis hier kein Licht mehr brannte. Das Moor hat Hellgrund behalten."},
			{"from": Vector4(q.x + 1, q.y, 15, 0.2), "to": Vector4(q.x + 1, q.y, 13, 0.0), "secs": 5.0, "cast": both, "who": "tarin", "mien": "trauer", "text": "Er hat uns alle gerettet. Und niemand hat es je gesagt."},
			{"from": Vector4(q.x - 1, q.y - 1, 17, -0.2), "to": Vector4(q.x - 1, q.y - 1, 14, 0.0), "secs": 7.0, "cast": both, "who": "qarrith", "mien": "denkt", "act": 1, "text": "Er wachte weiter, bis der Hass sein Feuer violett färbte. Dann ging er zu allen, die euer Bund je vor der Tür stehen ließ: Orks, Goblins, Dunkelelfen. Er musste nicht lange reden."},
			{"paint": "das_auge", "from": Vector4(q.x, q.y, 24, 0.2), "to": Vector4(q.x, q.y, 24, 0.2), "secs": 7.0, "who": "qarrith", "mien": "denkt", "text": "Unter uns allen liegt Somnar, der Gott der Albträume. Die neun Feuer halten ihn im Schlaf. Gerade blinzelt er. Ich fürchte, das ist kein gutes Zeichen."},
			{"from": Vector4(q.x - 1, q.y - 1, 17, 0.2), "to": Vector4(q.x - 1, q.y - 1, 13, 0.0), "secs": 7.0, "cast": both, "who": "qarrith", "mien": "zorn", "act": 1, "text": "Jetzt will er Somnar auf alle loslassen, die ihn im Stich ließen. Danach gäbe es keinen Eid mehr, an dem jemand zerbricht. Und auch sonst niemanden. Das sage ich euch mit Absicht."},
			{"from": Vector4(q.x - 1, q.y - 1, 14, 0.15), "to": Vector4(q.x - 1, q.y - 1, 16, 0.0), "secs": 6.0, "cast": both, "who": "qarrith", "mien": "denkt", "act": 1, "text": "Er glaubt, er hätte nichts mehr zu verlieren. Aber wer so lange um eine Familie trauert, hat noch ein Herz. Sagt ihm bloß nicht, dass ihr das von mir habt."},
			{"from": Vector4(q.x + 1, q.y, 15, -0.2), "to": Vector4(q.x + 1, q.y, 13, 0.0), "secs": 4.0, "cast": both, "who": "tarin", "mien": "froh", "act": 1, "text": "Komm mit uns. Du musst ihm nicht mehr dienen."},
			{"from": Vector4(q.x - 1, q.y - 1, 14, 0.1), "to": Vector4(q.x - 1, q.y - 1, 20, -0.1), "secs": 6.5, "cast": both, "who": "qarrith", "mien": "trauer", "act": 8, "text": "Zu freundlich. Aber jemand sollte hier Wache halten, es war schon viel zu lange keiner da. Geht nur. Und nehmt das Buch mit. Darin stehen alle, die hier gelebt haben."},
		]
	elif id == "tor":
		var g := mission.relief.mouth()
		out = [
			{"from": Vector4(g.x, g.y + 6, 52, 0.3), "to": Vector4(g.x, g.y, 36, 0.05), "secs": 4.5, "text": "Das Eis am Tor bricht. Dahinter ist es still. Kein Horn, kein Ruf, nur Schnee."},
			{"from": Vector4(hero.x, hero.y, 20, 0.3), "to": Vector4(hero.x, hero.y, 16, 0.1), "who": "tarin", "mien": "froh", "act": 7, "text": "Sileth, Odrun, Rauna, zu mir! Dieses letzte Stück gehen wir zusammen."},
		]
	elif id == "vharoth":
		out = [
			{"from": Vector4(p.x, p.y + 2, 40, -0.3), "to": Vector4(p.x, p.y - 1, 20, -0.05), "secs": 5.0,
				"cast": [{"kind": "vharoth", "at": p, "face": 0.0, "stay": true}], "who": "vharoth", "mien": "trauer", "act": 1, "text": "Halt. Wer da? So habe ich jede Nacht gefragt. Es hat nie jemand geantwortet."},
			{"from": Vector4(hero.x, hero.y, 20, 0.3), "to": Vector4(hero.x, hero.y, 16, 0.1), "who": "tarin", "mien": "zorn", "act": 7, "text": "Vharoth! Wir wissen, was in Hellgrund geschah. Hör uns an!"},
			{"from": Vector4(p.x, p.y - 1, 17, 0.2), "to": Vector4(p.x, p.y - 1, 14, 0.0), "secs": 5.0,
				"cast": [{"kind": "vharoth", "at": p, "face": 0.0, "stay": true}], "who": "vharoth", "mood": "knurrt", "mien": "zorn", "text": "Dann wisst ihr es ja. Meine Ilva hat nach mir gerufen, und ich stand allein an eurem Turm. Kein Eid soll je wieder so etwas verlangen."},
			{"from": Vector4(p.x, p.y - 1, 15, -0.1), "to": Vector4(p.x, p.y - 1, 22, 0.1), "secs": 4.5,
				"cast": [{"kind": "vharoth", "at": p, "face": 0.0, "stay": true}], "who": "vharoth", "mien": "zorn", "act": 2, "text": "Ich lösche eure Eide aus, einen nach dem anderen. Dann wacht Somnar auf und holt alle, die uns im Stich ließen. Und ich darf endlich gehen."},
		]
	elif id == "dunkel":
		out = [
			{"paint": "ausbruch", "from": Vector4(hero.x, hero.y, 34, 0.3), "to": Vector4(hero.x, hero.y, 34, 0.3), "secs": 7.0, "text": "Alle Feuer sind aus. Hinter der Feste richtet sich etwas auf, das größer ist als die Berge. Somnar ist wach."},
			{"from": Vector4(hero.x, hero.y, 34, 0.3), "to": Vector4(hero.x, hero.y, 20, 0.05), "secs": 5.0, "does": {"captain": Squad.GRIEF}, "text": "Die Flamme an Tarins Schwert ist fort. Zum ersten Mal, seit er den Eid gesprochen hat, ist ihm kalt."},
			{"from": Vector4(hero.x, hero.y, 18, -0.2), "to": Vector4(hero.x, hero.y, 15, 0.0), "who": "tarin", "mood": "atmet", "text": "Zum Torfeuer, schnell! Bevor er die Dörfer erreicht."},
		]
	elif id == "vier":
		out = [
			{"paint": "heimsuchung", "from": Vector4(hero.x, hero.y, 34, 0.3), "to": Vector4(hero.x, hero.y, 34, 0.3), "secs": 7.5, "text": "Vier Eide brennen wieder, aber Somnar lässt sich nicht mehr halten. Er greift über die Berge, und im Tal brennt Dorf um Dorf."},
			{"from": Vector4(hero.x, hero.y, 18, 0.2), "to": Vector4(hero.x, hero.y, 30, -0.05), "secs": 5.5, "does": {"captain": Squad.SHOCK}, "text": "Oben in der Feste senkt Vharoth die Glefe. Er hört die Schreie aus dem Tal und rührt sich nicht."},
			{"from": Vector4(hero.x, hero.y, 18, -0.2), "to": Vector4(hero.x, hero.y, 15, 0.0), "secs": 5.0, "who": "tarin", "mood": "ruft", "mien": "zorn", "act": 7, "text": "Wir allein schaffen es nicht. Ich muss zu Vharoth. Er soll sehen, was er getan hat!"},
		]
	elif id == "abloesung":
		var q := p + Vector2(0, 5)
		var his := q + Vector2(-2.6, 0)
		var mine := q + Vector2(2.6, 1)
		var him := {"kind": "captain", "at": mine, "face": -1.2}
		var both := [{"kind": "vharoth", "at": his, "face": 0.9}, him]
		var looks := [{"kind": "vharoth", "at": his, "face": 0.1}, him]
		var bare := [{"kind": "vharoth_frei", "at": his, "face": 0.9, "lamp": true}, him, {"kind": "glefe", "at": his + Vector2(-2.8, -1.6), "face": 0.5}]
		var left := [him, {"kind": "glefe", "at": his, "face": 0.5, "lamp": true}]
		out = [
			{"from": Vector4(q.x, q.y, 40, 0.3), "to": Vector4(q.x, q.y, 24, 0.12), "solo": true, "secs": 5.0, "cast": both, "who": "tarin", "mood": "ruft", "mien": "zorn", "act": 7, "text": "Sieh hin, Vharoth! Dort unten brennen Dörfer. Das ist nicht der Rat. Das sind Leute, die deinen Namen nie gehört haben!"},
			{"from": Vector4(q.x - 1, q.y - 4, 19, -0.2), "to": Vector4(q.x - 1, q.y - 4, 16, 0.0), "secs": 5.5, "cast": both, "who": "vharoth", "mood": "knurrt", "mien": "zorn", "act": 2, "text": "Mir hat auch niemand geholfen. Jetzt wissen sie, wie das ist."},
			{"paint": "heimsuchung", "from": Vector4(q.x, q.y, 24, 0.1), "to": Vector4(q.x, q.y, 24, 0.1), "secs": 7.5, "text": "Unten ruft ein Mädchen nach seinem Vater. Er streckt die Hand nach ihr aus, aber das Feuer lässt ihn nicht durch."},
			{"from": Vector4(q.x - 2, q.y - 4, 17, -0.15), "to": Vector4(q.x - 2, q.y - 4, 13, 0.05), "secs": 6.0, "cast": looks, "who": "vharoth", "mien": "staunt", "act": 5, "text": "Ilva? Nein. Aber genau so hat sie gerufen. Genau so."},
			{"from": Vector4(q.x - 1, q.y - 4, 18, 0.2), "to": Vector4(q.x - 1, q.y - 4, 15, 0.05), "secs": 7.0, "cast": both, "who": "vharoth", "mien": "trauer", "act": 4, "text": "Du bist der Junge, der meinen Brief trug. Niemand kam. Und nun bin ich es, der diesem Vater das Kind nimmt. Was habe ich getan?"},
			{"from": Vector4(q.x + 1, q.y - 4, 18, 0.2), "to": Vector4(q.x + 1, q.y - 4, 15, 0.05), "secs": 5.0, "cast": both, "who": "tarin", "mien": "zorn", "act": 1, "text": "Das kann ich dir nicht verzeihen. Aber noch leben sie. Hilf mir!"},
			{"from": Vector4(q.x - 1, q.y - 3, 24, 0.2), "to": Vector4(q.x - 1, q.y - 4, 16, 0.0), "secs": 7.0, "cast": bare, "who": "waechter", "mien": "denkt", "act": 1, "text": "Verzeih mir nicht. Halte nur dein Schwert bereit. Ich zwinge ihn in die Knie, und du schließt das Siegel. Diesmal kommt jemand."},
			{"paint": "opfer", "from": Vector4(q.x, q.y, 24, 0.1), "to": Vector4(q.x, q.y, 24, 0.1), "secs": 7.0, "text": "An seiner Glefe wird die Flamme wieder golden. Dann springt der alte Wächter dem Gott entgegen und zerschlägt ihm die Maske."},
			{"paint": "gebannt", "from": Vector4(q.x, q.y, 24, 0.1), "to": Vector4(q.x, q.y, 24, 0.1), "secs": 7.5, "text": "„Jetzt, Junge!“ Tarin hebt das Schwert, und das Siegel schließt sich. Die Ketten ziehen Somnar hinab in den Schlaf."},
			{"song": "ende", "from": Vector4(q.x - 1, q.y - 3, 24, 0.2), "to": Vector4(q.x - 1, q.y - 4, 16, 0.0), "secs": 6.5, "hour": [0.8, 0.9], "cast": bare, "does": {"vharoth_frei": Squad.GRIEF, "captain": Squad.GRIEF}, "text": "Dann ist es still. Vharoth steht noch, auf die Stufen seines Turms gestützt. Aber seine Kraft ist verbrannt."},
			{"from": Vector4(q.x - 1, q.y - 4, 16, -0.15), "to": Vector4(q.x - 1, q.y - 4, 13, 0.05), "secs": 7.5, "hour": [0.9, 0.93], "cast": bare, "who": "waechter", "mien": "froh", "text": "Das Mädchen, hat es seinen Vater? Gut. Hörst du? Jemand stolpert über die dritte Stufe. Das ist Ilva. Sie kommen mich abholen."},
			# Der Morgen kommt. Er ist nicht mehr da
			{"from": Vector4(q.x - 1, q.y - 2, 18, 0.0), "to": Vector4(q.x - 1, q.y + 1, 30, 0.08), "secs": 7.0, "hour": [0.93, 0.96], "cast": left, "does": {"captain": Squad.BOW}, "text": "Als es hell wird, ist er fort. Tarin schreibt ihn in das alte Buch, zu seiner Frau und seiner Tochter: „Wächter Vharoth. Wache beendet.“"},
			{"from": Vector4(q.x, q.y + 1, 30, 0.08), "to": Vector4(q.x, q.y + 8, 58, 0.3), "secs": 7.5, "hour": [0.96, 0.985], "cast": left, "text": "Vergessen wird niemand, was er getan hat. Das Leid nicht, und auch nicht die Nacht, in der er doch noch kam. Seine Laterne brennt weiter."},
		]
		var fires: Array = mission.relief.fires.map(func(b: Brazier) -> Vector2: return b.at)
		var f: Vector2 = fires[1]
		var w: Vector2 = fires[0]
		var o: Vector2 = fires[2]
		if choice("ende") == "wache":
			# Odrun steht neben Pikk, oder neben Urshka, wenn er nicht dabei ist
			var pals := friends()
			var next := "haeuptling" if "pikk" in pals else "urshka"
			var folk: Array = ["ysmeth", "sileth", "rauna", next, "odrun", "captain"]
			if next != "urshka":
				folk.append("urshka")
			folk = folk.filter(func(k: String) -> bool: return k in ["captain", "haeuptling"] or k in pals)
			var ring: Array = []
			var spot := {}
			for i in folk.size():
				var a := (i - (folk.size() - 1) / 2.0) * 0.44
				spot[folk[i]] = f + Vector2(sin(a), cos(a)) * 11.0
				ring.append({"kind": folk[i], "at": spot[folk[i]], "face": a + PI})
			var two: Vector2 = (spot["odrun"] + spot[next]) / 2.0
			# Fuers Gespraech drehen sich die beiden einander zu
			var chat := ring.map(func(c: Dictionary) -> Dictionary: return c.merged({"face": 1.0}, true) if c["kind"] == "odrun" else (c.merged({"face": -0.9}, true) if c["kind"] == next else c))
			var small := next == "haeuptling"
			out += [
				{"from": Vector4(f.x, f.y + 4, 26, 0.3), "to": Vector4(f.x, f.y + 4, 36, 0.05), "secs": 7.0, "hour": [0.61, 0.645], "cast": ring, "text": "Am Abend hängt ein neuer Wachplan am Tor. Elfen, Zwerge, Menschen, Tiervolk, Orks und Goblins stehen darauf. Niemand hat zwei Nächte hintereinander." if small else "Am Abend hängt ein neuer Wachplan am Tor. Elfen, Zwerge, Menschen, Tiervolk und Orks stehen darauf. Niemand hat zwei Nächte hintereinander."},
				{"from": Vector4(two.x, two.y - 2, 19, -0.3), "to": Vector4(two.x, two.y - 2, 15, -0.12), "secs": 5.0, "hour": [0.645, 0.665], "cast": chat, "who": "odrun", "mood": "lacht", "text": "Wer hat mich neben den Goblin gestellt? Ach, egal. Rück mal ein Stück, Kleiner, und gib mir die Decke." if small else "Wer hat mich neben die Generalin gestellt? Ach, egal. Rück mal ein Stück, Große, und gib mir die Decke."},
			]
			if small:
				out.append({"from": Vector4(two.x, two.y - 2, 16, 0.3), "to": Vector4(two.x, two.y - 2, 14, 0.12), "secs": 4.0, "hour": [0.665, 0.68], "cast": chat, "who": "pikk", "mood": "kichert", "text": "Halbe Decke, halbe Wache, Zwergin. Und wehe, du schnarchst."})
			out += [
				{"from": Vector4(w.x, w.y + 3, 34, 0.35), "to": Vector4(w.x, w.y + 3, 28, 0.1), "secs": 4.5, "hour": [0.69, 0.71], "cast": [{"kind": "archer", "men": 3, "at": w + Vector2(-7, 6), "face": 2.4}, {"kind": "guard", "men": 2, "at": w + Vector2(7, 7), "face": -2.4}], "text": "So hält der Eid. Weil jede Nacht jemand kommt und sagt: Geh schlafen, ich bin dran. Ende."},
				{"from": Vector4(o.x, o.y + 3, 28, -0.1), "to": Vector4(o.x, o.y + 3, 34, -0.35), "secs": 4.5, "hour": [0.71, 0.73], "cast": [{"kind": "wolf", "men": 3, "at": o + Vector2(-7, 7), "face": 2.4}, {"kind": "dwarf", "men": 2, "at": o + Vector2(7, 6), "face": -2.4}]},
				{"from": Vector4(f.x, f.y + 5, 30, 0.1), "to": Vector4(0, f.y + 10, 120, 0.25), "secs": 6.0, "hour": [0.73, 0.78], "show": fires, "cast": ring},
				{"from": Vector4(0, f.y + 10, 120, 0.25), "to": Vector4(0, f.y + 10, 170, 0.6), "hour": [0.78, 0.8], "show": fires, "credits": _credits(folk), "secs": Intro.roll_time(_credits(folk))},
			]
		else:
			var one := [{"kind": "vorleser", "at": q + Vector2(0, 2), "face": 0.0}]
			var sits := [{"kind": "wache", "at": p + Vector2(0, 9), "face": 0.15, "lamp": true}]
			var seat := p + Vector2(0, 8)
			out += [
				{"from": Vector4(q.x, q.y, 22, 0.25), "to": Vector4(q.x, q.y, 16, 0.0), "secs": 6.0, "hour": [0.61, 0.645], "cast": one, "who": "tarin", "mien": "trauer", "text": "Geht nach Hause, alle. Jemand muss hierbleiben, und ich habe es versprochen."},
				{"from": Vector4(seat.x, seat.y, 14, -0.25), "to": Vector4(seat.x, seat.y, 22, 0.05), "secs": 7.0, "hour": [0.68, 0.78], "cast": sits, "text": "Tarin füllt die Laterne, setzt sich auf die Stufen und schreibt in das alte Buch: „Erste Nacht. Alles ruhig.“"},
				{"from": Vector4(w.x, w.y, 30, 0.35), "to": Vector4(w.x, w.y, 36, 0.1), "secs": 4.0, "hour": [0.78, 0.8], "text": "Die Feuer brennen wieder, vom Tal bis zum letzten Pass. Und in jeder Stadt fragt nun jemand: Wer löst Tarin ab? Ende."},
				{"from": Vector4(o.x, o.y, 36, -0.1), "to": Vector4(o.x, o.y, 30, -0.35), "secs": 4.0, "hour": [0.8, 0.8]},
				{"from": Vector4(seat.x, seat.y, 30, 0.1), "to": Vector4(0, seat.y + 26, 120, 0.3), "secs": 6.0, "hour": [0.8, 0.8], "show": fires, "cast": sits},
				{"from": Vector4(0, seat.y + 26, 120, 0.3), "to": Vector4(0, seat.y + 30, 170, 0.6), "hour": [0.8, 0.8], "show": fires, "credits": _credits([]), "secs": Intro.roll_time(_credits([]))},
			]
	return out


## Abspann. Mit Verbuendeten laeuft der neue Wachplan durch, allein Tarins Wachbuch.
static func _credits(folk: Array) -> Array:
	var gold := Color("e9b44a")
	var pale := Color("fff6dc")
	var dim := Color("a9b2d0")
	var out: Array = [["Oathlight", 52, gold], ["", 20, dim]]
	if folk.is_empty():
		out += [["Aus Tarins Wachbuch", 24, gold]]
		for t: String in ["Erste Nacht. Alles ruhig.", "Zweite Nacht. Die dritte Stufe knarrt wirklich.", "Neunte Nacht. Jemand hat Öl vor das Tor gestellt.", "Dreißigste Nacht. Unten im Tal ziehen Laternen den Weg herauf."]:
			out.append([t, 20, pale])
	else:
		out += [["Der neue Wachplan", 24, gold]]
		var line := {"sileth": "Sileth vom Haus Silberlaub", "odrun": "Odrun Kettengrund", "haeuptling": "Pikk (Häuptling von Krummbach)", "rauna": "Rauna Grauwind", "urshka": "Urshka Breitnarbe (Generalin)", "ysmeth": "Ysmeth Halblicht (Generalin)", "captain": "Tarin Wehrfeld (Hauptmann)"}
		for who: String in folk:
			out.append([line[who], 20, pale])
		out += [["Falk (Bote)", 20, pale], ["Dagna (Grubenmeisterin)", 20, pale], ["", 10, dim], ["Dienstfrei: Vharoth", 20, dim]]
	out += [["", 34, dim], ["Ein Spiel von MonoSoda", 22, gold], ["", 20, dim],
		["Gebaut mit der Godot Engine", 18, dim], ["Instrumente: MuseScore General", 18, dim], ["Schrift: Jersey 15", 18, dim], ["", 60, dim],
		["Danke fürs Spielen!", 34, gold]]
	return out


## from und to: Ort, Abstand und Schwenk der Kamera. Mit follow ist der Ort der Abstand zum ersten Darsteller.
static func _tale(level: int) -> Array:
	match level:
		12:
			return [
				{"from": [Vector2(75, -40), 78.0, 0.45], "to": [Vector2(76, -52), 60.0, 0.15], "text": "Der Fremde trug eine Maske und ging in einer einzigen Nacht von Turm zu Turm. Wo er gewesen war, brannte kein Feuer mehr."},
				{"from": ["start", 22.0, 0.35], "to": ["start", 18.0, 0.1], "text": "In Aldwins Turm diente Tarin Wehrfeld. Aldwin ist tot. Geblieben ist eine Flamme, und sie brennt an Tarins Schwert."},
				{"follow": true, "from": [Vector2(0, -6), 36.0, -0.5], "to": [Vector2(0, -6), 30.0, -0.15],
					"cast": [{"kind": "goblin", "at": Vector2(74, 4), "way": [Vector2(74, 20), Vector2(66, 40)]}, {"kind": "orc", "at": Vector2(73, -3), "way": [Vector2(73.5, 14), Vector2(72, 28)]}],
					"text": "Noch vor dem Morgen kamen die Goblins. Zuerst über die Straße, dann in die Häuser."},
				{"from": ["Bachweiler", 46.0, 0.35], "to": ["Bachweiler", 52.0, 0.0], "mark": "Bachweiler", "foe": true, "text": "Bachweiler gehört ihnen jetzt. Wer die Burg angreift, bekommt es von dort mit Verstärkung zu tun."},
				{"from": ["Schartenburg", 58.0, -0.4], "to": ["Schartenburg", 76.0, -0.1], "mark": "Schartenburg", "foe": true, "text": "Mitten in der Schartenburg steht Aldwins Turm. Ein Zaun umgibt sie, mit einem Tor im Süden und einem im Westen. Wer den Schleichweg findet, kommt ungesehen dahinter."},
				{"from": ["Eichenhof", 50.0, 0.3], "to": ["Eichenhof", 42.0, 0.05], "mark": "Eichenhof", "text": "Nur Eichenhof wehrt sich noch. Eine Handvoll Speerträger und Pioniere steht dort zwischen den Goblins und den Häusern."},
				{"follow": true, "from": [Vector2(-1, 0), 20.0, 2.5], "to": [Vector2(-3, 0), 27.0, 2.9],
					"cast": [{"kind": "herald", "at": Vector2(-75, 69), "way": [Vector2(-80, 74), Vector2(-84.5, 86.5), Vector2(-94.2, 90.6)], "look": "start", "pace": 1.0, "stay": true}],
					"text": "An diesem Morgen schicken sie den Boten Falk los. Er soll jemanden finden, der noch kämpft."},
				{"from": ["start", 40.0, -0.2], "to": ["start", 34.0, 0.0], "who": "bote", "mien": "staunt", "text": "Hauptmann Tarin! Die Goblins stürmen Eichenhof! Unsere Leute halten nicht mehr lange durch, kommt schnell!"},
				{"from": ["start", 20.0, 0.3], "to": ["start", 24.0, 0.1], "who": "tarin", "mien": "zorn", "act": 7, "text": "Aldwin hat mir beigebracht, wie man ein Feuer hütet. Heute geht keines mehr aus. Mir nach!"},
			]
		0:
			return [
				{"from": [Vector2(-20, 34), 74.0, 0.45], "to": [Vector2(12, 32), 58.0, 0.2], "text": "Zweihundert Jahre lang brannten die Eidfeuer über dem Tal am Grauen Fluss. Dann erloschen sie in einer einzigen Nacht. Nur an Tarins Schwert brennt noch eine Flamme."},
				{"follow": true, "from": [Vector2(0, -6), 36.0, -0.5], "to": [Vector2(0, -6), 30.0, -0.15],
					"cast": [{"kind": "goblin", "at": Vector2(73, -14), "way": [Vector2(72, 8), Vector2(66, 38)]}, {"kind": "orc", "at": Vector2(73.5, -21), "way": [Vector2(73, 2), Vector2(71, 20)]}, {"kind": "ogre", "at": Vector2(73.7, -27), "way": [Vector2(73, -6), Vector2(72, 14)]}],
					"text": "Noch vor dem Morgen kam die Horde. Zuerst über die Straße, dann in die Häuser."},
				{"from": ["Bachweiler", 46.0, 0.35], "to": ["Bachweiler", 52.0, 0.0], "mark": "Bachweiler", "foe": true,
					"cast": [{"kind": "goblin", "at": Vector2(50, 42), "face": 2.4}],
					"text": "Wer in Bachweiler nicht fliehen konnte, dient ihr jetzt."},
				{"from": ["Schartenburg", 48.0, -0.4], "to": ["Schartenburg", 62.0, -0.1], "mark": "Schartenburg", "foe": true,
					"cast": [{"kind": "orc", "at": Vector2(66, -66), "face": -1.6}],
					"text": "Ihr Anführer sitzt in der Schartenburg und zählt seine Beute. Fällt der Turm vor seinen Mauern, ist das Tal frei."},
				{"follow": true, "from": [Vector2(-1, 0), 20.0, 2.5], "to": [Vector2(-3, 0), 27.0, 2.9],
					"cast": [{"kind": "herald", "at": Vector2(-75, 69), "way": [Vector2(-80, 74), Vector2(-84.5, 86.5), Vector2(-94.2, 90.6)], "look": "start", "pace": 1.0, "stay": true}],
					"text": "Doch ein Dorf hat noch keine Seite gewählt. Von dort kommt an diesem Morgen der Bote Falk geritten."},
				{"from": ["start", 40.0, -0.2], "to": ["start", 34.0, 0.0], "who": "bote", "mien": "staunt", "text": "Hauptmann Tarin! Eichenhof wartet auf ein Zeichen. Baut euren Flaggenturm vor dem Dorf, dann stehen sie zu uns!"},
				{"from": [Vector2(-90, 66), 42.0, 0.3], "to": [Vector2(-90, 64), 32.0, 0.1], "who": "bote", "mien": "froh", "text": "Und ihr seid nicht allein: Am Waldrand wachen Speerträger, weiter im Osten Jäger. Schickt mich hin oder geht selbst, dann folgen sie euch."},
				{"from": ["start", 20.0, 0.3], "to": ["start", 24.0, 0.1], "who": "tarin", "mien": "zorn", "act": 7, "text": "Dann lassen wir sie nicht warten. Für den Eid!"},
			]
		4:
			return [
				{"follow": true, "from": [Vector2(4, 0), 24.0, -0.45], "to": [Vector2(-3, 2), 32.0, -0.1],
					"cast": [{"kind": "hare", "at": Vector2(-62, 50.5), "way": [Vector2(-70, 52), Vector2(-94, 63)], "pace": 0.8, "stay": true}],
					"text": "Das Tal ist frei, und ein Feuer brennt. Acht bleiben kalt. Eine Spur führt nach Osten, und die schnellsten Ohren des Bundes sind ihr gefolgt."},
				{"from": [Vector2(18, 43), 42.0, 0.4], "to": [Vector2(31, 41), 46.0, 0.1], "mark": "Die alte Brücke", "mark_at": Vector2(24, 43),
					"cast": [{"kind": "goblin", "at": Vector2(42, 43), "face": -1.6}],
					"text": "Die alte Brücke liegt in Trümmern. Bauen Pioniere sie wieder auf, ist der Weg nach Krummbach kurz und kaum bewacht."},
				{"from": [Vector2(4, -54), 46.0, -0.35], "to": [Vector2(16, -53), 38.0, -0.1], "mark": "Die Nordfurt", "mark_at": Vector2(-2.7, -49.6), "foe": true,
					"cast": [{"kind": "undead", "at": Vector2(28, -53), "way": [Vector2(20, -53.5)]}, {"kind": "darkelf", "at": Vector2(33, -55), "face": -1.6}],
					"text": "Durchs Wasser kommt man nur an der Nordfurt. Dort wartet die Horde, und wer im Wasser steht, kämpft schlecht."},
				{"from": ["Schilfgrund", 60.0, 0.3], "to": ["Schilfgrund", 48.0, 0.1], "mark": "Schilfgrund", "text": "In Schilfgrund fürchtet man beide Ufer. Mit eurer Flagge vor dem Dorf bekommt ihr Verstärkung."},
				{"from": ["Krummbach", 66.0, 0.45], "to": ["Krummbach", 44.0, 0.15], "mark": "Krummbach", "text": "Dahinter liegt Krummbach, ein Goblindorf. Keine Trommel, kein Wächter. Nur Augen hinter den Fenstern."},
				{"from": ["start", 38.0, -0.25], "to": ["start", 32.0, 0.0], "who": "tier", "mien": "trauer", "text": "Ich war ganz nah dran, Hauptmann. Die haben Angst da drüben. Aber nicht vor uns."},
				{"from": ["start", 20.0, 0.3], "to": ["start", 24.0, 0.1], "who": "tarin", "mood": "denkt", "text": "Dann finden wir heraus, vor wem. Aufbruch! Und bleibt mir nicht im Wasser stehen."},
			]
		2:
			var way := "Pikk hat euch gewarnt: Im Wald entlang der Straße lauert die Horde. Er hält sein Wort."
			if choice("pikk") != "verschont":
				way = "Die Straße führt durch dichte Wälder und Nebel. Wer euch dort auflauert, seht ihr erst spät."
			return [
				{"from": [Vector2(-108, 60), 22.0, 1.1], "to": [Vector2(-93, 52.5), 27.0, 0.75], "text": "Ein Eidfeuer braucht Leuchtkristalle. Drei Wagen voll sind alles, was der Bund noch hergeben kann."},
				{"from": [Vector2(-94, 46), 26.0, -0.3], "to": [Vector2(-94, 46), 22.0, 0.0], "who": "zwerg", "mien": "zorn", "text": "Dreißig Jahre Grubenarbeit liegen auf diesen Wagen. Wer einen verliert, erklärt das meiner Mutter."},
				{"from": ["Mühlbach", 62.0, 0.3], "to": ["Mühlbach", 50.0, 0.1], "mark": "Mühlbach", "text": "In Mühlbach könnt ihr noch einmal Truppen ausbilden, bevor es ernst wird."},
				{"from": [Vector2(30, 16), 46.0, -0.4], "to": [Vector2(45, 13), 36.0, -0.1], "mark": "Die Nebelfurt", "mark_at": Vector2(36, 14), "foe": true,
					"cast": [{"kind": "darkelf", "at": Vector2(48, 9), "face": -1.6, "lurk": true}, {"kind": "goblin", "at": Vector2(52, 17), "way": [Vector2(45, 17)]}],
					"text": way},
				{"from": ["Wachturm", 62.0, 0.3], "to": ["Wachturm", 50.0, 0.0], "mark": "Wachturm", "text": "Am Wachturm wartet man auf euer Licht. Mindestens zwei Wagen müssen ankommen."},
				{"from": [Vector2(-86, 53), 22.0, 0.35], "to": [Vector2(-84, 52), 30.0, 0.1], "who": "tarin", "mien": "zorn", "act": 7, "text": "Trupps nach vorn, Wagen in die Mitte. Heute Nacht brennt dort oben das nächste Feuer!"},
			]
		1:
			return [
				{"follow": true, "from": [Vector2(0, 2), 28.0, 0.5], "to": [Vector2(0, 0), 34.0, 0.15],
					"cast": [{"kind": "orc", "at": Vector2(-46, -71), "way": [Vector2(-24, -66), Vector2(0, -46)]}, {"kind": "goblin", "at": Vector2(-52, -73), "way": [Vector2(-28, -67), Vector2(-10, -54)]}, {"kind": "ogre", "at": Vector2(-57, -74), "way": [Vector2(-32, -68), Vector2(-20, -63)]}],
					"text": "Der erste Frost kam früh. Mit ihm kamen Trommeln aus den Bergen, von allen Seiten."},
				{"from": ["Rabenstein", 60.0, 0.3], "to": ["Rabenstein", 48.0, 0.1], "mark": "Rabenstein", "foe": true, "cast": [{"kind": "goblin", "at": Vector2(-66, -76), "face": 1.5}],
					"text": "In Rabenstein sammelt die Horde ihre Krieger, in Wolfsheide ebenso. Fallen beide Lager, ist die Belagerung vorbei."},
				{"from": ["Wolfsheide", 60.0, -0.3], "to": ["Wolfsheide", 48.0, -0.1], "mark": "Wolfsheide", "foe": true, "cast": [{"kind": "orc", "at": Vector2(70, -69), "face": -1.5}]},
				{"from": ["Raureifwacht", 88.0, 0.5], "to": ["Raureifwacht", 66.0, 0.1], "mark": "Raureifwacht", "text": "Dazwischen steht nur noch die Raureifwacht. Fällt der Turm vor ihrem Tor, fällt alles."},
				{"from": [Vector2(0, -8), 30.0, -0.3], "to": [Vector2(0, -8), 24.0, 0.0], "who": "soldat", "mien": "froh", "text": "Hauptmann, der Bund schickt Hilfe! In sieben Minuten sind sie da!"},
				{"from": ["start", 34.0, 0.3], "to": ["start", 42.0, 0.05], "who": "tarin", "mood": "atmet", "mien": "zorn", "act": 7, "text": "Sieben Minuten. Ihr habt es gehört: So lange kommt hier niemand durch. Schilde hoch!"},
			]
		5:
			return [
				{"from": [Vector2(-40, 40), 70.0, 0.4], "to": [Vector2(-22, 26), 58.0, 0.15], "text": "Nach der Belagerung verfolgte der Bund die Spur zurück. Jemand hatte der Horde jeden Wagen und jede Furt genannt. Die Spur endet hier, im Riesenwald."},
				{"from": ["Silberlaub", 60.0, 0.35], "to": ["Silberlaub", 46.0, 0.1], "mark": "Silberlaub", "text": "Haus Silberlaub hält seine Türen seit Tagen geschlossen. Die Feuerschalen an den Wegen sind kalt."},
				{"from": ["start", 34.0, -0.25], "to": ["start", 28.0, 0.0], "who": "sileth", "mien": "trauer", "act": 1, "text": "Hauptmann, im Dunkeln gehört dieser Wald nicht mehr uns. Er gehört Ysmeth Halblicht. Wenn ihr trotzdem geht, dann gehe ich mit."},
				{"from": [Vector2(73, -80), 34.0, -0.4], "to": [Vector2(73, -81), 24.0, 0.0], "mark": "Silberquell", "mark_at": Vector2(73, -81), "foe": true,
					"cast": [{"kind": "ysmeth", "at": Vector2(73, -82), "face": 0.0, "stay": true}], "who": "ysmeth", "mood": "lacht", "text": "Ein Hauptmann mit brennendem Schwert, wie reizend. Kommt nur näher. Ich sehe euch schon die ganze Zeit."},
				{"from": [Vector2(-28, 34), 40.0, 0.3], "to": [Vector2(-28, 34), 28.0, 0.05], "mark": "Wegkreuz", "mark_at": Vector2(-28, 34), "text": "Sechs Feuerschalen stehen im Wald. Wo eine brennt, seht ihr weit, und Ysmeth kann sich dort nicht verstecken. Tarin entzündet sie mit einem Schwerthieb."},
				{"from": ["start", 20.0, 0.3], "to": ["start", 24.0, 0.1], "who": "tarin", "mien": "zorn", "act": 7, "text": "Dann machen wir Licht. Feuer für Feuer, bis ihr der Schatten ausgeht!"},
			]
		6:
			var tip := "Merrowin führt über jeden Gefallenen Buch, und er zählt auch euch. Wo eure Linie am dünnsten ist, dorthin schickt er seine Trupps."
			var lock := "Hier sitzt Odrun Kettengrund gefangen, Schmiedin wie ihr Vater. Bringt einen Trupp an den Kerker, und er bricht das Gitter auf."
			if choice("ysmeth") == "frei":
				lock = "Hier sitzt Odrun Kettengrund gefangen. Im Schloss steckt schon ein Pfeil mit silbernen Federn, halb durchgebrochen. Jemand war vor euch da."
			elif choice("ysmeth") == "gefangen":
				tip = "Ysmeth hat im Verhör geredet: Merrowin schickt seine Trupps immer dorthin, wo eure Linie am dünnsten ist. Ihre Karte zeigt auch, wo die Horde lagert."
			return [
				{"from": [Vector2(0, -78), 84.0, 0.35], "to": [Vector2(0, -66), 66.0, 0.1], "text": "Seit tausend Jahren brennt unter dem Aschenhorn die Große Esse der Zwerge. In diesem Winter ist sie zum ersten Mal kalt."},
				{"from": [Vector2(-46, -78), 40.0, -0.4], "to": [Vector2(-46, -80), 28.0, -0.1], "mark": "Odruns Kerker", "mark_at": Vector2(-46, -84), "text": lock},
				{"from": [Vector2(92, -84), 36.0, 0.4], "to": [Vector2(92, -87), 20.0, 0.05], "mark": "Große Esse", "mark_at": Vector2(92, -88), "foe": true,
					"cast": [{"kind": "merrowin", "at": Vector2(92, -88), "face": 0.0, "stay": true}], "who": "merrowin", "mien": "denkt", "text": "Vierhundertzwölf. Vierhundertdreizehn. Verzeihung, der hier atmet noch. Ich warte gern."},
				{"from": ["Kettengrund", 58.0, 0.3], "to": ["Kettengrund", 46.0, 0.1], "mark": "Kettengrund", "text": tip},
				{"from": [Vector2(0, -12), 50.0, -0.35], "to": [Vector2(0, -18), 36.0, -0.05], "mark": "Stammschleuse", "mark_at": Vector2(0, -20), "text": "Die Lava teilt die Stadt. An den Schleusen lenkt ihr sie um: Ein Arm erkaltet und wird zum Weg, der andere füllt sich mit Glut."},
				{"from": ["start", 20.0, 0.3], "to": ["start", 24.0, 0.1], "who": "tarin", "mien": "zorn", "text": "Erst holen wir Odrun heraus. Dann reden wir mit dem, der so gern zählt."},
			]
		8:
			return [
				{"from": [Vector2(-10, 40), 84.0, 0.4], "to": [Vector2(4, 26), 64.0, 0.12], "text": "Hinter den Bergen endet das Land. Früher war hier ein Meer. Geblieben sind das Salz, der Wind und ein Gewitter, das seit Tagen nicht weiterzieht."},
				{"from": ["start", 32.0, -0.25], "to": ["start", 26.0, 0.0], "who": "rauna", "mien": "trauer", "act": 1, "text": "Willkommen bei mir zu Hause. Tretet dahin, wo ich hintrete. Und wenn ich einmal allein losgehe, dann lasst mich. Fragt nicht."},
				{"from": [Vector2(-22, 38), 42.0, 0.35], "to": [Vector2(-22, 36), 30.0, 0.05], "mark": "Salzsäule", "mark_at": Vector2(-22, 34), "who": "rauna", "mien": "denkt", "act": 1, "text": "Seht ihr die Salzsäulen? Der Blitz sucht sich immer die höchste. Fängt eine an zu leuchten, dann lauft. Oder lasst die anderen dort stehen."},
				{"from": ["Windrast", 58.0, 0.3], "to": ["Windrast", 46.0, 0.1], "mark": "Windrast", "text": "In Windrast leben die letzten Hirten der Ebene. Von hier aus könnt ihr neue Trupps ausbilden."},
				{"from": ["Narbenwacht", 60.0, -0.35], "to": ["Narbenwacht", 48.0, -0.1], "mark": "Narbenwacht", "foe": true, "text": "Zwei Außenlager schützen das Heer der Orks: Narbenwacht im Westen und Trommelfeld im Osten."},
				{"from": [Vector2(0, -64), 44.0, 0.3], "to": [Vector2(0, -66), 26.0, 0.0], "mark": "Kampfkreis", "mark_at": Vector2(0, -62), "foe": true,
					"cast": [{"kind": "urshka", "at": Vector2(0, -65), "face": 0.0, "stay": true}], "who": "urshka", "mood": "brummt", "mien": "froh", "act": 1, "text": "Der Bund kommt über das offene Salz. Bei Tag, von vorn. Endlich mal jemand mit Anstand."},
				{"from": ["start", 20.0, 0.3], "to": ["start", 24.0, 0.1], "who": "tarin", "mien": "zorn", "act": 7, "text": "Erst die Lager, dann ihre Generalin. Augen auf bei jedem Blitz, da seht ihr sie alle!"},
			]
		9:
			var mate := Roster.mate()
			var word: String = {
				"sileth": "Meine Mutter hat hier noch Lichter gesehen. Bleibt im Nebel, wenn euch niemand sehen soll. Ihr seht dann nur selbst kaum etwas.",
				"odrun": "Gute Zwergenarbeit, diese Laternen. Die brennen auch nach dreißig Jahren noch. Nur dieser Nebel, der kriecht einem in jede Fuge.",
				"rauna": "Der Nebel wandert, ich rieche es. Wer mit ihm geht, den sieht keiner. Wer stehen bleibt, steht bald im Freien.",
			}[mate]
			return [
				{"from": [Vector2(0, 40), 90.0, 0.4], "to": [Vector2(0, 14), 66.0, 0.1], "text": "Wovor hat Vharoth Angst? Die Antwort steht in einem Buch, und das Buch liegt in einem Turm, den der Bund vergessen hat."},
				{"from": ["start", 32.0, -0.25], "to": ["start", 26.0, 0.0], "who": mate, "text": word},
				{"from": [Vector2(-88, 4), 44.0, 0.35], "to": [Vector2(-88, 0), 30.0, 0.05], "mark": "Westlaterne", "mark_at": Vector2(-88, 0), "foe": true, "text": "Drei alte Wachlaternen stehen im Moor. Die Horde bewacht sie, denn ihr Licht vertreibt die Dunkelheit um den Turm. Mit welcher ihr anfangt, entscheidet ihr."},
				{"from": ["Torfbruch", 58.0, 0.3], "to": ["Torfbruch", 46.0, 0.1], "mark": "Torfbruch", "text": "In Torfbruch und Binsenried bekommt ihr Verstärkung. Die Leute dort sagen, unter dem Moor liege ein Tal mit Häusern. Mehr sagen sie nicht."},
				{"from": [Vector2(0, 22), 36.0, -0.2], "to": [Vector2(0, 26), 22.0, 0.0], "mark": "Vharoths Turm", "mark_at": Vector2(0, -10), "foe": true,
					"cast": [{"kind": "qarrith", "at": Vector2(0, 27), "face": 0.0, "stay": true}], "who": "qarrith", "mien": "staunt", "text": "Besuch? Im Moor? Um diese Zeit? Bitte fasst die Laternen nicht an. Oh. Jetzt wisst ihr von den Laternen."},
				{"from": ["start", 20.0, 0.3], "to": ["start", 24.0, 0.1], "who": "tarin", "mien": "zorn", "act": 1, "text": "Achtet auf die kleinen Schwaden, dorthin kriecht der Nebel. Wir holen uns die Laternen, eine nach der anderen!"},
			]
		10:
			return [
				{"from": [Vector2(0, -40), 110.0, 0.35], "to": [Vector2(0, -86), 72.0, 0.0], "text": "Hinter dem letzten Pass hört die Karte auf. Hier stand einmal nur ein Feuerturm. Vharoth kam immer wieder zu ihm zurück, und die Feste ist um ihn herum gewachsen."},
				{"from": ["start", 34.0, -0.25], "to": ["start", 27.0, 0.0], "who": "tarin", "mien": "denkt", "act": 1, "text": "Das Tor ist aus Eis. Nur Eidfeuer schmelzen es, und wir brauchen drei zugleich. Also teilen wir uns auf."},
				{"crew": 0, "from": [Vector2(-60, 28), 36.0, 0.3], "to": [Vector2(-60, 28), 27.0, 0.05], "who": "sileth", "text": "Meine Bögen gehen zum Westfeuer. Wenn wir es nicht allein schaffen, hört ihr mich rufen."},
				{"crew": 2, "from": [Vector2(60, 28), 36.0, -0.3], "to": [Vector2(60, 28), 27.0, -0.05], "who": "rauna", "mien": "denkt", "act": 1, "text": "Dann nehme ich mit dem Rudel das im Osten. Lasst mich nicht zu lange warten, ja?"},
				{"crew": 1, "from": [Vector2(0, 8), 36.0, 0.3], "to": [Vector2(0, 8), 27.0, 0.05], "who": "odrun", "mood": "gluckst", "text": "Und ich bekomme das direkt vor seiner Tür. Wie immer. Aber feuern kann ich, das wisst ihr."},
				{"from": [Vector2(0, -20), 44.0, 0.3], "to": [Vector2(0, -26), 30.0, 0.05], "mark": "Torfeuer", "mark_at": Vector2(0, -26), "foe": true},
				{"from": ["Letzte Rast", 58.0, 0.3], "to": ["Letzte Rast", 46.0, 0.1], "mark": "Letzte Rast", "text": "In Letzte Rast, genau in der Mitte, sammelt Tarin die eigenen Trupps. Von hier seid ihr bei jedem Feuer schnell zur Stelle."},
				{"from": ["start", 20.0, 0.3], "to": ["start", 24.0, 0.1], "who": "tarin", "mien": "zorn", "act": 7, "text": "Bleibt bei einer Böe an den Feuern. Und wenn einer ruft, dann kommen wir. Diesmal kommt jemand."},
			]
	return [
		{"from": [Vector2(0, 10), 120.0, 0.6], "to": [Vector2(0, 0), 84.0, 0.2], "mark": "Eidwacht", "text": "Die Eidwacht ist die älteste Burg des Bundes. Noch nie hat jemand ihre Tore aufgebrochen."},
		{"follow": true, "from": [Vector2(0, -4), 34.0, -0.45], "to": [Vector2(0, -8), 44.0, -0.1],
			"cast": [{"kind": "goblin", "at": Vector2(-7, 112), "way": [Vector2(-3, 92), Vector2(0, 74)]}, {"kind": "hordram", "at": Vector2(-10, 121), "way": [Vector2(-5, 102), Vector2(-1, 86)]}, {"kind": "ogre", "at": Vector2(-11, 128), "way": [Vector2(-6, 108), Vector2(-3, 94)]}],
			"text": "Drei Tore hat sie, und die Horde kennt jedes davon. Erst greift sie eines an, dann zwei, zuletzt alle."},
		{"from": [Vector2(-84, -8), 46.0, 0.4], "to": [Vector2(-78, -8), 54.0, 0.1], "cast": [{"kind": "orc", "at": Vector2(-104, -17), "way": [Vector2(-86, -8), Vector2(-74, -8)]}]},
		{"from": [Vector2(0, 38), 32.0, 0.35], "to": [Vector2(0, 34), 26.0, 0.1], "who": "tarin", "mood": "ruft", "text": "Zündet die Warnfeuer an! Kein Tor fällt, solange wir dahinter stehen!"},
	]
