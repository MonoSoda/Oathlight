"""Rufe der Trupps beim Antippen (wahl), Losschicken (befehl) und Angreifen (angriff), je zwei. Haengt sie an zeilen.json an."""
import json, sys
R = {
 'soldat': {'wahl': [("Captain, we are ready.", "Hauptmann, wir sind bereit."), ("Awaiting your orders.", "Wir warten auf Befehle.")], 'befehl': [("At once, Captain!", "Sofort, Hauptmann!"), ("Shields up, and march!", "Schilde hoch und Marsch!")], 'angriff': [("For the Oath! Charge!", "Für den Eid! Zum Angriff!"), ("Forward, men! Attack!", "Vorwärts, Männer! Angriff!")]},
 'zwerg': {'wahl': [("The hammers are ready.", "Die Hämmer sind bereit."), ("What needs breaking today?", "Was gibt es heute zu zerschlagen?")], 'befehl': [("Slow, but we get there.", "Langsam, aber wir kommen an."), ("Steady as stone, let's go.", "Ruhig wie Stein, los geht's.")], 'angriff': [("Bring the axes! Strike!", "Äxte raus! Schlagt zu!"), ("For the mountain! Attack!", "Für den Berg! Angriff!")]},
 'elf': {'wahl': [("The forest is listening.", "Der Wald hört dir zu."), ("My bow is yours, Captain.", "Mein Bogen gehört dir, Hauptmann.")], 'befehl': [("Quietly now, follow me.", "Leise jetzt, folgt mir."), ("They will not hear us.", "Sie werden uns nicht hören.")], 'angriff': [("Loose your arrows! Now!", "Lasst die Pfeile fliegen! Jetzt!"), ("I have them in my sight!", "Ich habe sie im Blick!")]},
 'tier': {'wahl': [("My ears are wide open.", "Meine Ohren sind gespitzt."), ("Where shall I run, Captain?", "Wohin soll ich laufen, Hauptmann?")], 'befehl': [("I am already on my way!", "Ich bin schon unterwegs!"), ("Try to keep up with me!", "Versucht mal mitzuhalten!")], 'angriff': [("Now we bite back! Go!", "Jetzt beißen wir zurück! Los!"), ("At them! All together!", "Auf sie! Alle zusammen!")]},
 'tarin': {'wahl': [("I am with you.", "Ich bin bei euch."), ("The fire is still burning.", "Das Feuer brennt noch.")], 'befehl': [("Stay close to me.", "Bleibt dicht bei mir."), ("Come on, this way.", "Kommt mit, hier entlang.")], 'angriff': [("For the Oath! Follow me!", "Für den Eid! Mir nach!"), ("Together! Attack!", "Zusammen! Angriff!")]},
}
# Odrun, Rauna und Sileth rufen dasselbe wie ihr Volk, aber mit eigener Stimme
R.update({'odrun': R['zwerg'], 'rauna': R['tier'], 'sileth': R['elf']})
E = {'wahl': .6, 'befehl': .8, 'angriff': 1.3}
Z = [z for z in json.load(open(sys.argv[1])) if z['ort'] != 'ruf']; n = 200
for w, d in R.items():
    for was, l in d.items():
        for i, (en, de) in enumerate(l): Z.append({'nr': n, 'who': 'schmied' if w == 'zwerg' else w, 'mood': was, 'ort': 'ruf', 'de': de, 'en': en, 'gefuehl': E[was], 'name': f'{w}_{was}_{i + 1}'}); n += 1
json.dump(Z, open(sys.argv[2], 'w'), ensure_ascii=False, indent=1); print(len(Z))
