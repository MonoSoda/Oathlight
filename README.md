<p align="center"><img src="docs/page/hero.webp" width="100%" align="top" alt="Oathlight. Nine fires. A broken oath. Your army. Real-time tactics for Android and Windows, in English and German."><a href="download/Oathlight_0.32.apk"><img src="docs/page/android.webp" width="33.33%" align="top" alt="Get it for Android"></a><a href="download/Oathlight_0.32_Windows.zip"><img src="docs/page/windows.webp" width="33.33%" align="top" alt="Get it for Windows"></a><a href="docs/devlog/README.md"><img src="docs/page/diary.webp" width="33.33%" align="top" alt="Read the dev diary"></a><img src="docs/page/story.webp" width="100%" align="top" alt="The oath is broken. For two hundred years an oath held the peoples together, and nine fires protected the land. Then they went out in a single night, and out of the darkness came the horde. As Captain Tarin Wehrfeld you lead humans, elves, dwarves and beastfolk from beacon to beacon and light the fires again. You build no cities and chop no wood. What counts is terrain, hiding places and the right squad in the right spot."><img src="docs/page/pictures.webp" width="100%" align="top" alt="Pictures from the game: villages, Oathwatch castle, Brookfold, Hoarfrost Hill, the prologue and the campaign map."><img src="docs/page/features.webp" width="100%" align="top" alt="What is in it: a complete campaign with a prologue and nine chapters, four generals of the horde, a five-minute tutorial, wave mode, troop choice before each chapter, twelve kinds of troops with their own formations, living landscapes, pioneers who build towers, siege engines and bridges, an orchestral score with 8-bit tunes as an option, four graphics levels, three save slots."><img src="docs/page/play.webp" width="100%" align="top" alt="How it plays: take villages, protect Tarin, use high ground, hide in forests, find secret paths, heal and revive, sprint with a double tap."><img src="docs/page/controls.webp" width="100%" align="top" alt="Controls. Phone and tablet: tap to pick a squad and give a target, swipe to move the map, two fingers to zoom, pause button or back gesture. PC: left click, drag or WASD or arrow keys, mouse wheel, Esc, F11 for full screen."><img src="docs/page/install.webp" width="100%" align="top" alt="Install. Android: tap Get it for Android, then Download raw file, open the file and allow installing from this source. New versions go right over the old one. Windows: download and unzip, start Oathlight.exe. If Windows warns you, choose More info, then Run anyway. New and not yet tried on a real PC."><img src="docs/page/end.webp" width="100%" align="top" alt="Light the fires."></p>

Current version: **0.32** · [Android APK](download/Oathlight_0.32.apk) · [Windows ZIP](download/Oathlight_0.32_Windows.zip) · [Dev diary](docs/devlog/README.md) · [Meet the troops](docs/devlog/TROOPS.md)

<details>
<summary><b>For developers: open the project yourself</b></summary>

| Folder | What is inside |
|---|---|
| `oathlight/` | The game, made with Godot 4.8 |
| `download/` | Ready-made builds for Android and Windows |
| `docs/` | Dev diary, troop sheets, and working notes in German |
| `entwurf/` | Drafts for the logo, title screen, menus, prologue, figures and these pages |

1. Get Godot 4.8 (standard version) from https://godotengine.org and start it.
2. Choose **Import** and open `oathlight/project.godot`.
3. Press **F5**.

Self-test: `godot --path oathlight -- --test <existing folder for screenshots>`. Add `--bot` to let a simple test player play, `--level 0` to `4` to pick the mission, `--waves --level 3` for wave mode, `--neu` for menus, formations, healers and pioneers, `--dorf` for flag towers and scouts, `--erzaehlt` for the camera flights, `--karte` for paths and ramps, `--speichern` for save games.

These pages are built with `entwurf/github/seiten.py`.

</details>

The font Jersey 15 is licensed under the SIL Open Font License (`oathlight/fonts/OFL.txt`). The music was composed for this game and played with the MuseScore_General SoundFont by S. Christian Collins (MIT License), which builds on FluidR3 by Frank Wen and the mono version by Michael Cowgill. The signing key is left out of this repository on purpose.
