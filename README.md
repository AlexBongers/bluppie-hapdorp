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

## Kenmerken
- **3 unieke 3D-werelden**: *Zonnig Hapdorp* (grachten & molenheuvel), *Snoepjeskermis* (taartplateau & aardbeienmilkshake-meer) en *Tropisch Zonnestrand* (zandeiland, piratenbaai & vuurtorenklif).
- **4 kiesbare Bluppie-kleuren** direct op het startscherm (blauw, roze, geel, mintgroen).
- **3 verborgen Gouden Geheime Sterren per wereld**, plus **opgeslagen sterren en highscores** per wereld.
- **Twee speelstanden**: *Alles opeten* en *2:00 Feest!* (2-minuten tijdrit).
- **Echte Kirby-krachten op `X`**: kaarsrechte gouden sterschoten, 3D Vlammen-Adem, 3D IJs-Adem (bevriest vijanden in schopbare ijsblokken) en 3D Bliksem-Koepel; tik op het kracht-balkje rechtsboven om een kroon weer af te zetten.
- **Schoon, tekstarm scherm**: geen pop-ups of tekstbalken tijdens het spelen, enkel score, hartjes, sterren en een gouden 3D-kompaspijl rond Bluppie's voeten voor de laatste doelen.
