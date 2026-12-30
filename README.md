# Bluppie's Hapdorp

Een vrolijk, strak en tekstarm 3D Kirby-avontuur gemaakt met **Blender 5.3**, **Godot 4.7.2** en **ElevenLabs-audio** — klaar voor zowel desktop (Xbox-controller/toetsenbord) als **Samsung Galaxy Tab A9+** (Android APK met multi-touch besturing én Bluetooth-controller).

## Android APK installeren op Samsung Galaxy Tab A9+

Het ondertekende installatiebestand staat klaar op:

- `dist/BluppiesHapdorp.apk` (`arm64-v8a` + `armeabi-v7a`, APK Signature v2/v3 geverifieerd, Mobile Vulkan-renderer voor Snapdragon 695 / Adreno 619).

### Overzetten & installeren
1. Zet `dist/BluppiesHapdorp.apk` over naar de Samsung tablet (via USB-kabel in `Download`, Google Drive of Quick Share).
2. Open op de tablet de app **Mijn bestanden** -> **Downloads** en tik op `BluppiesHapdorp.apk`.
3. Sta eenmalig *Installeren van onbekende apps* toe voor Mijn bestanden en tik op **Installeren**.
4. Open **Bluppie's Hapdorp** (met het vrolijke blauwe Bluppie-icoon)!

### Opnieuw bouwen vanuit Godot (CLI)
```bash
cd godot
godot --headless --export-debug "Android (Samsung Tablet)" ../dist/BluppiesHapdorp.apk
```

## Spelen op desktop

```bash
godot --path godot
```

## Prestaties op de tablet

Laat **Extra glans** uit voor de snelste mobiele stand. De 3D-resolutie blijft op 65% per as. De game gebruikt eerder eenvoudigere modellen op afstand en laat de dynamische zonneschaduwen weg. De schaduwen onder Bluppie en de vijanden blijven zichtbaar. Met **Extra glans** aan krijg je weer zonneschaduwen, meer detail en 80% resolutie.

In het pauzemenu zie je op mobiel de gemiddelde FPS en de meetduur sinds de start of de laatste keer **Verder**. Na terugkeer uit de achtergrond begint een nieuwe meting. De game heeft een limiet van 60 FPS. Vergelijk versies door dezelfde wereld eerst op te warmen, te pauzeren en daarna telkens een minuut dezelfde route te spelen. Wissel de volgorde af en houd **Extra glans** in beide versies uit.

### Lokale vergelijking

Godot 4.7.2, Linux, Intel Iris Xe, Vulkan Mobile. Vergelijking met `95696eb` bij een renderdoel van 1920×1200 en 65% 3D-schaal. Elke cel toont de mediaan van vier runs per versie, van origineel naar geoptimaliseerd. De p95 is de tijd waarbinnen 95% van de frames klaar was. Dit zijn lokale metingen; de FPS op de Galaxy Tab A9+ moet op het apparaat worden gemeten.

| Wereld | Gem. frametijd (ms) | p95 (ms) | GPU-tijd (ms) | Tekenopdrachten per frame |
| --- | ---: | ---: | ---: | ---: |
| Zonnig Hapdorp | 5,17 → 4,62 | 9,24 → 6,03 | 1,87 → 1,58 | 115,9 → 83,6 |
| Snoepjeskermis | 5,22 → 4,57 | 9,42 → 6,66 | 1,93 → 1,55 | 112,3 → 85,0 |
| Tropisch Zonnestrand | 5,40 → 4,86 | 9,33 → 6,65 | 1,87 → 1,55 | 104,4 → 79,8 |

### Benchmark herhalen onder Linux

Voer dit uit vanuit de hoofdmap van de repo, met een grafische sessie. De test schrijft spelinstellingen in een tijdelijke map. Gebruik voor beide versies hetzelfde `tools/bench_mobile.gd` en wijzig `project` om een andere kopie te meten.

```bash
(
  set -e
  project="$PWD/godot"
  tmp=$(mktemp -d /tmp/bluppie.XXXXXXXX)
  export XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache"
  godot --headless --path "$project" --import
  for world in 0 1 2; do
    godot --path "$project" --rendering-method mobile --audio-driver Dummy \
      --disable-vsync --fixed-fps 60 --script "$PWD/tools/bench_mobile.gd" \
      -- --simulate-mobile --world "$world"
  done
)
```

De test gebruikt 120 opwarmframes en 600 meetframes met lopen, opzuigen, draaien en springen. `--fixed-fps 60` houdt de simulatiestap gelijk; de benchmark meet de werkelijke verstreken tijd zonder FPS-limiet. Controleer ook `eaten` en `remaining`: bij deze vergelijking waren die in alle runs respectievelijk 7/107, 6/90 en 6/98 voor wereld 0, 1 en 2. Voeg `--quality` achter het wereldnummer toe om **Extra glans** te testen.

## Kenmerken
- **3 unieke 3D-werelden**: *Zonnig Hapdorp* (grachten & molenheuvel), *Snoepjeskermis* (taartplateau & aardbeienmilkshake-meer) en *Tropisch Zonnestrand* (zandeiland, piratenbaai & vuurtorenklif).
- **4 kiesbare Bluppie-kleuren** direct op het startscherm (blauw, roze, geel, mintgroen).
- **3 verborgen Gouden Geheime Sterren per wereld**, plus **opgeslagen sterren en highscores** per wereld.
- **Twee speelstanden**: *Alles opeten* en *2:00 Feest!* (2-minuten tijdrit).
- **Echte Kirby-krachten op `X`**: kaarsrechte gouden sterschoten, 3D Vlammen-Adem, 3D IJs-Adem (bevriest vijanden in schopbare ijsblokken) en 3D Bliksem-Koepel; tik op het kracht-balkje rechtsboven om een kroon weer af te zetten.
- **Schoon, tekstarm scherm**: geen pop-ups of tekstbalken tijdens het spelen, enkel score, hartjes, sterren en een gouden 3D-kompaspijl rond Bluppie's voeten voor de laatste doelen.
