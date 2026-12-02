#!/usr/bin/env python3
"""
Generate the BRITISH-accent ElevenLabs audio for the LifeWord "Daily Routine"
category (20 words + 40 sentences = 60 mp3 files), matching the existing
_uk.mp3 convention used for other categories.

Usage:
    export ELEVENLABS_API_KEY="sk_..."
    python3 generate_daily_routine_audio_uk.py

Optional:
    python3 generate_daily_routine_audio_uk.py --project-root /path/to/LifeWord --api-key sk_...

Output (matching the existing flat British-audio folders):
    <project-root>/LifeWord/Resources/Audio/words_british_audio/<id>_uk.mp3
    <project-root>/LifeWord/Resources/Audio/sentences_british_audio 2/<id>_uk.mp3

No content.json changes are needed -- AccentManager appends "_uk" to the base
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

VOICE_ID = "JBFqnCBsd6RMkjVDRZzb"
MODEL_ID = "eleven_multilingual_v2"
OUTPUT_FORMAT = "mp3_44100_128"

WORDS = [
    ("wake-up", "wake up"),
    ("get-up", "get up"),
    ("brush-your-teeth", "brush your teeth"),
    ("wash-your-face", "wash your face"),
    ("take-a-shower", "take a shower"),
    ("get-dressed", "get dressed"),
    ("make-bed-morning", "make the bed"),
    ("have-breakfast", "have breakfast"),
    ("comb-your-hair", "comb your hair"),
    ("pack-a-bag", "pack a bag"),
    ("leave-the-house", "leave the house"),
    ("go-to-work", "go to work"),
    ("have-lunch", "have lunch"),
    ("take-a-break", "take a break"),
    ("come-home", "come home"),
    ("do-homework", "do homework"),
    ("cook-dinner", "cook dinner"),
    ("have-dinner", "have dinner"),
    ("watch-tv", "watch TV"),
    ("go-to-bed", "go to bed"),
]

SENTENCES = [
    ("s1_wake-up", "I wake up at seven."),
    ("s2_wake-up", "She wakes up early every morning."),
    ("s1_get-up", "I get up and stretch."),
    ("s2_get-up", "He gets up slowly on weekends."),
    ("s1_brush-your-teeth", "I brush my teeth every day."),
    ("s2_brush-your-teeth", "Don't forget to brush your teeth before bed."),
    ("s1_wash-your-face", "I wash my face with cold water."),
    ("s2_wash-your-face", "She washes her face every morning and evening."),
    ("s1_take-a-shower", "I take a shower in the morning."),
    ("s2_take-a-shower", "He takes a quick shower before work."),
    ("s1_get-dressed", "I get dressed after breakfast."),
    ("s2_get-dressed", "The kids get dressed for school by themselves."),
    ("s1_make-bed-morning", "I make the bed every morning."),
    ("s2_make-bed-morning", "She always makes the bed before leaving home."),
    ("s1_have-breakfast", "We have breakfast at eight."),
    ("s2_have-breakfast", "I usually have breakfast with my family."),
    ("s1_comb-your-hair", "I comb my hair after the shower."),
    ("s2_comb-your-hair", "She combs her hair in front of the mirror."),
    ("s1_pack-a-bag", "I pack my bag for work."),
    ("s2_pack-a-bag", "He packs his bag the night before."),
    ("s1_leave-the-house", "I leave the house at eight."),
    ("s2_leave-the-house", "We leave the house early to avoid traffic."),
    ("s1_go-to-work", "I go to work by bus."),
    ("s2_go-to-work", "She goes to work every weekday."),
    ("s1_have-lunch", "We have lunch at noon."),
    ("s2_have-lunch", "I have lunch with my colleagues."),
    ("s1_take-a-break", "I take a break at work."),
    ("s2_take-a-break", "She takes a short break every two hours."),
    ("s1_come-home", "I come home at six."),
    ("s2_come-home", "He comes home late on Fridays."),
    ("s1_do-homework", "I do my homework after school."),
    ("s2_do-homework", "The children do their homework together."),
    ("s1_cook-dinner", "I cook dinner every evening."),
    ("s2_cook-dinner", "My mom cooks dinner for the whole family."),
    ("s1_have-dinner", "We have dinner at seven."),
    ("s2_have-dinner", "They have dinner together every Sunday."),
    ("s1_watch-tv", "I watch TV after dinner."),
    ("s2_watch-tv", "He watches TV for an hour before bed."),
    ("s1_go-to-bed", "I go to bed at eleven."),
    ("s2_go-to-bed", "She goes to bed early on weekdays."),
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
