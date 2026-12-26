"""Regie: je Zeile, wie viele Saetze zusammen gesprochen werden, mit wie viel Gefuehl (@) und welcher Pause danach (~ in Sekunden).
Schluessel ist der Anfang des deutschen Textes. * nimmt alle uebrigen Saetze. Was hier fehlt, liest die Chronik ruhig."""
REGIE = {
"Na endlich. Ich bin Pikk": "2@.7 ~.5 *@.6", "Drei Tage habt": "1@.7 ~.4 *@.5", "Seht euch um": "2@.5 ~.6 *@.8", "Ysmeth Halblicht! Wo": "*@1.1",
"Wartet! Senkt": "2@1.3 ~.3 *@.9", "Na endlich. Vier": "2@.9 ~.4 *@1.0", "Odrun Kettengrund, nehme": "2@.6 ~.3 *@.7", "Ah, der Hauptmann": "2@.5 ~.9 *@.6",
"Mit deinem eigenen": "*@1.4", "Zwei Lager habt": "1@.7 ~.5 2@.6 ~.6 *@.8", "Ein Kreis, zwei": "*@.8", "Wenn ich aushole": "*@.7", "Bleib liegen": "1@.6 ~.6 1@1.2 ~.4 *@.6",
"Nicht jetzt! Bitte": "*@1.4", "Niemand geht hier": "1@.9 ~.4 2@1.0 ~.5 *@.6", "Ein Zweikampf! Und": "2@.9 ~.5 1@.7 ~.5 *@.6", "Wir hatten eine": "*@1.3", "Mein Volk steht": "*@1.3",
"Hattet ihr, ja": "2@.6 ~.6 1@.5 ~.5 *@1.0", "Verständlich.": "2@.6 ~.6 1@.5 ~.5 *@1.0", "Das war beeindruckend": "3@.6 ~.9 *@.7", "Er hat Angst": "1@.5 ~.7 *@.7",
"Ein Wachturm des": "1@.6 ~.4 *@.7", "Willkommen, willkommen": "2@.9 ~.4 *@.6", "Wir suchen das": "*@.8", "Das darf ich": "1@.6 ~.4 2@.7 ~.4 *@.6",
"„Wächter Vharoth, neunzigste Nacht allein. Keine Ablösung. Ich": "2@.35 ~.7 *@.4", "Der versiegelte Brief": "2@.5 ~.6 *@.55", "Der Rat hat": "2@.5 ~.6 1@.5 ~.5 *@.55",
"Jetzt will er": "2@.5 ~.5 2@.5 ~.9 *@.6", "Komm mit uns": "*@.6", "Zu freundlich": "2@.6 ~.5 2@.6 ~.6 *@.5", "Sileth, Odrun, Rauna, zu": "*@1.1", "Halt. Wer da": "2@.9 ~1.0 1@.5 ~.6 *@.45",
"Vharoth! Wir haben": "*@1.2", "Worte. Mit": "2@.5 ~.6 1@.7 ~.7 *@.4", "Zum Torfeuer": "*@.5", "Er ist kein Feind": "2@.6 ~.6 *@.75",
"„Wächter Vharoth, neunzigste Nacht allein. Keine Ablösung.“": "2@.35 ~.9 1@.5 ~.6 *@.45", "Der Junge mit": "2@.4 ~.8 *@.35", "Jetzt komme ich": "2@.6 ~.6 1@.6 ~.8 *@.5",
"Keine besonderen": "1@.4 ~.6 *@.35", "Wer hat mich neben": "2@.9 ~.4 *@.8", "Halbe Decke": "1@.8 ~.3 *@.9", "Geht nach Hause": "*@.4",
"Hauptmann Tarin! Eichenhof": "2@1.1 ~.2 *@1.0", "Und ihr seid": "1@.9 ~.3 *@.9", "Dann lassen wir": "1@.8 ~.4 *@1.4", "Ich war ganz": "1@.6 ~.4 *@.55", "Dann finden wir": "1@.7 ~.4 *@1.0",
"Dreißig Jahre": "1@.5 ~.5 *@.7", "Trupps nach vorn": "1@1.1 ~.3 *@1.1", "Hauptmann, der Bund": "*@1.3", "Sieben Minuten. Ihr": "1@.5 ~.8 1@.8 ~.4 *@1.4",
"Hauptmann, im Dunkeln": "2@.5 ~.5 *@.6", "Ein Hauptmann mit": "1@.6 ~.5 *@.5", "Dann machen wir": "1@.8 ~.3 *@1.2", "Vierhundertzwölf": "2@.3 ~.9 *@.5", "Erst holen wir": "1@.8 ~.4 *@.7",
"Willkommen bei mir": "2@.6 ~.6 *@.6", "Seht ihr die Salz": "2@.6 ~.3 1@1.0 ~.3 *@.6", "Der Bund kommt": "2@.7 ~.5 *@.8", "Erst die Lager": "1@.8 ~.3 *@1.1",
"Meine Mutter hat": "1@.5 ~.4 *@.55", "Gute Zwergenarbeit": "2@.6 ~.4 *@.7", "Der Nebel wandert": "1@.7 ~.4 *@.7", "Besuch? Im Moor": "3@1.0 ~.5 1@.8 ~1.0 *@.6", "Achtet auf": "1@.8 ~.3 *@1.1",
"Das Tor ist aus": "2@.7 ~.5 *@.8", "Meine Bögen": "1@.7 ~.3 *@.7", "Dann nehme ich": "1@.7 ~.4 *@.6", "Und ich bekomme": "2@.8 ~.4 *@.9", "Bleibt bei einer": "1@.7 ~.4 1@.8 ~.8 *@.6",
"Zündet die Warn": "1@1.4 ~.2 *@1.3", "„Schön, dass du": "2@.9 ~.3 *@.8", "„Halt! Bitte. Die": "2@1.1 ~.6 1@.6 ~.7 1@.5 ~.4 *@.5", "„Ein sauberer": "1@.4 ~.6 *@.45",
"„Du kämpfst sauber": "2@.6 ~.6 1@.8 ~.5 1@.6 ~.7 *@.55", "„Ja, er hat sie": "2@.55 ~.7 2@.6 ~.5 1@.8 ~.8 *@.5", "„Hörst du das": "1@.5 ~.5 1@.6 ~.7 2@.7 ~.6 *@.5", "„Krieger? Hier": "3@.9 ~.4 2@.6 ~.6 *@.6",
}

