class_name Levels
extends RefCounted
## Alle Missionen als Daten: Karte, Doerfer, Truppen und Ziel.
## Eine eigene Fantasywelt: Der Bund aus Menschen, Elfen, Zwergen und Tiermenschen gegen die Horde.

const N := -1
const R := 0
const G := 1

const LIST: Array[Dictionary] = [
	{
		"kind": "capture", "symbol": "guard", "seed": 15,
		"first": ["Eichenhof"], "title": "Das Tal am Grauen Fluss", "goal": "Erobere die Schartenburg im Nordosten",
		"brief": "Goblins haben das Tal überrannt. Führe den Bund der freien Völker, nimm Dörfer ein, hebe Truppen aus und stürme die Schartenburg.",
		"hint": "Tippe auf „Alle“ und dann auf das Dorf Eichenhof im Nordosten. Deine Pioniere bauen davor euren Flaggenturm, dann zieht euer Hauptmann Tarin ein. Tippe es dann an, um Truppen auszubilden. Kleine Steintürme abseits der Straßen verraten Schleichwege.",
		"start": Vector2(-98, 92), "river": Vector3(8, 14, 0.045), "bridges": [-69], # eine Furt im Sueden, eine Bruecke im Norden
		"places": {
			"Eichenhof": {"style": "tree", "at": Vector2(-64, 58), "side": N, "folk": 44.0, "beastfolk": true},
			"Steinkuppe": {"style": "terrace", "at": Vector2(-58, -44), "side": N, "folk": 50.0, "dwarven": true},
			"Bachweiler": {"style": "lake", "at": Vector2(62, 52), "side": G, "folk": 40.0},
			"Schartenburg": {"at": Vector2(74, -66), "side": G, "folk": 50.0, "fort": true, "main": true},
		},
		"plateaus": [
			[Vector4(-58, -44, 20, 6.5), [Vector2(0, 1)]],
			[Vector4(74, -66, 24, 8.0), [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]],
			[Vector4(-2, 12, 10, 6.0), [Vector2(-1, 0)]],
			[Vector4(44, 14, 10, 6.0), [Vector2(1, 0), Vector2(-1, 0)]],
		],
		"streams": [[Vector2(62, 52), Vector2(48, 66), Vector2(30, 72), Vector2(17, 70)]],
		# Schleichwege: nicht auf der Karte, nur kleine Steintuerme weisen den Weg
		"trails": [
			# Hinter der Bruecke: von hinten auf die Schartenburg
			[Vector2(17, -63), Vector2(27, -86), Vector2(40, -106), Vector2(74, -112), Vector2(74, -66)],
			[Vector2(-30, 36), Vector2(-26, 0), Vector2(-30, -28)],
			[Vector2(26, 32), Vector2(25.5, 21), Vector2(26, 14), Vector2(44, 14), Vector2(66, 14), Vector2(72, 8)],
		],
		"roads": [
			[Vector2(-98, 92), Vector2(-80, 74), Vector2(-64, 58), Vector2(-30, 36), Vector2(0, 32), Vector2(22, 31), Vector2(45, 40), Vector2(62, 52)],
			[Vector2(62, 52), Vector2(71, 20), Vector2(73, -10), Vector2(74, -56)],
			[Vector2(-64, 58), Vector2(-67, 20), Vector2(-58, -8), Vector2(-58, -36)],
			[Vector2(-58, -6), Vector2(-30, -28), Vector2(-14, -62), Vector2(-3, -75), Vector2(17, -63), Vector2(34, -67), Vector2(64, -66)],
		],
		"groves": [Vector3(-34, 54, 10), Vector3(-38, 20, 10), Vector3(38, 62, 9), Vector3(28, -50, 11), Vector3(-26, -56, 12), Vector3(94, 6, 13), Vector3(54, -14, 9), Vector3(-88, 30, 11)],
		"hills": [Vector4(-105, -10, 20, 6.0), Vector4(-20, 96, 24, 5.0), Vector4(104, 90, 22, 7.0), Vector4(-100, -100, 26, 8.0), Vector4(20, -112, 18, 5.0), Vector4(112, -20, 14, 5.0)],
		# Verbuendete auf Posten: folgen, sobald Tarin, ein Unterhauptmann oder der Bote bei ihnen ist.
		# Mit Zeitangabe (Sekunden) liegt der Posten im Feindgebiet und wird dann angegriffen.
		"friends": [["spear", Vector2(-90, 64)], ["hunter", Vector2(-2, 12)]],
		"troops": [
			["captain", Vector2(-98, 92)], ["guard", Vector2(-91, 85)], ["archer", Vector2(-96, 101)], ["engineer", Vector2(-106, 96)], ["herald", Vector2(-94.2, 90.6)],
			# Wachen vor der Steinkuppe: Wegposten, Fuss der Rampe und oben
			["goblin", Vector2(-66, 12)], ["orc", Vector2(-59, -8)], ["goblin", Vector2(-58, -40)], ["darkelf", Vector2(-44, -42)], ["undead", Vector2(-72, -42)],
			# Furt, Anhoehe und Bachweiler
			["undead", Vector2(24, 31)], ["darkelf", Vector2(44, 14)], ["goblin", Vector2(54, 48)], ["orc", Vector2(62, 42)], ["darkelf", Vector2(66, 58)],
			# Die Furt ist stark bewacht, an der Bruecke steht nur ein kleiner Posten
			["goblin", Vector2(25, -66)], ["orc", Vector2(30, 38)], ["undead", Vector2(72, 2)],
			["goblin", Vector2(74, -50)], ["undead", Vector2(58, -66)], ["orc", Vector2(84, -72)], ["darkelf", Vector2(76, -62)],
			# Posten an den Schleichwegen
			["goblin", Vector2(36, -102)], ["goblin", Vector2(-25, -1)],
		],
		"raid": {"first": 130.0, "every": 85.0, "squads": 1, "cap": 17},
	},
	{
		"sky": "Schnee: Abseits der Wege langsamer, jeder Trupp hinterlässt Spuren.", "kind": "hold", "symbol": "fort", "seed": 41, "snow": true, "time": 420.0,
		"title": "Die Wacht am Raureifhügel", "goal": "Halte die Wacht, bis Verstärkung kommt",
		"brief": "Im ersten Frost kommt die Horde aus den Bergen. Deine Wacht ist umstellt. Halte sie sieben Minuten, bis der Bund eintrifft.",
		"hint": "Hauptmann Tarin ist im Lager. Tippe es an, um Truppen auszubilden. Schnee bremst abseits der Wege, und jeder Trupp hinterlässt Spuren. Folge ihnen zu versteckten Feinden.",
		"start": Vector2(0, 14), "river": Vector3(999, 0, 0),
		"places": {
			"Raureifwacht": {"ledge": 27.0, "at": Vector2(0, 10), "side": R, "folk": 60.0, "fort": true, "main": true},
			"Erlenau": {"style": "mound", "at": Vector2(62, 76), "side": N, "folk": 40.0, "beastfolk": true},
			"Erzgrund": {"style": "terrace", "at": Vector2(-84, 52), "side": N, "folk": 40.0, "dwarven": true},
			"Rabenstein": {"style": "ruin", "at": Vector2(-80, -80), "side": G, "folk": 50.0},
			"Wolfsheide": {"style": "tree", "at": Vector2(84, -74), "side": G, "folk": 50.0},
		},
		"plateaus": [
			[Vector4(0, 10, 24, 7.0), [Vector2(0, 1), Vector2(0, -1)]],
			[Vector4(-34, -44, 10, 6.0), [Vector2(-1, 0)]],
			[Vector4(46, 32, 10, 6.0), [Vector2(1, 0)]],
		],
		"roads": [
			[Vector2(0, 0), Vector2(0, -46), Vector2(-24, -66), Vector2(-80, -80)],
			[Vector2(0, -46), Vector2(34, -56), Vector2(84, -74)],
			[Vector2(0, 20), Vector2(0, 66), Vector2(30, 74), Vector2(62, 76)],
			[Vector2(0, 66), Vector2(-40, 62), Vector2(-84, 52)],
			[Vector2(-84, 52), Vector2(-92, -10), Vector2(-80, -80)],
			[Vector2(62, 76), Vector2(92, 10), Vector2(84, -74)],
		],
		"trails": [
			[Vector2(-84, 52), Vector2(-112, 26), Vector2(-113, -56), Vector2(-104, -84), Vector2(-80, -80)],
			[Vector2(62, 76), Vector2(110, 58), Vector2(115, -46), Vector2(108, -80), Vector2(84, -74)],
		],
		"groves": [Vector3(18, -40, 9), Vector3(-18, -34, 7), Vector3(-22, 50, 10), Vector3(22, 54, 9), Vector3(-60, -20, 13), Vector3(62, -20, 14), Vector3(-50, 96, 12), Vector3(20, -96, 13)],
		"hills": [Vector4(-112, 104, 24, 8.0), Vector4(110, 110, 22, 7.0), Vector4(0, -114, 24, 6.0), Vector4(-116, -30, 16, 6.0), Vector4(116, -20, 16, 6.0)],
		"troops": [
			["captain", Vector2(0, 10)], ["guard", Vector2(0, -8)], ["dwarf", Vector2(0, 28)], ["archer", Vector2(8, 6)], ["engineer", Vector2(-8, 26)],
			# Vorposten an den beiden freien Doerfern, sie bleiben dort
			["goblin", Vector2(46, 69)], ["orc", Vector2(44, 77)], ["orc", Vector2(48, 85)], ["orc", Vector2(38, 73)], ["orc", Vector2(62, 73)], ["darkelf", Vector2(63, 79)],
			["goblin", Vector2(-66, 61)], ["orc", Vector2(-67, 53)], ["goblin", Vector2(-70, 68)], ["goblin", Vector2(-57, 58)], ["orc", Vector2(-84, 49)], ["darkelf", Vector2(-85, 55)],
			["goblin", Vector2(-80, -74)], ["orc", Vector2(84, -68)],
			["goblin", Vector2(-113, -46)], ["darkelf", Vector2(114, -44)],
		],
		"raid": {"first": 50.0, "every": 44.0, "squads": 2, "cap": 25, "growth": 1.5},
		"storm": {"at": 215.0, "kinds": ["orc", "goblin", "darkelf", "orc"], "from": [Vector2(-78, -64), Vector2(82, -58)]},
	},
	{
		"sky": "Nebelbänke: Darin sieht man einander erst spät.", "kind": "escort", "symbol": "wagon", "seed": 77,
		"title": "Die Kristallstraße", "goal": "Bringe mindestens zwei Kristallwagen zum Wachturm",
		"brief": "Das Licht der Wachtürme erlischt. Führe drei Wagen voller Leuchtkristalle durch Feindesland. In den Wäldern lauert die Horde.",
		"hint": "Die Wagen fahren von selbst und halten, wenn Feinde nahe sind. Schicke deine Trupps voraus. Im Nebel an der Furt sieht man einander erst spät.",
		"start": Vector2(-88, 52), "river": Vector3(30, 9, 0.04), "bridges": [-66],
		# Nebelbaenke (x, z, Radius): drei am Fluss, eine kleine im Waldtal
		"fog": [Vector3(35, 14, 16), Vector3(25, -62, 14), Vector3(33, 72, 13), Vector3(-24, -22, 10)],
		"places": {
			"Mühlbach": {"style": "lake", "at": Vector2(-16, 40), "side": N, "folk": 52.0},
			"Wachturm": {"style": "ruin", "at": Vector2(98, -72), "side": R, "folk": 20.0, "main": true},
			"Krähenhorst": {"style": "tree", "at": Vector2(-10, -84), "side": G, "folk": 40.0},
		},
		"plateaus": [
			[Vector4(-64, 14, 10, 6.0), [Vector2(-1, 0)]],
			[Vector4(56, -16, 11, 6.0), [Vector2(1, 0), Vector2(-1, 0)]],
			[Vector4(70, 40, 11, 6.0), [Vector2(1, 0), Vector2(-1, 0)]],
		],
		"streams": [[Vector2(-16, 40), Vector2(-2, 52), Vector2(16, 48), Vector2(36, 46)]],
		"trails": [
			# Ueber die Bruecke in den Ruecken der Horde, die an der Strasse lauert
			[Vector2(-10, -84), Vector2(4, -76), Vector2(14, -70)],
			[Vector2(37, -62), Vector2(42, -40), Vector2(35, -26), Vector2(35, -16), Vector2(56, -16), Vector2(80, -16)],
			[Vector2(50, 14), Vector2(50, 40), Vector2(70, 40), Vector2(93, 40), Vector2(98, 8), Vector2(85, -14)],
		],
		"roads": [
			[Vector2(-112, 62), Vector2(-70, 40), Vector2(-16, 40), Vector2(10, 22), Vector2(36, 14), Vector2(62, 14), Vector2(84, -10), Vector2(90, -44), Vector2(98, -72)],
			[Vector2(-16, 40), Vector2(-26, 0), Vector2(-20, -40), Vector2(-10, -84)],
		],
		"groves": [Vector3(-48, 58, 10), Vector3(-44, 24, 8), Vector3(14, 40, 9), Vector3(10, 2, 9), Vector3(44, 32, 9), Vector3(72, -14, 7), Vector3(104, -28, 9), Vector3(72, -50, 11), Vector3(-70, -50, 15)],
		"hills": [Vector4(-100, -100, 26, 8.0), Vector4(50, -106, 20, 6.0), Vector4(-60, 104, 22, 7.0), Vector4(40, 100, 24, 6.0), Vector4(-108, 0, 16, 6.0)],
		"friends": [["hunter", Vector2(-64, 14)], ["dwarf", Vector2(6, 58), 200.0]],
		"troops": [
			["captain", Vector2(-86, 53)], ["guard", Vector2(-78, 44)], ["dwarf", Vector2(-94, 46)], ["guard", Vector2(-88, 64)], ["archer", Vector2(-80, 56)], ["engineer", Vector2(-96, 56)], ["rider", Vector2(-72, 52)], ["healer", Vector2(-86, 46)], ["herald", Vector2(-70, 60)],
			["goblin", Vector2(-48, 58)], ["goblin", Vector2(10, 2)], ["darkelf", Vector2(14, 41)], ["goblin", Vector2(45, 32)],
			["orc", Vector2(46, 9)], ["undead", Vector2(54, 18)], ["darkelf", Vector2(56, -16)], ["undead", Vector2(86, -18)], ["goblin", Vector2(72, -50)], ["orc", Vector2(92, -48)],
			# Posten an den Schleichwegen
			["goblin", Vector2(43, -52)], ["undead", Vector2(70, 40)],
			# Weg nach Kraehenhorst
			["goblin", Vector2(-25, -14)], ["orc", Vector2(-19, -44)], ["goblin", Vector2(-10, -63)], ["darkelf", Vector2(-8, -84)],
		],
		"raid": {"first": 135.0, "every": 105.0, "squads": 1, "cap": 15},
	},
	{
		"kind": "waves", "symbol": "horn", "seed": 63, "waves": 10,
		"title": "Die Eidwacht", "goal": "Überstehe zehn Angriffswellen",
		"brief": "Wellenmodus. Verteidige eine Burg mit drei Toren. Die Horde kommt erst durch ein Tor, dann durch zwei, zuletzt durch alle. Nach jeder Welle wählst du eine von drei Belohnungen, jede fünfte führt ein Oger an.",
		"hint": "Warnfeuer zeigen, welches Tor angegriffen wird. Bilde in der Eidwacht Truppen aus. Pioniere reparieren Tore und bauen: Tippe ein Tor oder ein Schild „Bauplatz“ an oder wähle sie aus und drücke „Bauen“.",
		"castle": true, # steht in echten Massen in castle.gd, daher wird diese Karte nicht vergroessert
		"start": Vector2(0, 10), "river": Vector3(999, 0, 0),
		"places": {
			"Eidwacht": {"at": Vector2(0, 0), "side": R, "folk": 62.0, "dwarven": true, "fort": true, "main": true},
		},
		"plateaus": [
			[Vector4(-104, 26, 13, 6.0), [Vector2(0, -1)]],
			[Vector4(106, -22, 13, 6.0), [Vector2(0, 1)]],
		],
		"roads": [
			[Vector2(0, 8), Vector2(0, 80), Vector2(-6, 104), Vector2(-14, 160)],
			[Vector2(-8, -1), Vector2(-60, -8), Vector2(-86, -8), Vector2(-160, -44)],
			[Vector2(8, 2), Vector2(60, 14.4), Vector2(86, 14.4), Vector2(160, 46)],
		],
		"groves": [Vector3(-30, 104, 12), Vector3(24, 112, 12), Vector3(-104, -46, 12), Vector3(-116, -4, 10), Vector3(108, 48, 12), Vector3(122, 8, 10), Vector3(-90, 86, 16), Vector3(92, 88, 16), Vector3(0, -96, 16), Vector3(-50, -92, 14), Vector3(56, -94, 14), Vector3(-130, 70, 16), Vector3(132, -66, 16)],
		"hills": [Vector4(-140, 140, 30, 8.0), Vector4(140, 140, 30, 8.0), Vector4(0, -140, 44, 12.0), Vector4(-120, -130, 34, 10.0), Vector4(120, -130, 34, 10.0)],
		"troops": [["captain", Vector2(0, 5)], ["guard", Vector2(0, 38)], ["archer", Vector2(0, 28)], ["engineer", Vector2(14, 32)], ["hare", Vector2(-14, 32)]],
		"gates": [{"name": "Süden", "at": Vector2(-10, 134)}, {"name": "Westen", "at": Vector2(-138, -34)}, {"name": "Osten", "at": Vector2(138, 38)}],
		"raid": {"first": 1e9, "every": 1e9, "squads": 0, "cap": 0},
	},
	{
		"kind": "parley", "symbol": "guard", "seed": 28, "rain": true,
		"sky": "Regen: Furten sind tief, dort kommt jeder nur langsam voran.",
		"first": ["Schilfgrund"], "title": "Krummbach", "goal": "Bringe Tarin in das Goblindorf Krummbach",
		"brief": "Die Spur der gelöschten Feuer führt über den Fluss zu einem Goblindorf. Die einzige Furt ist stark bewacht, und die alte Brücke liegt in Trümmern. Im Dorf selbst ist es merkwürdig still.",
		"hint": "Nimm zuerst Schilfgrund ein. Durch den Fluss führt nur die Nordfurt, und dort wartet die Horde. Im Süden können Pioniere die alte Brücke wieder aufbauen, dahinter steht nur ein kleiner Posten.",
		"start": Vector2(-100, 62), "river": Vector3(10, 14, 0.04), "bridges": [43], # eine Furt im Norden, eine Bruecke im Sueden
		"places": {
			"Schilfgrund": {"style": "lake", "at": Vector2(-46, -4), "side": N, "folk": 50.0},
			"Krummbach": {"style": "mound", "at": Vector2(82, -8), "side": N, "folk": 44.0, "main": true, "horde": true},
			"Zählposten": {"at": Vector2(56, -92), "side": G, "folk": 40.0},
		},
		"plateaus": [
			[Vector4(-14, 14, 10, 6.0), [Vector2(-1, 0)]],
			[Vector4(50, 8, 10, 6.0), [Vector2(0, 1), Vector2(-1, 0)]],
		],
		"streams": [[Vector2(-46, -4), Vector2(-32, -14), Vector2(-12, -18), Vector2(4, -14)]],
		"trails": [
			[Vector2(-46, -4), Vector2(-30, 14), Vector2(-14, 14)],
			[Vector2(50, 38), Vector2(50, 8), Vector2(33, 8), Vector2(33, -20), Vector2(50, -40)],
			[Vector2(10, -54), Vector2(27, -78), Vector2(34, -104), Vector2(56, -92)],
		],
		"roads": [
			[Vector2(-112, 68), Vector2(-70, 52), Vector2(-20, 44), Vector2(12, 42), Vector2(36, 44), Vector2(50, 40), Vector2(70, 22), Vector2(82, -2)],
			[Vector2(-70, 52), Vector2(-56, 24), Vector2(-46, -4), Vector2(-30, -40), Vector2(10, -54), Vector2(44, -50), Vector2(70, -30), Vector2(82, -8)],
			[Vector2(44, -50), Vector2(52, -70), Vector2(56, -92)],
		],
		"groves": [Vector3(-34, 60, 9), Vector3(-20, -20, 9), Vector3(-8, -72, 11), Vector3(36, 60, 9), Vector3(30, -34, 7), Vector3(-78, -40, 14), Vector3(92, 48, 12), Vector3(-84, 14, 9), Vector3(84, -62, 9)],
		"hills": [Vector4(-104, -96, 26, 7.0), Vector4(-30, 106, 22, 6.0), Vector4(108, 100, 24, 7.0), Vector4(-114, 10, 14, 5.0), Vector4(8, -114, 18, 5.0)],
		"troops": [
			["captain", Vector2(-100, 62)], ["guard", Vector2(-92, 56)], ["dwarf", Vector2(-96, 72)], ["archer", Vector2(-104, 72)], ["engineer", Vector2(-106, 64)], ["hare", Vector2(-94, 63)],
			["goblin", Vector2(-52, 15)],
			# Alte Bruecke: nur ein kleiner Posten am anderen Ufer, Schuetzen auf der Anhoehe
			["goblin", Vector2(-20, 14)], ["goblin", Vector2(42, 43)], ["orc", Vector2(10, -46)], ["undead", Vector2(12, -57)], ["darkelf", Vector2(50, 8)], ["orc", Vector2(72, 20)],
			# Posten an den Schleichwegen
			["goblin", Vector2(36, -8)], ["goblin", Vector2(30, -101)],
			# Nordfurt und der Weg zum Zaehlposten
			["goblin", Vector2(-28, -43)], ["orc", Vector2(28, -52)], ["undead", Vector2(34, -57)], ["goblin", Vector2(24, -58)], ["darkelf", Vector2(40, -46)], ["orc", Vector2(68, -32)], ["undead", Vector2(56, -80)],
		],
		"raid": {"first": 120.0, "every": 75.0, "squads": 1, "cap": 17},
	},
	{
		"sky": "Nacht: Im Dunkeln sehen alle weniger weit, und die Horde schlägt härter zu. Feuerschalen vertreiben beides.", "kind": "hunt", "symbol": "flame", "seed": 58, "night": true, "giant": 1.22,
		"first": ["Moosgrund"], "title": "Haus Silberlaub", "goal": "Stelle Ysmeth Halblicht dreimal im Riesenwald",
		"brief": "Jemand hat der Horde eure Wege verraten, und jede Spur endet im Riesenwald der Elfen. Dort jagt Ysmeth Halblicht, die erste Generalin der Horde. Sie kämpft nur, wo es dunkel ist. Sileth vom Haus Silberlaub führt euch hinein.",
		"hint": "Schicke einen Trupp oder Tarin zur Feuerschale am Wegkreuz. Im Feuerschein seht ihr weit, nichts bleibt versteckt, und die Horde verliert ihre Stärke. Ysmeth flieht nur an Orte, an denen kein Feuer brennt.",
		"start": Vector2(-98, 88), "river": Vector3(999, 0, 0),
		"places": {
			"Moosgrund": {"style": "mound", "at": Vector2(-58, 60), "side": N, "folk": 50.0, "beastfolk": true},
			"Silberlaub": {"style": "tree", "at": Vector2(6, 2), "side": N, "folk": 56.0, "main": true},
			"Eulenrast": {"style": "tree", "at": Vector2(82, 58), "side": G, "folk": 44.0},
			"Dornhag": {"style": "ruin", "at": Vector2(-76, -66), "side": G, "folk": 44.0},
		},
		# Die ersten fuenf Schalen liegen je neben einem Versteck, die am Wegkreuz nicht
		"bowls": {"Silberquell": Vector2(62, -74), "Alte Eiche": Vector2(-20, -86), "Mondlichtung": Vector2(28, 76), "Nebelsenke": Vector2(-78, -8), "Eulenstein": Vector2(80, -14), "Wegkreuz": Vector2(-28, 34)},
		"dens": [Vector2(73, -81), Vector2(-9, -94), Vector2(18, 86), Vector2(-91, -10), Vector2(93, -17)],
		"plateaus": [
			[Vector4(40, -8, 10, 6.0), [Vector2(-1, 0), Vector2(0, 1)]],
		],
		"trails": [
			[Vector2(-28, 28), Vector2(-52, 26), Vector2(-66, 12), Vector2(-78, -8)],
			[Vector2(6, 2), Vector2(12, -30), Vector2(4, -62), Vector2(-20, -86)],
		],
		"roads": [
			[Vector2(-112, 92), Vector2(-82, 74), Vector2(-58, 60), Vector2(-26, 28), Vector2(6, 2), Vector2(34, -30), Vector2(56, -52), Vector2(62, -70)],
			[Vector2(6, 2), Vector2(42, 28), Vector2(82, 58)],
			[Vector2(42, 28), Vector2(30, 50), Vector2(28, 72)],
			[Vector2(6, 2), Vector2(-34, -24), Vector2(-76, -66)],
			[Vector2(-34, -24), Vector2(-60, -14), Vector2(-74, -8)],
			[Vector2(34, -30), Vector2(60, -24), Vector2(78, -18)],
			[Vector2(-76, -66), Vector2(-50, -84), Vector2(-24, -86)],
		],
		"groves": [Vector3(76, -84, 12), Vector3(-6, -98, 12), Vector3(14, 90, 12), Vector3(-95, -12, 12), Vector3(97, -18, 12), Vector3(30, -62, 12), Vector3(-52, -44, 11), Vector3(62, 6, 11), Vector3(-8, 46, 12), Vector3(-90, 34, 13), Vector3(-104, -84, 12), Vector3(104, 20, 11), Vector3(56, 92, 12), Vector3(-34, -62, 11), Vector3(-10, -36, 8), Vector3(-46, 88, 12), Vector3(-34, 4, 9), Vector3(100, -56, 11), Vector3(14, 30, 7), Vector3(40, -100, 11)],
		"hills": [Vector4(-110, -110, 20, 6.0), Vector4(110, 104, 22, 7.0), Vector4(-14, 114, 16, 5.0), Vector4(112, -100, 16, 6.0)],
		# Silberlaubs letzte Schuetzen halten eine Lichtung im Osten
		"friends": [["archer", Vector2(56, -24), 330.0]],
		"troops": [
			["captain", Vector2(-98, 88)], ["sileth", Vector2(-102, 82)], ["guard", Vector2(-90, 82)], ["archer", Vector2(-98, 98)], ["dwarf", Vector2(-90, 94)], ["engineer", Vector2(-106, 90)], ["spear", Vector2(-84, 86)],
			# Wegkreuz und Silberlaub
			["goblin", Vector2(-24, 24)], ["orc", Vector2(-4, 14)], ["darkelf", Vector2(16, 14)], ["undead", Vector2(12, -14)],
			# An den Feuerschalen
			["goblin", Vector2(30, 68)], ["darkelf", Vector2(24, 80)], ["orc", Vector2(-70, -12)], ["goblin", Vector2(-24, -80)], ["undead", Vector2(74, -20)], ["orc", Vector2(58, -64)],
			# Posten an den Schleichwegen
			["goblin", Vector2(-58, 20)], ["darkelf", Vector2(6, -58)],
			# Eulenrast und Dornhag
			["orc", Vector2(72, 50)], ["goblin", Vector2(86, 68)], ["undead", Vector2(-66, -58)], ["goblin", Vector2(-80, -74)],
		],
		"raid": {"first": 170.0, "every": 125.0, "squads": 1, "cap": 19},
	},
	{
		"sky": "Vulkan: Glühende Lava versperrt Wege. An den Schleusen lenkt ihr sie um: Ein Arm erkaltet, der andere füllt sich.", "kind": "forge", "symbol": "anvil", "seed": 83, "ash": true,
		"first": ["Kettengrund"], "title": "Die kalte Esse", "goal": "Stellt gemeinsam Merrowin bei der Großen Esse",
		"brief": "In der Zwergenstadt am Vulkan ist die Große Esse erloschen. Dort sitzt Merrowin der Zähler und schreibt jeden Toten in sein Buch. Im Kerker im Westen hält er Odrun Kettengrund gefangen, die Tochter des besten Schmieds im Bund.",
		"hint": "Lava trennt euch vom Westen, wo Odrun gefangen ist. Schicke einen Trupp oder Tarin zur Stammschleuse in der Mitte: Dann erkaltet der linke Arm, und der rechte versperrt der Horde den Weg.",
		"start": Vector2(-14, 110), "river": Vector3(999, 0, 0), "volcano": Vector3(0, -116, 24),
		"cage": Vector2(-46, -84), "forge": Vector2(92, -88),
		"lava": {
			"stem": [
				[Vector2(0, -104), Vector2(4, -84), Vector2(-2, -62), Vector2(2, -42), Vector2(0, -20)],
				[Vector2(-2, -62), Vector2(12, -66), Vector2(26, -62)],
			],
			"gates": [
				{"title": "Stammschleuse", "at": Vector2(0, -20), "hot": 0,
					"says": ["Die Lava fließt nach links. Rechts erkaltet sie, dort könnt ihr gleich hinüber. Aber auch die Horde!", "Die Lava fließt nach rechts und sperrt die Horde aus. Links erkaltet sie, der Weg zu Odruns Kerker ist gleich frei."],
					"arms": [[Vector2(0, -20), Vector2(-22, -12), Vector2(-50, -18), Vector2(-84, -8), Vector2(-128, -14)], [Vector2(0, -20), Vector2(24, -10), Vector2(54, -16), Vector2(88, -6), Vector2(128, -12)]]},
				{"title": "Essenschleuse", "at": Vector2(26, -62), "hot": 0,
					"says": ["Die Lava versperrt jetzt den Weg zur Großen Esse.", "Die Lava fließt nach Norden ab. Der Weg zur Großen Esse ist gleich frei!"],
					"arms": [[Vector2(26, -62), Vector2(44, -48), Vector2(72, -44), Vector2(100, -50), Vector2(128, -46)], [Vector2(26, -62), Vector2(42, -78), Vector2(54, -100), Vector2(50, -128)]]},
			],
		},
		"places": {
			"Kettengrund": {"style": "terrace", "at": Vector2(-66, 52), "side": N, "folk": 54.0, "dwarven": true},
			"Rußwinkel": {"style": "ruin", "at": Vector2(60, 46), "side": G, "folk": 42.0},
			"Ambossheim": {"style": "terrace", "at": Vector2(-90, -46), "side": N, "folk": 48.0, "dwarven": true},
			"Schlackenhof": {"style": "ruin", "at": Vector2(98, -29), "side": G, "folk": 48.0, "main": true},
		},
		"plateaus": [
			[Vector4(104, 92, 9, 6.0), [Vector2(-1, 0), Vector2(0, -1)]],
			[Vector4(-104, 14, 8, 5.5), [Vector2(1, 0), Vector2(0, 1)]],
		],
		"trails": [
			[Vector2(-66, 52), Vector2(-84, 32), Vector2(-76, 8), Vector2(-62, -12)],
			[Vector2(60, 46), Vector2(100, 36), Vector2(108, 8), Vector2(104, -10)],
		],
		"roads": [
			[Vector2(-14, 114), Vector2(-10, 84), Vector2(-40, 66), Vector2(-66, 52)],
			[Vector2(-10, 84), Vector2(20, 64), Vector2(60, 46)],
			[Vector2(-10, 84), Vector2(-6, 40), Vector2(0, 4)],
			[Vector2(-6, 40), Vector2(-32, 14), Vector2(-46, -16), Vector2(-60, -36), Vector2(-90, -46)],
			[Vector2(-60, -36), Vector2(-52, -62), Vector2(-46, -76)],
			[Vector2(60, 46), Vector2(58, 14), Vector2(64, -16), Vector2(98, -29)],
			[Vector2(0, 4), Vector2(30, 12), Vector2(58, 14)],
			[Vector2(64, -16), Vector2(56, -34), Vector2(74, -46), Vector2(88, -64), Vector2(92, -80)],
			[Vector2(56, -34), Vector2(34, -44)],
		],
		"groves": [Vector3(-34, 40, 11), Vector3(28, 38, 10), Vector3(-104, 78, 13), Vector3(34, 100, 13), Vector3(86, 70, 11), Vector3(-60, 90, 12), Vector3(-26, -44, 12), Vector3(-80, -78, 12), Vector3(-112, -104, 12), Vector3(22, -34, 8), Vector3(116, -66, 9), Vector3(70, -78, 10), Vector3(84, 14, 11), Vector3(-56, 14, 10), Vector3(-26, 26, 8), Vector3(116, -104, 9)],
		"hills": [Vector4(-112, -112, 18, 6.0), Vector4(114, 112, 18, 6.0), Vector4(-116, 104, 16, 6.0), Vector4(116, -118, 16, 6.0), Vector4(40, 122, 16, 5.0)],
		"troops": [
			["captain", Vector2(-14, 110)], ["guard", Vector2(-4, 102)], ["archer", Vector2(-24, 112)], ["dwarf", Vector2(-22, 100)], ["engineer", Vector2(-30, 106)], ["spear", Vector2(4, 110)], ["healer", Vector2(-12, 118)],
			# Vor der Stammschleuse
			["goblin", Vector2(-10, 30)], ["undead", Vector2(4, 0)], ["darkelf", Vector2(14, 8)],
			# Rußwinkel und die Strasse dahin
			["orc", Vector2(52, 58)],
			# Auf den Schleichwegen
			["goblin", Vector2(-79, 18)], ["undead", Vector2(107, 14)],
			# Im Westen: Wachen am Weg und am Kerker
			["orc", Vector2(-52, -30)], ["undead", Vector2(-50, -56)], ["orc", Vector2(-54, -78)], ["undead", Vector2(-38, -78)], ["darkelf", Vector2(-46, -72)],
			# Im Osten: Schlackenhof und der Weg zur Esse
			["goblin", Vector2(86, -34)], ["orc", Vector2(60, -26)], ["undead", Vector2(38, -44)], ["ogre", Vector2(86, -64)],
		],
		"raid": {"first": 200.0, "every": 140.0, "squads": 1, "cap": 20},
	},
	{
		# Uebung aus dem Hauptmenue. Den Ablauf und die Gegner steuert Lesson
		"kind": "lesson", "symbol": "guard", "seed": 23, "title": "Die Übung", "goal": "Lerne, den Bund zu führen",
		"brief": "Falk zeigt dir in sieben Minuten, wie du Truppen führst, Dörfer einnimmst, baust, heilst und aus dem Wald zuschlägst.",
		"hint": "", "start": Vector2(0, 60), "river": Vector3(999, 0, 0),
		"places": {"Haselfeld": {"at": Vector2(2, -34), "side": N, "folk": 60.0, "main": true}},
		"plateaus": [],
		"roads": [[Vector2(0, 118), Vector2(0, 60), Vector2(4, 30), Vector2(4, 4), Vector2(2, -34)], [Vector2(2, -34), Vector2(0, -70), Vector2(8, -118)]],
		"groves": [Vector3(-26, 16, 13), Vector3(34, 40, 13), Vector3(-44, 62, 14), Vector3(44, 2, 13), Vector3(-44, -30, 14), Vector3(46, -52, 14), Vector3(-34, -84, 13), Vector3(40, 88, 13), Vector3(-80, 10, 14), Vector3(86, -20, 14), Vector3(-90, 90, 14), Vector3(90, 60, 14), Vector3(-90, -80, 14)],
		"hills": [Vector4(-100, 50, 22, 6.0), Vector4(98, 30, 20, 6.0), Vector4(70, -96, 22, 6.0), Vector4(-70, -110, 20, 5.0), Vector4(60, 116, 18, 5.0)],
		"troops": [["captain", Vector2(0, 65)], ["guard", Vector2(-5, 58)], ["hunter", Vector2(6, 60)]],
		"raid": {"first": INF, "every": INF, "squads": 0, "cap": 0},
	},
	{
		"sky": "Gewitter: Jeder Blitz zeigt kurz alle Feinde auf der Karte. Er schlägt an den hohen Salzsäulen ein. Leuchtet eine auf, dann schnell weg von dort, oder lockt die Horde hin!", "kind": "duel", "symbol": "wolf", "seed": 97, "rain": true, "salt": true,
		"first": ["Windrast"], "title": "Die Salzebene", "goal": "Besiege Urshka Breitnarbe im ehrlichen Zweikampf",
		"brief": "Hinter den Bergen liegt die Salzebene, flach und weiß bis zum Horizont. Dort lagert Urshka Breitnarbe mit ihrem Orkvolk. Sie greift nie von hinten an und hält, was sie verspricht. Rauna Grauwind ist hier aufgewachsen und führt euch durch das Gewitter.",
		"hint": "Auf der Ebene gibt es kaum Verstecke. Leuchtet eine Salzsäule auf, schlägt dort gleich der Blitz ein: Halte Abstand oder locke Feinde hin. Zuerst Windrast einnehmen, dann Urshkas zwei Außenlager.",
		"start": Vector2(0, 108), "river": Vector3(999, 0, 0), "ring": Vector2(0, -62), "camp": Vector2(0, -94),
		"pillars": [Vector2(-22, 34), Vector2(30, 22), Vector2(-52, 6), Vector2(62, 4), Vector2(2, -8), Vector2(-44, -52), Vector2(48, -56), Vector2(-104, 18), Vector2(106, 26), Vector2(34, 82), Vector2(-30, 84)],
		"places": {
			"Windrast": {"style": "mound", "at": Vector2(-64, 56), "side": N, "folk": 54.0},
			"Salzbrunn": {"style": "ruin", "at": Vector2(68, 50), "side": N, "folk": 46.0},
			"Narbenwacht": {"style": "waste", "at": Vector2(-84, -36), "side": G, "folk": 46.0},
			"Trommelfeld": {"style": "waste", "at": Vector2(86, -34), "side": G, "folk": 46.0, "main": true},
		},
		"plateaus": [
			[Vector4(-108, 100, 8, 5.0), [Vector2(1, 0), Vector2(0, -1)]],
			[Vector4(110, 96, 8, 5.0), [Vector2(-1, 0), Vector2(0, -1)]],
		],
		"trails": [
			[Vector2(-64, 56), Vector2(-94, 40), Vector2(-92, 4), Vector2(-84, -14)],
			[Vector2(68, 50), Vector2(98, 44), Vector2(94, 4), Vector2(86, -12)],
		],
		"roads": [
			[Vector2(0, 114), Vector2(0, 80), Vector2(-34, 62), Vector2(-64, 56)],
			[Vector2(0, 80), Vector2(36, 62), Vector2(68, 50)],
			[Vector2(0, 80), Vector2(4, 44), Vector2(-8, 12), Vector2(-12, -24), Vector2(0, -62)],
			[Vector2(-64, 56), Vector2(-66, 22), Vector2(-72, -8), Vector2(-84, -36)],
			[Vector2(68, 50), Vector2(74, 20), Vector2(76, -6), Vector2(86, -34)],
			[Vector2(-84, -36), Vector2(-50, -36), Vector2(-12, -24)],
			[Vector2(86, -34), Vector2(46, -34), Vector2(-12, -24)],
			[Vector2(0, -62), Vector2(0, -94), Vector2(4, -120)],
		],
		"groves": [Vector3(-112, 62, 11), Vector3(112, 62, 11), Vector3(-114, -74, 12), Vector3(114, -78, 12)],
		"hills": [Vector4(-112, -114, 16, 6.0), Vector4(114, -112, 16, 6.0), Vector4(56, 120, 14, 4.0), Vector4(-58, 120, 14, 4.0)],
		"troops": [
			["captain", Vector2(0, 108)], ["rauna", Vector2(6, 102)], ["guard", Vector2(-10, 100)], ["archer", Vector2(-10, 112)], ["dwarf", Vector2(14, 110)], ["engineer", Vector2(-20, 108)], ["spear", Vector2(0, 94)], ["healer", Vector2(8, 116)],
			# Spaeher der Orks in der Mitte
			["orc", Vector2(4, 22)], ["goblin", Vector2(-48, 22)], ["goblin", Vector2(54, 26)],
			# Auf den Schleichwegen
			["goblin", Vector2(-93, 14)], ["goblin", Vector2(95, 14)],
			# Aussenlager
			["orc", Vector2(-70, -22)], ["darkelf", Vector2(-66, -36)], ["orc", Vector2(-84, -58)],
			["orc", Vector2(72, -20)], ["darkelf", Vector2(66, -36)], ["ogre", Vector2(88, -58)],
		],
		"raid": {"first": 220.0, "every": 160.0, "squads": 1, "cap": 19},
	},	{
		"sky": "Moor bei Nacht: Nebelbänke ziehen umher, kleine Schwaden kriechen ihnen voraus. Wer darin steckt, ist unsichtbar und sieht selbst kaum etwas. Das gilt für beide Seiten.", "kind": "moor", "symbol": "flame", "seed": 131, "night": true,
		"first": [], "title": "Der vergessene Turm", "goal": "Zündet die drei Wachlaternen an und stellt Qarrith",
		"brief": "Mitten im Moor steht der Turm, in dem Vharoth einst zu Hause war. Niemand im Bund spricht darüber. In seinem Wachbuch muss stehen, was damals geschah. Qarrith hütet es, freundlich, höflich und immer einen Satz zu ehrlich.",
		"hint": "Schicke Trupps oder Tarin zu den drei Wachlaternen, die Reihenfolge ist egal. Im Nebel kommst du ungesehen heran. Brennen alle drei, ist der Weg zum Turm frei.",
		"start": Vector2(0, 110), "river": Vector3(999, 0, 0), "tower": Vector2(0, -12), "masks": [Vector2(-22, -3), Vector2(-9, 9), Vector2(9, 9), Vector2(22, -3)],
		"bowls": {"Westlaterne": Vector2(-88, 0), "Ostlaterne": Vector2(90, 8), "Nordlaterne": Vector2(4, -98)},
		"gates_moor": [Vector2(-112, -60), Vector2(112, -56), Vector2(-40, -114), Vector2(48, -112)],
		# Wandernder Nebel: Halbmesser, dann der Rundweg
		"banks": [
			[21.0, Vector2(-40, 72), Vector2(-92, 34), Vector2(-86, -10), Vector2(-50, 24)],
			[20.0, Vector2(96, 30), Vector2(48, 78), Vector2(30, 54), Vector2(78, 2)],
			[21.0, Vector2(-54, -58), Vector2(-14, -92), Vector2(26, -96), Vector2(-24, -62)],
			[19.0, Vector2(62, -40), Vector2(92, -6), Vector2(104, -44), Vector2(58, -90)],
			[18.0, Vector2(8, 92), Vector2(18, 50), Vector2(-26, 46), Vector2(-20, 88)],
			[18.0, Vector2(-104, -36), Vector2(-76, -84), Vector2(-50, -96), Vector2(-66, -44)],
		],
		"streams": [
			[Vector2(-58, 66), Vector2(-46, 44), Vector2(-28, 40), Vector2(-12, 44)],
			[Vector2(66, 62), Vector2(50, 46), Vector2(36, 48), Vector2(16, 40)],
		],
		# Moorloecher (x, z, Radius): flach, man watet hindurch
		"ponds": [Vector3(-84, 26, 9), Vector3(-52, 2, 8), Vector3(-100, -34, 10), Vector3(-58, -40, 9), Vector3(-26, -62, 10), Vector3(-44, -90, 9), Vector3(24, -64, 9), Vector3(60, -40, 10), Vector3(100, -36, 10), Vector3(52, 4, 8), Vector3(100, 36, 9), Vector3(18, 66, 7), Vector3(-22, 90, 8), Vector3(40, 96, 9), Vector3(66, -92, 9), Vector3(36, 22, 7), Vector3(-34, 20, 7)],
		"places": {
			"Torfbruch": {"style": "lake", "at": Vector2(-58, 66), "side": N, "folk": 54.0},
			"Binsenried": {"style": "lake", "at": Vector2(66, 62), "side": N, "folk": 48.0},
			"Krähenmoor": {"style": "ruin", "at": Vector2(-84, -72), "side": G, "folk": 46.0},
			"Schwarzweiher": {"style": "ruin", "at": Vector2(86, -70), "side": G, "folk": 46.0, "main": true},
		},
		"plateaus": [],
		"trails": [
			[Vector2(-58, 66), Vector2(-100, 52), Vector2(-104, 18), Vector2(-90, 2)],
			[Vector2(66, 62), Vector2(104, 54), Vector2(106, 26), Vector2(92, 10)],
			[Vector2(-84, -72), Vector2(-58, -102), Vector2(-24, -108), Vector2(2, -100)],
		],
		"roads": [
			[Vector2(0, 116), Vector2(0, 84), Vector2(-30, 72), Vector2(-58, 66)],
			[Vector2(0, 84), Vector2(34, 74), Vector2(66, 62)],
			[Vector2(0, 84), Vector2(-2, 52), Vector2(0, 30), Vector2(0, 4)],
			[Vector2(-58, 66), Vector2(-60, 36), Vector2(-66, 14), Vector2(-86, 0)],
			[Vector2(66, 62), Vector2(64, 36), Vector2(68, 16), Vector2(88, 8)],
			[Vector2(-86, 0), Vector2(-72, -30), Vector2(-84, -72)],
			[Vector2(88, 8), Vector2(76, -26), Vector2(86, -70)],
			[Vector2(-72, -30), Vector2(-46, -58), Vector2(-24, -82), Vector2(4, -96)],
			[Vector2(76, -26), Vector2(48, -56), Vector2(28, -82), Vector2(4, -96)],
			[Vector2(-2, 52), Vector2(-34, 34), Vector2(-66, 14)],
			[Vector2(-2, 52), Vector2(34, 36), Vector2(68, 16)],
		],
		"groves": [Vector3(-108, 84, 12), Vector3(108, 88, 12), Vector3(-112, -108, 12), Vector3(112, -104, 12), Vector3(-110, -20, 9), Vector3(112, -14, 8), Vector3(-26, 104, 9), Vector3(34, 104, 9), Vector3(-58, -14, 8), Vector3(56, -10, 8), Vector3(52, -98, 9)],
		"hills": [Vector4(-114, 112, 16, 5.0), Vector4(114, 114, 16, 5.0), Vector4(-20, -122, 12, 4.0), Vector4(116, -118, 14, 5.0)],
		"troops": [
			["captain", Vector2(0, 110)], ["sileth", Vector2(6, 104)], ["guard", Vector2(-10, 102)], ["archer", Vector2(-10, 114)], ["dwarf", Vector2(14, 112)], ["engineer", Vector2(-20, 110)], ["spear", Vector2(0, 96)], ["healer", Vector2(8, 118)], ["hunter", Vector2(18, 104)],
			# Westlaterne
			["orc", Vector2(-80, 8)], ["darkelf", Vector2(-94, -10)], ["goblin", Vector2(-96, 10)],
			# Ostlaterne
			["orc", Vector2(82, 16)], ["undead", Vector2(98, 0)], ["goblin", Vector2(98, 18)],
			# Nordlaterne
			["ogre", Vector2(4, -86)], ["darkelf", Vector2(-8, -100)], ["imp", Vector2(16, -100)],
			# Unterwegs im Moor
			["goblin", Vector2(-30, 38)], ["goblin", Vector2(38, 38)], ["undead", Vector2(-48, -56)], ["imp", Vector2(50, -54)],
			# Doerfer der Horde
			["orc", Vector2(-76, -60)], ["goblin", Vector2(78, -58)],
		],
		"raid": {"first": 210.0, "every": 175.0, "squads": 1, "cap": 18},
	},	{
		"sky": "Schneesturm: Vor jeder eisigen Böe werdet ihr gewarnt. Trupps im Freien verlieren dann Kraft und werden langsamer, auch die der Horde. Brennende Feuer, Dörfer und Tarins Flammenschwert halten warm.", "kind": "relief", "symbol": "flame", "seed": 173, "snow": true, "dusk": true, "most": 4,
		"first": [], "title": "Die dunkle Feste", "goal": "Haltet die drei Eidfeuer und stellt Vharoth",
		"brief": "Hinter dem letzten Pass steht Vharoths Feste. Sein Tor ist aus Eis, das nur Eidfeuer schmelzen. Sileth, Odrun und Rauna halten mit eigenen Trupps je ein Feuer. Tarin steht in der Mitte und hilft, wo es brennt.",
		"hint": "Eure Verbündeten kämpfen selbst um die drei Feuer. Haltet ein paar Trupps in der Mitte bereit. Ruft jemand um Hilfe, zeigt ein Schild den Weg und die Zeit. Tippt darauf, dann springt die Karte dorthin.",
		"start": Vector2(0, 66), "river": Vector3(999, 0, 0), "court": Vector2(0, -80),
		"bowls": {"Westfeuer": Vector2(-84, 0), "Torfeuer": Vector2(0, -26), "Ostfeuer": Vector2(84, 0)},
		# Von hier brechen die drei Helden auf
		"camps": [Vector2(-60, 28), Vector2(0, 8), Vector2(60, 28)],
		# Daher kommt die Horde, je Feuer
		"paths": [[Vector2(-112, -26), Vector2(-94, -36), Vector2(-114, 20)], [Vector2(-44, -52), Vector2(44, -52), Vector2(-36, -34)], [Vector2(112, -26), Vector2(94, -36), Vector2(114, 20)]],
		"friends_at": [Vector2(-34, 4), Vector2(34, 4), Vector2(-42, -16), Vector2(42, -16)],
		"places": {
			"Letzte Rast": {"style": "mound", "at": Vector2(0, 40), "side": R, "folk": 60.0, "main": true},
			"Frostkralle": {"style": "ruin", "at": Vector2(-88, -78), "side": G, "folk": 48.0},
			"Eisgrat": {"style": "ruin", "at": Vector2(88, -78), "side": G, "folk": 48.0},
		},
		"plateaus": [],
		"trails": [
			[Vector2(0, 40), Vector2(-40, 62), Vector2(-92, 50), Vector2(-104, 16), Vector2(-90, 2)],
			[Vector2(0, 40), Vector2(40, 62), Vector2(92, 50), Vector2(104, 16), Vector2(90, 2)],
		],
		"roads": [
			[Vector2(0, 112), Vector2(0, 66), Vector2(0, 40)],
			[Vector2(0, 40), Vector2(0, 8), Vector2(0, -22), Vector2(0, -58), Vector2(0, -78)],
			[Vector2(0, 40), Vector2(-34, 28), Vector2(-62, 18), Vector2(-82, 4)],
			[Vector2(0, 40), Vector2(34, 28), Vector2(62, 18), Vector2(82, 4)],
			[Vector2(-82, 2), Vector2(-46, -12), Vector2(-2, -22)],
			[Vector2(82, 2), Vector2(46, -12), Vector2(2, -22)],
			[Vector2(-84, 2), Vector2(-94, -36), Vector2(-88, -78)],
			[Vector2(84, 2), Vector2(94, -36), Vector2(88, -78)],
			[Vector2(-92, -34), Vector2(-48, -46), Vector2(-2, -24)],
			[Vector2(92, -34), Vector2(48, -46), Vector2(2, -24)],
		],
		"groves": [Vector3(-108, 88, 13), Vector3(108, 90, 13), Vector3(-58, 88, 11), Vector3(60, 90, 11), Vector3(-26, -4, 8), Vector3(28, -4, 8), Vector3(-60, -20, 8), Vector3(60, -20, 8), Vector3(-116, -52, 9), Vector3(116, -52, 9), Vector3(-56, -106, 10), Vector3(56, -106, 10), Vector3(-66, 64, 9), Vector3(66, 64, 9)],
		"hills": [Vector4(-114, 114, 16, 6.0), Vector4(114, 114, 16, 6.0), Vector4(-116, -114, 15, 8.0), Vector4(116, -114, 15, 8.0), Vector4(-52, -84, 9, 5.0), Vector4(52, -84, 9, 5.0)],
		"troops": [
			["captain", Vector2(0, 66)], ["guard", Vector2(-10, 62)], ["archer", Vector2(-8, 74)], ["spear", Vector2(10, 62)], ["dwarf", Vector2(18, 70)], ["healer", Vector2(6, 78)], ["engineer", Vector2(-20, 70)],
			# An den Feuern
			["goblin", Vector2(-86, -6)], ["darkelf", Vector2(-92, 2)],
			["orc", Vector2(-4, -32)], ["goblin", Vector2(8, -30)],
			["orc", Vector2(86, -6)], ["goblin", Vector2(94, 2)],
		],
		"raid": {"first": 150.0, "every": 130.0, "squads": 1, "cap": 22},
	},
	{
		# Testecke fuer Pfahlzaun, Laufgang, Tor und Reparatur. Steht auf keiner Weltkarte, zu starten mit "--level 11"
		"kind": "outpost", "symbol": "guard", "seed": 41, "title": "Der Außenposten", "belfry": true, "rebirth": true, "goal": "Erobere den Außenposten und halte ihn",
		"brief": "", "hint": "", "start": Vector2(0, 62), "river": Vector3(999, 0, 0),
		"places": {"Wallhof": {"at": Vector2(0, -34), "side": G, "folk": 50.0, "main": true, "camp": true}},
		"rampart": {
			"at": Vector2(0, -30), "place": "Wallhof",
			"ring": [Vector2(-26, 34), Vector2(28, 34), Vector2(38, 20), Vector2(36, -20), Vector2(20, -34), Vector2(-20, -34), Vector2(-38, -20), Vector2(-38, 20)],
			"gates": [[Vector2(0, 34), Vector2(0, 1), "Südtor"], [Vector2(-38, 0), Vector2(-1, 0), "Westtor"]],
			"ramps": [Vector2(-18, 34), Vector2(20, 34), Vector2(37, 0)],
			"towers": [Vector2(-33, 26), Vector2(33, 27), Vector2(-29, -27)],
		},
		"plateaus": [],
		"roads": [[Vector2(0, 118), Vector2(0, 62), Vector2(4, 24), Vector2(0, 0), Vector2(0, -12)], [Vector2(-16, -30), Vector2(-34, -30), Vector2(-70, -24), Vector2(-118, -30)]],
		"groves": [Vector3(-32, 34, 13), Vector3(36, 30, 13), Vector3(56, -20, 14), Vector3(-60, 4, 12), Vector3(-50, -70, 14), Vector3(30, -84, 14), Vector3(-90, 60, 14), Vector3(90, 60, 14)],
		"hills": [Vector4(-100, 50, 22, 6.0), Vector4(98, 30, 20, 6.0), Vector4(70, -96, 22, 6.0), Vector4(-70, -110, 20, 5.0)],
		"troops": [
			["captain", Vector2(0, 62)], ["guard", Vector2(-8, 54)], ["guard", Vector2(8, 54)], ["spear", Vector2(0, 50)], ["archer", Vector2(-9, 63)], ["archer", Vector2(9, 63)], ["engineer", Vector2(-6, 71)], ["ram", Vector2(0, 42)],
			["darkelf", Vector2(-11, -11.46)], ["darkelf", Vector2(12, -11.46)], ["darkelf", Vector2(-21.1, -20)],
			["goblin", Vector2(0, -19)], ["goblin", Vector2(-13, -28)], ["orc", Vector2(4, -23)], ["goblin", Vector2(-15, 14)], ["slinger", Vector2(9, -31)],
		],
		"pause": 75.0,
		"storm": {"kinds": ["goblin", "toad", "hordram", "orc", "slinger", "goblin"], "from": [Vector2(0, 84), Vector2(-104, -30)]},
		"raid": {"first": INF, "every": INF, "squads": 0, "cap": 0},
	},
	{
		# Das neue erste Kapitel nach docs/plan-kapitel-1-2.md. Loest Mission 0 erst ab, wenn es freigegeben ist
		"kind": "reclaim", "symbol": "guard", "seed": 15, "helper": "Bachweiler",
		"title": "Das Flusstal", "belfry": true, "goal": "Erobere die Schartenburg und hol Aldwins Turm zurück",
		"brief": "Goblins haben das Flusstal überrannt und sitzen in der Schartenburg. Mittendrin steht Aldwins Turm, und sein Feuer ist erloschen. Hol ihn zurück und halte ihn.",
		"hint": "Eichenhof wird angegriffen! Tippe auf „Alle“ und dann auf die Goblins hinter dem Dorf im Nordosten. Gerettete Verbündete schließen sich dir an.",
		"start": Vector2(-98, 92), "river": Vector3(8, 14, 0.045), "bridges": [-69],
		"places": {
			"Eichenhof": {"style": "tree", "at": Vector2(-64, 58), "side": N, "folk": 44.0, "beastfolk": true},
			"Steinkuppe": {"style": "terrace", "at": Vector2(-58, -48), "side": N, "folk": 50.0, "dwarven": true},
			"Bachweiler": {"style": "lake", "at": Vector2(62, 52), "side": G, "folk": 40.0},
			"Schartenburg": {"at": Vector2(72, -68), "side": G, "folk": 50.0, "main": true, "camp": true},
		},
		"rampart": {
			"at": Vector2(75, -66), "place": "Schartenburg",
			"ring": [Vector2(-26, 38), Vector2(24, 38), Vector2(38, 24), Vector2(40, -18), Vector2(22, -42), Vector2(-16, -42), Vector2(-38, -28), Vector2(-38, 24)],
			"gates": [[Vector2(0, 38), Vector2(0, 1), "Südtor"], [Vector2(-38, -4), Vector2(-1, 0), "Westtor"]],
			"ramps": [Vector2(-18, 38), Vector2(39, 3), Vector2(-27, -35)],
			"towers": [Vector2(-32, 31), Vector2(31, 31), Vector2(31, -30)],
		},
		"beacon": Vector2(20, -18), # Aldwins Turm im Hof
		"plateaus": [
			[Vector4(-58, -48, 20, 6.5), [Vector2(0, 1)]],
			[Vector4(33, 20.5, 9, 6.0), [Vector2(1, 0), Vector2(0, -1)]],
			[Vector4(101, 84, 9, 7.0), [Vector2(-1, 0), Vector2(0, -1)]], # hier harren die Zwerge aus
		],
		"streams": [[Vector2(62, 52), Vector2(48, 66), Vector2(30, 72), Vector2(17, 70)]],
		"trails": [
			# Hinter der Bruecke um die Burg herum bis vor den Nordzaun, dort passt ein Belagerungsturm
			[Vector2(17, -63), Vector2(27, -86), Vector2(40, -106), Vector2(62, -113), Vector2(77, -110), Vector2(77, -102)],
			[Vector2(-30, 36), Vector2(-26, 0), Vector2(-30, -28)],
			[Vector2(72, 42), Vector2(84, 54), Vector2(92, 66), Vector2(95, 74)],
		],
		"roads": [
			[Vector2(-98, 92), Vector2(-80, 74), Vector2(-64, 58), Vector2(-30, 38), Vector2(0, 34), Vector2(22, 33), Vector2(45, 42), Vector2(62, 52)],
			[Vector2(62, 52), Vector2(74, 22), Vector2(72, -8), Vector2(75, -30), Vector2(75, -42), Vector2(75, -55)],
			[Vector2(-64, 58), Vector2(-68, 20), Vector2(-60, -10), Vector2(-58, -40)],
			[Vector2(-58, -10), Vector2(-32, -30), Vector2(-14, -62), Vector2(-3, -75), Vector2(17, -63), Vector2(34, -70), Vector2(51, -69), Vector2(62, -70)],
		],
		"groves": [Vector3(-34, 62, 10), Vector3(-37, 18, 10), Vector3(36, 52, 9), Vector3(38, 66, 9), Vector3(35, -40, 11), Vector3(-28, -58, 11), Vector3(96, 0, 12), Vector3(-90, 24, 11), Vector3(-101, -54, 13)],
		"hills": [Vector4(-105, -10, 20, 6.0), Vector4(-20, 96, 24, 5.0), Vector4(-100, -100, 26, 8.0), Vector4(10, -114, 14, 5.0), Vector4(118, 30, 14, 5.0)],
		"troops": [
			["captain", Vector2(-98, 92)], ["guard", Vector2(-91, 85)], ["archer", Vector2(-96, 101)], ["herald", Vector2(-94.2, 90.6)],
			# Strassensperre an der Furt, Huegel und Hinterhalt im Wald
			["goblin", Vector2(34, 33)], ["goblin", Vector2(34, 41)], ["slinger", Vector2(30.5, 25.0)], ["slinger", Vector2(27.6, 22.6)],
			# Bachweiler
			["goblin", Vector2(52, 54)], ["slinger", Vector2(70, 44)], ["orc", Vector2(64, 38)],
			# Steinkuppe und der Weg dorthin
			["orc", Vector2(-58, -28)], ["slinger", Vector2(-65, -35)], ["slinger", Vector2(-50, -35)], ["goblin", Vector2(-58, -36)],
			["slinger", Vector2(-34, -24)], # der zweite sieht auch den Schleichweg
			# Bruecke, Wald davor, Schleichweg
			["goblin", Vector2(30, -68)], ["goblin", Vector2(28, -42)], ["goblin", Vector2(46, -112)],
			# Strasse zum Suedtor und die Burg: Schuetzen auf dem Zaun, die Schweren im Hof
			["slinger", Vector2(78, -24)], ["slinger", Vector2(63.6, -44.9)], ["slinger", Vector2(96.7, -64.1)], ["goblin", Vector2(66, -58)], ["orc", Vector2(80, -60)], ["hurler", Vector2(83, -54)],
		],
		# Eichenhof wird angegriffen. Versatz zum Turmplatz in Metern: seitlich und nach vorn
		"plight": {"place": "Eichenhof", "hold": 60.0, "friends": [["spear", Vector2(0, 5)], ["engineer", Vector2(-9, -2)]],
			"foes": [["goblin", Vector2(-9, 19)], ["goblin", Vector2(9, 19)], ["orc", Vector2(0, 27)]]},
		# In der Ecke hinter Bachweiler stehen Zwerge auf einem Huegel, rundherum lauert die Horde
		"friends": [["dwarf", Vector2(101, 84)]],
		"pinned": {"at": Vector2(101, 84), "teller": "Bachweiler", "foes": [["goblin", Vector2(-30, -3)], ["orc", Vector2(3, -30)], ["slinger", Vector2(-14, 25)], ["goblin", Vector2(24, 9)]]},
		# Hinterhalte: Mitte und Umkreis des Wegs, noetige Trupps, dazu wer im Wald wartet (siehe Lurk)
		"lurk": [
			{"at": Vector2(31, 38), "far": 17.0, "need": 3, "troops": [["orc", Vector2(34, 49)], ["toad", Vector2(39, 52)]]},
			{"at": Vector2(-61, -10), "far": 18.0, "need": 2, "troops": [["toad", Vector2(-79, -12)], ["toad", Vector2(-79, -20)]]},
			{"at": Vector2(74, -20), "far": 17.0, "need": 3, "troops": [["goblin", Vector2(58, -12)], ["orc", Vector2(58, -20)], ["toad", Vector2(92, -14)]]},
		],
		# Streife: geht zwischen der Waldlichtung und der Strasse vor der Furt hin und her
		"stroll": {"kind": "goblin", "from": Vector2(-28, -6), "to": Vector2(-2, 34)},
		"lent": 3, # Schuetzen aus Bachweiler auf den Tuermen des Zauns
		"ally": "Steinkuppe", # gehoert es dem Spieler, kommt der Gegenangriff nur von Sueden
		"pause": 25.0,
		"storm": {"kinds": ["hordram", "goblin", "orc", "slinger", "toad", "orc", "goblin", "slinger"], "west": ["orc", "goblin", "slinger", "toad", "goblin"], "from": [Vector2(118, -26), Vector2(24, -118)]},
		"raid": {"first": 240.0, "every": 110.0, "squads": 1, "cap": 22},
	},
]

