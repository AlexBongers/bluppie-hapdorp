"""Generate real ElevenLabs Music and Sound Effects for Bluppie's Hapdorp.
Reads ELEVENLABS_API_KEY from environment (or local user .env fallback) without logging it.
"""
import json
import os
import sys
import urllib.error
import urllib.request

OUT_DIR = "/home/exl999/.gemini/antigravity/scratch/bluppie-hapdorp/godot/assets/audio"
os.makedirs(OUT_DIR, exist_ok=True)


def load_api_key() -> str:
    key = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    if key:
        return key
    fallback = "/home/exl999/.gemini/antigravity/scratch/LanaGoudenKlok/.env"
    if os.path.exists(fallback):
        with open(fallback, "r", encoding="utf-8") as fh:
            for line in fh:
                line = line.strip()
                if line.startswith("ELEVENLABS_API_KEY="):
                    return line.split("=", 1)[1].strip().strip('"').strip("'")
    raise RuntimeError("ELEVENLABS_API_KEY not found")


def get_subscription(key: str) -> dict:
    req = urllib.request.Request(
        "https://api.elevenlabs.io/v1/user/subscription",
        headers={"xi-api-key": key},
    )
    with urllib.request.urlopen(req, timeout=20) as resp:
        return json.loads(resp.read().decode("utf-8"))


def post_binary(url: str, key: str, payload: dict, out_path: str, timeout: int = 180) -> int:
    data = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=data,
        method="POST",
        headers={
            "xi-api-key": key,
            "Content-Type": "application/json",
            "Accept": "audio/mpeg",
        },
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        audio_bytes = resp.read()
    with open(out_path, "wb") as fh:
        fh.write(audio_bytes)
    return len(audio_bytes)


def generate_sfx(key: str, filename: str, text: str, duration: float, loop: bool = False, influence: float = 0.45):
    out_path = os.path.join(OUT_DIR, filename)
    payload = {
        "text": text,
        "duration_seconds": duration,
        "prompt_influence": influence,
    }
    if loop:
        payload["loop"] = True
    try:
        nbytes = post_binary(
            "https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128",
            key,
            payload,
            out_path,
            timeout=90,
        )
        print(f"[SFX OK] {filename}: {nbytes // 1024} KB")
    except urllib.error.HTTPError as exc:
        body = exc.read().decode("utf-8", errors="replace")[:300]
        print(f"[SFX ERR] {filename}: HTTP {exc.code} {body}")
        # Retry without 'loop' if plan/endpoint rejects it
        if loop and exc.code in (400, 422):
            payload.pop("loop", None)
            nbytes = post_binary(
                "https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128",
                key,
                payload,
                out_path,
                timeout=90,
            )
            print(f"[SFX OK fallback] {filename}: {nbytes // 1024} KB")


def generate_music(key: str, filename: str, prompt: str, length_ms: int):
    out_path = os.path.join(OUT_DIR, filename)
    payload = {
        "prompt": prompt,
        "music_length_ms": length_ms,
        "force_instrumental": True,
    }
    try:
        nbytes = post_binary(
            "https://api.elevenlabs.io/v1/music?output_format=mp3_44100_128",
            key,
            payload,
            out_path,
            timeout=240,
        )
        print(f"[MUSIC OK] {filename}: {nbytes // 1024} KB")
    except urllib.error.HTTPError as exc:
        body = exc.read().decode("utf-8", errors="replace")[:400]
        print(f"[MUSIC ERR] {filename}: HTTP {exc.code} {body}")


def main():
    key = load_api_key()
    before = get_subscription(key)
    print(f"Credits before: {before.get('character_count')} / {before.get('character_limit')}")

    sfx_specs = [
        ("inhale_loop.mp3", "Playful cartoon magical vacuum suction wind vortex rushing inward, swirling airy whoosh for a cute video game character inhaling objects", 3.0, True),
        ("gulp.mp3", "Cute juicy cartoon bubble pop and happy swallow gulp sound effect for a cheerful Nintendo video game item pickup", 0.7, False),
        ("gulp_big.mp3", "Big comical cartoon chomp and bouncy giant swallow gulp followed by a bright sparkling magic chime", 1.2, False),
        ("jump.mp3", "Cute playful bouncy cartoon boing spring jump sound effect for a small round video game hero", 0.6, False),
        ("flutter.mp3", "Soft adorable airy cartoon puff flutter sound effect of a chubby cute character floating upward in air", 0.5, False),
        ("spit.mp3", "Punchy playful cartoon pop whoosh star projectile spit launch sound effect in a colorful video game", 0.7, False),
        ("tier_up.mp3", "Joyful bright Nintendo style video game level up power up fanfare with sparkling glockenspiel chimes and triumphant major chord", 2.0, False),
        ("victory.mp3", "Celebratory upbeat storybook video game stage clear victory fanfare with cheerful brass, marimba, bells and sparkling finale", 3.2, False),
        ("hole_fall.mp3", "Funny classic cartoon descending slide whistle falling down a deep pit ending with a bouncy magical echo plop", 1.5, False),
        ("hole_launch.mp3", "Hilarious springy cartoon cannon boing whoosh launching a cute character high into the sky", 1.1, False),
        ("ui_click.mp3", "Crisp cozy cute wooden bubble pop UI menu button click sound effect for a cheerful video game", 0.5, False),
        ("critter_hop.mp3", "Cute comical surprised little cartoon squeak hop sound effect of a tiny cheerful farm animal", 0.6, False),
    ]

    for fname, prompt, dur, loop in sfx_specs:
        generate_sfx(key, fname, prompt, dur, loop=loop)

    # Generate 2 rich ElevenLabs instrumental music tracks!
    generate_music(
        key,
        "village_music.mp3",
        "Cheerful sunny Nintendo Kirby storybook 3D village adventure video game background music, playful marimba, bright wooden flute melody, bouncy pizzicato bass, light acoustic guitar, joyful glockenspiel sparkles, upbeat cozy whimsical loopable town theme, no vocals",
        38000,
    )
    generate_music(
        key,
        "menu_music.mp3",
        "Warm whimsical sunny storybook video game title screen theme, gentle music box, bright harp, playful flute melody, cozy cheerful bouncy rhythm like a Nintendo family adventure game, inviting and happy, no vocals",
        24000,
    )

    after = get_subscription(key)
    print(f"Credits after: {after.get('character_count')} / {after.get('character_limit')}")


if __name__ == "__main__":
    main()
