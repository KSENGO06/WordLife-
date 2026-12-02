#!/usr/bin/env python3
"""
Generate the BRITISH-accent ElevenLabs audio for the LifeWord "Everyday
Problems & Mishaps" category (20 words + 40 sentences = 60 mp3 files),
matching the existing _uk.mp3 convention used for other categories.

Usage:
    export ELEVENLABS_API_KEY="sk_..."
    python3 generate_everyday_problems_audio_uk.py

Optional:
    python3 generate_everyday_problems_audio_uk.py --project-root /path/to/LifeWord --api-key sk_...

Output (matching the existing flat British-audio folders):
    <project-root>/LifeWord/Resources/Audio/words_british_audio/<id>_uk.mp3
    <project-root>/LifeWord/Resources/Audio/sentences_british_audio 2/<id>_uk.mp3

No content.json changes are needed — AccentManager appends "_uk" to the base
audioAsset name at runtime and falls back to the American file if the UK one
is missing, so this script only has to drop the files in the right folders.

Re-running the script skips any file that already exists.
"""
import os
import sys
import time
import argparse

try:
    import requests
except ImportError:
    sys.exit("Missing dependency. Install it with:  pip3 install requests")

VOICE_ID = "JBFqnCBsd6RMkjVDRZzb"  # British voice
MODEL_ID = "eleven_multilingual_v2"
OUTPUT_FORMAT = "mp3_44100_128"

WORDS = [
    ("lock-yourself-out", "lock yourself out"),
    ("lose-your-keys", "lose your keys"),
    ("miss-the-bus", "miss the bus"),
    ("get-stuck-in-traffic", "get stuck in traffic"),
    ("spill-coffee", "spill coffee"),
    ("break-a-glass", "break a glass"),
    ("run-out-of-battery", "run out of battery"),
    ("forget-your-password", "forget your password"),
    ("get-a-flat-tire", "get a flat tire"),
    ("drop-your-phone", "drop your phone"),
    ("be-late-for-work", "be late for work"),
    ("catch-a-cold", "catch a cold"),
    ("lose-your-wallet", "lose your wallet"),
    ("trip-and-fall", "trip and fall"),
    ("burn-the-dinner", "burn the dinner"),
    ("get-a-parking-ticket", "get a parking ticket"),
    ("have-a-headache", "have a headache"),
    ("run-out-of-milk", "run out of milk"),
    ("miss-a-call", "miss a call"),
    ("get-soaked-in-the-rain", "get soaked in the rain"),
]

SENTENCES = [
    ("s1_miss-the-bus", "I missed the bus and had to walk to work."),
    ("s2_miss-the-bus", "She missed the bus and had to wait twenty minutes for the next one."),
    ("s1_lose-your-keys", "I lost my keys and couldn't open the front door."),
    ("s2_lose-your-keys", "He always loses his keys in his coat pocket."),
    ("s1_forget-your-password", "I forgot my password and had to reset it."),
    ("s2_forget-your-password", "She forgot her password again and had to call IT support."),
    ("s1_spill-coffee", "I spilled coffee on my laptop keyboard and it stopped working."),
    ("s2_spill-coffee", "He spilled coffee on his white shirt before the meeting."),
    ("s1_get-stuck-in-traffic", "I got stuck in traffic for an hour this morning."),
    ("s2_get-stuck-in-traffic", "He got stuck in traffic and missed his flight."),
    ("s1_catch-a-cold", "I caught a cold after walking in the rain without a coat."),
    ("s2_catch-a-cold", "She catches a cold every winter because she doesn't like wearing a coat."),
    ("s1_get-a-flat-tire", "I got a flat tire on the way to work and had to put on the spare."),
    ("s2_get-a-flat-tire", "He got a flat tire and had to change it on the highway."),
    ("s1_lock-yourself-out", "I locked myself out of my apartment this morning and had to wait for a neighbor."),
    ("s2_lock-yourself-out", "He locked himself out of the house and had to call a locksmith."),
    ("s1_trip-and-fall", "I tripped and fell on the icy sidewalk."),
    ("s2_trip-and-fall", "She tripped and fell over a toy in the living room."),
    ("s1_run-out-of-battery", "My phone ran out of battery during the call."),
    ("s2_run-out-of-battery", "I ran out of battery and couldn't call a taxi."),
    ("s1_get-a-parking-ticket", "I got a parking ticket because I forgot to pay for parking."),
    ("s2_get-a-parking-ticket", "He got a parking ticket for leaving his car in the wrong spot."),
    ("s1_get-soaked-in-the-rain", "I got soaked in the rain without an umbrella."),
    ("s2_get-soaked-in-the-rain", "We got soaked in the rain walking home from school."),
    ("s1_drop-your-phone", "I dropped my phone, but it didn't break."),
    ("s2_drop-your-phone", "He drops his phone every time he takes it out of his pocket."),
    ("s1_break-a-glass", "I broke a glass while washing the dishes."),
    ("s2_break-a-glass", "He broke a glass and swept up the pieces carefully."),
    ("s1_be-late-for-work", "I was late for work because I missed my alarm."),
    ("s2_be-late-for-work", "She was late for work and had to apologize to her boss."),
    ("s1_lose-your-wallet", "I lost my wallet and had to cancel my cards."),
    ("s2_lose-your-wallet", "He lost his wallet on the train and never found it again."),
    ("s1_burn-the-dinner", "I burned the dinner and had to order pizza instead."),
    ("s2_burn-the-dinner", "She burned the dinner because she was talking on the phone."),
    ("s1_have-a-headache", "I have a headache after staring at my screen all day."),
    ("s2_have-a-headache", "He had a headache and went to bed early."),
    ("s1_run-out-of-milk", "I ran out of milk and had to drink my coffee black."),
    ("s2_run-out-of-milk", "She ran out of milk and went to the store before breakfast."),
    ("s1_miss-a-call", "I missed a call from my mom and called her back later."),
    ("s2_miss-a-call", "He missed an important call while he was in the shower."),
]