static var current := 0
static var ask := true # beim Start zuerst die Missionsauswahl zeigen


static var tell := false # die naechste Mission beginnt mit der Kamerafahrt

const GROW := 1.575 # so viel groesser als die Zahlen oben ist die Karte
const LEDGE := 14.0 # begehbarer Rand zwischen Dorfzaun und Felskante

static var _built := {}


static func now() -> Dictionary:
	if current not in _built:
		_built[current] = _grow(LIST[current])
	return _built[current]


## Zieht eine Mission auf die volle Kartengroesse auseinander. Doerfer auf Anhoehen
## bekommen rundherum Platz, um dort Trupps aufzustellen.
static func _grow(raw: Dictionary) -> Dictionary:
	var l := raw.duplicate(true)
	if l.has("castle"):
		# Die Burg behaelt ihre Masse, nur die Strassen reichen bis zum Kartenrand
		for road: Array in l["roads"]:
			road[-1] += (road[-1] - road[-2]).normalized() * 60.0
		return l
	l["start"] *= GROW
	l["river"] = Vector3(raw["river"].x * GROW, raw["river"].y * GROW, raw["river"].z / GROW)
	for place: Dictionary in l["places"].values():
		place["at"] *= GROW
	if "rampart" in l:
		l["rampart"]["at"] *= GROW # der Zaun selbst behaelt seine Masse
	for p: Array in l["plateaus"]:
		var v: Vector4 = p[0]
		var r := v.z * 1.3
		for place: Dictionary in l["places"].values():
			if (place["at"] as Vector2).distance_to(Vector2(v.x, v.y) * GROW) < 4.0:
				r = (Village.FENCE_FORT if place.get("fort", false) else Village.FENCE) + place.get("ledge", LEDGE)
		p[0] = Vector4(v.x * GROW, v.y * GROW, r, v.w)
	if "stroll" in l:
		l["stroll"]["from"] *= GROW
		l["stroll"]["to"] *= GROW
	for trap: Dictionary in l.get("lurk", []):
		trap["at"] *= GROW
		for g: Array in trap["troops"]:
			g[1] *= GROW
	l["bridges"] = l.get("bridges", []).map(func(z: float) -> float: return z * GROW)
	for road: Array in l["roads"] + l.get("trails", []):
		for i in road.size():
			road[i] *= GROW
	for stream: Array in l.get("streams", []):
		for i in stream.size():
			stream[i] *= GROW
	for i in l["groves"].size():
		var g: Vector3 = l["groves"][i]
		l["groves"][i] = Vector3(g.x * GROW, g.y * GROW, g.z * 1.2)
	for i in l["hills"].size():
		var h: Vector4 = l["hills"][i]
		l["hills"][i] = Vector4(h.x * GROW, h.y * GROW, h.z * GROW, h.w)
	for i in l.get("fog", []).size():
		var f: Vector3 = l["fog"][i]
		l["fog"][i] = Vector3(f.x * GROW, f.y * GROW, f.z * 1.25)
	for name_: String in l.get("bowls", {}):
		l["bowls"][name_] *= GROW
	if "lava" in l:
		for line: Array in Lava.lines(l["lava"]):
			for i in line.size():
				line[i] *= GROW
		for g: Dictionary in l["lava"]["gates"]:
			g["at"] *= GROW
		l["volcano"] = Vector3(raw["volcano"].x, raw["volcano"].y, raw["volcano"].z) * GROW
		l["cage"] *= GROW
		l["forge"] *= GROW
		# Lichtungen um Kerker, Esse und Schleusen
		l["glades"] = [Vector3(l["cage"].x, l["cage"].y + 4.0, 17.0), Vector3(l["forge"].x, l["forge"].y - 2.0, 24.0)]
		for g: Dictionary in l["lava"]["gates"]:
			l["glades"].append(Vector3(g["at"].x, g["at"].y + 3.0, 19.0))
	if "ring" in l:
		l["ring"] *= GROW
		l["camp"] *= GROW
		l["pillars"] = l["pillars"].map(func(p: Vector2) -> Vector2: return p * GROW)
		l["glades"] = [Vector3(l["ring"].x, l["ring"].y, 26.0), Vector3(l["camp"].x, l["camp"].y, 24.0)]
	if "tower" in l:
		l["tower"] *= GROW
		l["ponds"] = l["ponds"].map(func(p: Vector3) -> Vector3: return p * GROW)
		for key: String in ["masks", "gates_moor"]:
			l[key] = l[key].map(func(p: Vector2) -> Vector2: return p * GROW)
		l["glades"] = [Vector3(l["tower"].x, l["tower"].y + 6.0, 46.0)]
		for at: Vector2 in l["bowls"].values():
			l["glades"].append(Vector3(at.x, at.y, 13.0))
		for route: Array in l["banks"]:
			for i in range(1, route.size()):
				route[i] *= GROW
	if "court" in l:
		l["court"] *= GROW
		for key: String in ["camps", "friends_at"]:
			l[key] = l[key].map(func(p: Vector2) -> Vector2: return p * GROW)
		l["paths"] = l["paths"].map(func(row: Array) -> Array: return row.map(func(p: Vector2) -> Vector2: return p * GROW))
		l["glades"] = [Vector3(l["court"].x, l["court"].y - 4.0, 50.0)]
		for at: Vector2 in l["bowls"].values():
			l["glades"].append(Vector3(at.x, at.y, 17.0))
	if "dens" in l:
		l["dens"] = l["dens"].map(func(p: Vector2) -> Vector2: return p * GROW)
	if "beacon" in l:
		l["beacon"] += l["rampart"]["at"] # Versatz im Hof, in echten Metern
	if "pinned" in l:
		l["pinned"]["at"] *= GROW
		l["glades"] = [Vector3(l["pinned"]["at"].x, l["pinned"]["at"].y, 33.0)]
	for t: Array in l["troops"] + l.get("friends", []):
		t[1] *= GROW
	for g: Dictionary in l.get("gates", []):
		g["at"] *= GROW
	if "storm" in l:
		l["storm"]["from"] = l["storm"]["from"].map(func(p: Vector2) -> Vector2: return p * GROW)
	return l
