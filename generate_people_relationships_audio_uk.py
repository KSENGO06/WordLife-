#!/usr/bin/env python3
"""
Generate the BRITISH-accent ElevenLabs audio for the LifeWord "People &
Relationships" category (20 words + 40 sentences = 60 mp3 files), matching
the existing _uk.mp3 convention used for other categories.

Usage:
    export ELEVENLABS_API_KEY="sk_..."
    python3 generate_people_relationships_audio_uk.py

Optional:
    python3 generate_people_relationships_audio_uk.py --project-root /path/to/LifeWord --api-key sk_...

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
    ("nephew", "nephew"),
    ("niece", "niece"),
    ("stepbrother", "stepbrother"),
    ("stepsister", "stepsister"),
    ("newlywed", "newlywed"),
    ("ex-husband-ex-wife", "ex-husband / ex-wife"),
    ("close-friend", "close friend"),
    ("childhood-friend", "childhood friend"),
    ("soulmate", "soulmate"),
    ("roommate", "roommate"),
    ("acquaintance", "acquaintance"),
    ("partner", "partner"),
    ("spouse", "spouse"),
    ("godparent", "godparent"),
    ("orphan", "orphan"),
    ("grandparents", "grandparents"),
    ("aunt", "aunt"),
    ("uncle", "uncle"),
    ("cousin", "cousin"),
    ("neighbor", "neighbor"),
]

SENTENCES = [
    ("s1_nephew", "My nephew is turning ten next week."),
    ("s2_nephew", "She bought her nephew a bicycle for his birthday."),
    ("s1_niece", "My niece just started kindergarten."),
    ("s2_niece", "He takes his niece to the park every Saturday."),
    ("s1_stepbrother", "My stepbrother moved in with us after the wedding."),
    ("s2_stepbrother", "She gets along well with her stepbrother."),
    ("s1_stepsister", "My stepsister and I share a room now."),
    ("s2_stepsister", "He introduced his stepsister to his friends at the party."),
    ("s1_newlywed", "The newlyweds spent their honeymoon in Italy."),
    ("s2_newlywed", "As newlyweds, they are still looking for an apartment."),
    ("s1_ex-husband-ex-wife", "She still talks to her ex-husband about their kids."),
    ("s2_ex-husband-ex-wife", "His ex-wife remarried last year."),
    ("s1_close-friend", "She told her close friend about the job offer first."),
    ("s2_close-friend", "A close friend helped him move into his new apartment."),
    ("s1_childhood-friend", "I ran into my childhood friend at the grocery store."),
    ("s2_childhood-friend", "He still keeps in touch with his childhood friend from school."),
    ("s1_soulmate", "She believes she finally found her soulmate."),
    ("s2_soulmate", "They call each other soulmates because they think so much alike."),
    ("s1_roommate", "My roommate always forgets to do the dishes."),
    ("s2_roommate", "She found a new roommate through a university group."),
    ("s1_acquaintance", "He's just an acquaintance, not a close friend."),
    ("s2_acquaintance", "She met him once, so he's only an acquaintance."),
    ("s1_partner", "She introduced her partner to her parents last weekend."),
    ("s2_partner", "His partner works as a nurse at the local hospital."),
    ("s1_spouse", "Each employee can add a spouse to the insurance plan."),
    ("s2_spouse", "The form asks for the name of your spouse."),
    ("s1_godparent", "She asked her best friend to be the baby's godparent."),
    ("s2_godparent", "His godparent gave him a watch for his christening."),
    ("s1_orphan", "The orphan was adopted by a kind family."),
    ("s2_orphan", "She volunteers at a shelter for orphans every weekend."),
    ("s1_grandparents", "We visit our grandparents every summer."),
    ("s2_grandparents", "My grandparents live in a small village."),
    ("s1_aunt", "My aunt sends me a birthday card every year."),
    ("s2_aunt", "He stayed with his aunt during the summer holidays."),
    ("s1_uncle", "My uncle taught me how to fish."),
    ("s2_uncle", "She borrowed her uncle's car for the weekend."),
    ("s1_cousin", "My cousin is visiting us from another city."),
    ("s2_cousin", "We used to play with our cousins every summer."),
    ("s1_neighbor", "My neighbor waters my plants when I'm away."),
    ("s2_neighbor", "She borrowed sugar from her neighbor."),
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