def synthesize(text, api_key):
    url = f"https://api.elevenlabs.io/v1/text-to-speech/{VOICE_ID}"
    params = {"output_format": OUTPUT_FORMAT}
    headers = {
        "xi-api-key": api_key,
        "Content-Type": "application/json",
        "Accept": "audio/mpeg",
    }
    payload = {
        "text": text,
        "model_id": MODEL_ID,
        "voice_settings": {
            "stability": 0.5,
            "similarity_boost": 0.75,
            "style": 0.0,
            "use_speaker_boost": True,
        },
    }
    resp = requests.post(url, params=params, json=payload, headers=headers, timeout=60)
    resp.raise_for_status()
    return resp.content


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--project-root",
        default=os.path.expanduser("~/Desktop/LifeWord"),
        help="Path to the LifeWord repo root (default: ~/Desktop/LifeWord)",
    )
    parser.add_argument(
        "--api-key",
        default=os.environ.get("ELEVENLABS_API_KEY"),
        help="ElevenLabs API key (default: $ELEVENLABS_API_KEY)",
    )
    args = parser.parse_args()

    if not args.api_key:
        sys.exit("Set ELEVENLABS_API_KEY env var or pass --api-key sk_...")

    words_dir = os.path.join(args.project_root, "LifeWord", "Resources", "Audio", "words_british_audio")
    sentences_dir = os.path.join(args.project_root, "LifeWord", "Resources", "Audio", "sentences_british_audio 2")
    os.makedirs(words_dir, exist_ok=True)
    os.makedirs(sentences_dir, exist_ok=True)

    items = [(wid, text, words_dir) for wid, text in WORDS] + \
            [(sid, text, sentences_dir) for sid, text in SENTENCES]
    total = len(items)

    for i, (file_id, text, out_dir) in enumerate(items, 1):
        out_path = os.path.join(out_dir, f"{file_id}_uk.mp3")
        if os.path.exists(out_path):
            print(f"[{i}/{total}] skip (already exists): {file_id}_uk.mp3")
            continue
        print(f"[{i}/{total}] generating {file_id}_uk.mp3  <-  \"{text}\"")
        try:
            audio = synthesize(text, args.api_key)
        except requests.HTTPError as e:
            print(f"  ERROR: {e}  (response: {e.response.text[:300]})")
            continue
        with open(out_path, "wb") as f:
            f.write(audio)
        time.sleep(0.3)

    print(f"\nDone. Files written to:\n{words_dir}\n{sentences_dir}")


if __name__ == "__main__":
    main()
