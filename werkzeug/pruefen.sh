#!/bin/bash
# pruefen.sh alles                     : alle Gruppen, vier zugleich, etwa 12 Minuten. Nur Fehler werden gezeigt
# pruefen.sh 'esse g --esse --level 6'  : einzelne Pruefungen, "Name g|h Argumente" (g mit Bild, h ohne)
# Protokolle in $S/alle, Bilder in $S/bilder. Waehrenddessen nichts unter oathlight/ aendern.
. "$(dirname "$0")/umgebung.sh"
one(){ n=$1; k=$2; shift 2; export XDG_CACHE_HOME=$S/ca$n XDG_DATA_HOME=$S/da$n
 if [ $k = h ]; then timeout 400 $G --headless --path oathlight -- --test $S/bilder "$@"; else timeout 1500 xvfb-run -a -s "-screen 0 1280x960x24" $G --path oathlight --rendering-driver opengl3 --audio-driver Dummy -- --test $S/bilder "$@"; fi > $S/alle/$n.txt 2>&1; echo "Ende $?" >> $S/alle/$n.txt; }
export -f one
ALLE='
aussehen g --aussehen --level 0
auto3 h --automodus --level 3
auto5 h --automodus --level 5
auto8 h --automodus --level 8
a2 h --posten --allein --level 2
bauen g --bauen --level 0
d0 g --dorf --level 0
d1 h --dorf --level 1
d4 h --dorf --level 4
d5 h --dorf --level 5
d6 h --dorf --level 6
d8 h --dorf --level 8
d9 h --dorf --level 9
d10 h --dorf --level 10
esse g --esse --level 6
f0 g --erzaehlt --level 0
f1 g --erzaehlt --level 1
f2 g --erzaehlt --level 2
f3 g --erzaehlt --level 3
f4 g --erzaehlt --level 4 --ende
f5 g --erzaehlt --level 5
f6 g --erzaehlt --level 6
f8 g --erzaehlt --level 8
f9 g --erzaehlt --level 9
f10 g --erzaehlt --level 10
jagd g --jagd --level 5
k0 h --karte --level 0
k1 h --karte --level 1
k2 h --karte --level 2
k3 h --karte --level 3
k4 h --karte --level 4
k5 h --karte --level 5
k6 h --karte --level 6
k7 h --karte --level 7
k8 h --karte --level 8
k9 h --karte --level 9
k10 h --karte --level 10
moor g --moor --level 9
moorrau h --moor --rauna --level 9
feste g --feste --level 10
festeallein h --feste --allein --level 10
laden g --laden --level 0
ladenh h --laden --level 0
neu g --neu
p0 h --posten --level 0
p2 h --posten --level 2
rules g --rules
salz g --salz --level 8
salzheim g --salz --heimkehr --level 8
speich0 h --speichern --level 0
speich3 h --speichern --level 3
speich5 h --speichern --level 5
speich6 h --speichern --level 6
speich8 h --speichern --level 8
speich9 h --speichern --level 9
speich10 h --speichern --level 10
switch h --switch
uebfrueh g --uebung --frueh --level 7
uebspaet g --uebung --spaet --level 7
wellen g --waves --level 3
hof g --hof --level 3
ziele g --ziele --level 0
touch g --touch
dark g --dark
wetter1 g --weather --level 1
wetter2 g --weather --level 2
zaun g --zaun --level 11
roll g --rollturm --level 11
erwecker g --erwecker --level 11
kroeten g --kroeten --level 11
speich11 h --speichern --level 11
k12 h --karte --level 12
d12 h --dorf --level 12
f12 g --erzaehlt --level 12
speich12 h --speichern --level 12
tal g --tal --level 12
sturm h --sturm --level 12
rettung g --rettung --level 12
spar g --spar --level 12
auto12 h --automodus --level 12
'
L=$ALLE; [ "$1" = alles ] || L=$(printf '%s\n' "$@")
L=$(echo "$L" | sed '/^$/d')
echo "$L" | while read n _; do rm -f "$S/alle/$n.txt"; done
echo "$L" | xargs -P 4 -I{} bash -c 'one {}'
echo "$L" | while read n _; do
	bad=$(grep -E -A3 'TEST FEHL|SCRIPT ERR|SHADER ERR' "$S/alle/$n.txt" | cut -c1-200 | head -20)
	echo "== $n $(grep -c 'TEST OK' "$S/alle/$n.txt") $(tail -1 "$S/alle/$n.txt")"; [ -z "$bad" ] || echo "$bad"
done
