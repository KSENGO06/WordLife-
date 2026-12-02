#!/usr/bin/env python3
"""
Generate the BRITISH-accent ElevenLabs audio for the LifeWord "Travel &
Transport" category (20 words + 40 sentences = 60 mp3 files),
matching the existing _uk.mp3 convention used for other categories.

Usage:
    export ELEVENLABS_API_KEY="sk_..."
    python3 generate_travel_audio_uk.py

Optional:
    python3 generate_travel_audio_uk.py --project-root /path/to/LifeWord --api-key sk_...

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
OUTPUT_FORMAT = "mp3_44100_64"

WORDS = [
    ("airport", "airport"),
    ("ticket", "ticket"),
    ("suitcase", "suitcase"),
    ("hotel", "hotel"),
    ("train", "train"),
    ("airplane", "airplane"),
    ("bus", "bus"),
    ("taxi", "taxi"),
    ("passport", "passport"),
    ("tour-guide", "tour guide"),
    ("reservation", "reservation"),
    ("gate", "gate"),
    ("ferry", "ferry"),
    ("cruise", "cruise"),
    ("backpack", "backpack"),
    ("compass", "compass"),
    ("border", "border"),
    ("hostel", "hostel"),
    ("adventure", "adventure"),
    ("flight-reschedule", "flight reschedule"),
]

SENTENCES = [
    ("s1_airport", "We arrived at the airport two hours before the flight."),
    ("s2_airport", "She works as a security guard at the airport."),
    ("s1_ticket", "He bought a ticket for the morning train."),
    ("s2_ticket", "She lost her ticket right before boarding."),
    ("s1_suitcase", "I packed my suitcase the night before the trip."),
    ("s2_suitcase", "His suitcase was too heavy at check-in."),
    ("s1_hotel", "We stayed at a small hotel near the beach."),
    ("s2_hotel", "The hotel offers free breakfast every morning."),
    ("s1_train", "The train leaves from platform three."),
    ("s2_train", "She fell asleep on the train and missed her stop."),
    ("s1_airplane", "The airplane landed safely despite the storm."),
    ("s2_airplane", "He was nervous during his first airplane flight."),
    ("s1_bus", "We took a bus to the city center."),
    ("s2_bus", "The bus was late because of traffic."),
    ("s1_taxi", "She called a taxi to the airport."),
    ("s2_taxi", "The taxi driver knew a shortcut through the old town."),
    ("s1_passport", "Don't forget to bring your passport to the airport."),
    ("s2_passport", "He renewed his passport before the trip."),
    ("s1_tour-guide", "Our tour guide showed us the oldest castle in the city."),
    ("s2_tour-guide", "The tour guide spoke three languages fluently."),
    ("s1_reservation", "She made a reservation at a restaurant near the hotel."),
    ("s2_reservation", "We canceled our reservation because of the delay."),
    ("s1_gate", "Passengers were asked to go to gate twelve."),
    ("s2_gate", "The gate closed five minutes before departure."),
    ("s1_ferry", "The ferry crosses the river every thirty minutes."),
    ("s2_ferry", "They took a ferry to the small island."),
    ("s1_cruise", "They went on a cruise around the Mediterranean."),
    ("s2_cruise", "The cruise included stops in three countries."),
    ("s1_backpack", "He packed his backpack with snacks and water."),
    ("s2_backpack", "Her backpack was full of souvenirs by the end of the trip."),
    ("s1_compass", "He used a compass to find the right direction."),
    ("s2_compass", "The old compass still worked perfectly."),
    ("s1_border", "They crossed the border early in the morning."),
    ("s2_border", "Guards checked every passport at the border."),
    ("s1_hostel", "We stayed at a cheap hostel near the station."),
    ("s2_hostel", "The hostel had a shared kitchen for all guests."),
    ("s1_adventure", "Climbing the mountain was the biggest adventure of their trip."),
    ("s2_adventure", "She wanted more adventure not just sightseeing."),
    ("s1_flight-reschedule", "The airline announced a flight reschedule due to bad weather."),
    ("s2_flight-reschedule", "She got a message about the flight reschedule just before leaving home."),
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
