#!/usr/bin/env python3
"""
Generate the BRITISH-accent ElevenLabs audio for the LifeWord "Work &
Career" category additions (20 words + 40 sentences = 60 mp3 files), matching
the existing _uk.mp3 convention used for other categories.

Usage:
    export ELEVENLABS_API_KEY="sk_..."
    python3 generate_work_career_audio_uk.py

Optional:
    python3 generate_work_career_audio_uk.py --project-root /path/to/LifeWord --api-key sk_...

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
    ("boss", "boss"),
    ("manager", "manager"),
    ("team", "team"),
    ("meeting", "meeting"),
    ("office", "office"),
    ("resume", "resume"),
    ("job-offer", "job offer"),
    ("contract", "contract"),
    ("raise", "raise"),
    ("bonus", "bonus"),
    ("benefits", "benefits"),
    ("retire", "retire"),
    ("sick-leave", "sick leave"),
    ("vacation", "vacation"),
    ("remote-work", "remote work"),
    ("performance-review", "performance review"),
    ("candidate", "candidate"),
    ("recruiter", "recruiter"),
    ("teamwork", "teamwork"),
    ("entrepreneur", "entrepreneur"),
]

SENTENCES = [
    ("s1_boss", "My boss asked me to finish the report by Friday."),
    ("s2_boss", "She talked to her boss about working from home."),
    ("s1_manager", "The manager scheduled a meeting for Monday morning."),
    ("s2_manager", "He was promoted to manager after two years."),
    ("s1_team", "Our team finished the project ahead of schedule."),
    ("s2_team", "She joined a new team after the reorganization."),
    ("s1_meeting", "The meeting started ten minutes late."),
    ("s2_meeting", "He took notes during the meeting."),
    ("s1_office", "I usually get to the office by nine."),
    ("s2_office", "She decorated her desk at the office."),
    ("s1_resume", "She updated her resume before applying for the job."),
    ("s2_resume", "He sent his resume to five different companies."),
    ("s1_job-offer", "She accepted the job offer the same day."),
    ("s2_job-offer", "He turned down the job offer because the salary was too low."),
    ("s1_contract", "She signed a one-year contract with the company."),
    ("s2_contract", "He read the contract carefully before signing it."),
    ("s1_raise", "She asked her boss for a raise after the promotion."),
    ("s2_raise", "He got a raise after finishing the big project."),
    ("s1_bonus", "The company gives a bonus at the end of the year."),
    ("s2_bonus", "She received a bonus for her excellent performance."),
    ("s1_benefits", "The job comes with health insurance and other benefits."),
    ("s2_benefits", "She compared the benefits offered by both companies."),
    ("s1_retire", "My grandfather plans to retire next year."),
    ("s2_retire", "She retired after thirty years at the same company."),
    ("s1_sick-leave", "He took sick leave because he had a fever."),
    ("s2_sick-leave", "She is still on sick leave after her surgery."),
    ("s1_vacation", "We are planning a vacation in August."),
    ("s2_vacation", "She used all her vacation days this year."),
    ("s1_remote-work", "Remote work lets her spend more time with her kids."),
    ("s2_remote-work", "The company switched to remote work during the pandemic."),
    ("s1_performance-review", "She prepared for her performance review all week."),
    ("s2_performance-review", "His performance review went better than expected."),
    ("s1_candidate", "The company interviewed five candidates for the position."),
    ("s2_candidate", "She was the strongest candidate for the job."),
    ("s1_recruiter", "A recruiter contacted her about a new position."),
    ("s2_recruiter", "He works as a recruiter for a tech company."),
    ("s1_teamwork", "The project succeeded because of good teamwork."),
    ("s2_teamwork", "Teamwork helped them finish the task much faster."),
    ("s1_entrepreneur", "She became an entrepreneur after leaving her corporate job."),
    ("s2_entrepreneur", "He started his first business as a young entrepreneur."),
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

    items = [(fid, text, words_dir) for fid, text in WORDS] + [(fid, text, sentences_dir) for fid, text in SENTENCES]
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

    print(f"\nDone.")


if __name__ == "__main__":
    main()