import re
def saetze(t):
    """Saetze mit ihrem Ende im angezeigten Text. Drei Punkte sind eine Pause, kein Ende."""
    out, von = [], 0
    for m in re.finditer(r'(?<!\.)(?<! \.)[.!?](?!\.)[“”"]?(?=\s|$)|:(?=\s[A-ZÄÖÜa-z])(?!)', t): 
        out.append((t[von:m.end()].strip(), m.end())); von = m.end()
    if t[von:].strip(): out.append((t[von:].strip(), len(t)))
    return out
def teile(de, text):
    """[gesprochener Text, Gefuehl, Pause danach, Anteil des Textes am Ende]"""
    s = saetze(text)
    k = [r for a, r in REGIE.items() if de.startswith(a)]
    plan = max(k, key=len) if False else (k[0] if k else None)
    for a in sorted(REGIE, key=len, reverse=True):
        if de.startswith(a): plan = REGIE[a]; break
    if plan is None: # Chronik: je zwei Saetze
        plan = ' ~.45 '.join(['2@.45'] * ((len(s) - 1) // 2) + ['*@.45'])
    out, i = [], 0
    for w in plan.split():
        if w[0] == '~':
            if out: out[-1][2] = float(w[1:])
            continue
        n, e = w.split('@'); n = len(s) - i if n == '*' else int(n)
        g = s[i:i + n]; i += n
        assert g, (text, plan)
        out.append([re.sub(r'[„“”"]', '', ' '.join(x[0] for x in g)), float(e), 0., g[-1][1] / len(text)])
    assert i == len(s), (text, plan, len(s))
    out[-1][3] = 1.
    return out
if __name__ == '__main__':
    import json, sys
    Z = json.load(open(sys.argv[1])); used = set()
    for z in Z:
        for a in REGIE:
            if z['de'].startswith(a): used.add(a)
        if z['who'] != 'chronik': assert any(z['de'].startswith(a) for a in REGIE), z['de']
        for l in ('de', 'en'): 
            for t in teile(z['de'], z[l]):
                if len(t[0]) > 280 or len(t[0]) < 12: print(l, len(t[0]), t[0])
    print('unbenutzt', set(REGIE) - used, 'Teile', sum(len(teile(z['de'], z[l])) for z in Z for l in ('de','en')))
