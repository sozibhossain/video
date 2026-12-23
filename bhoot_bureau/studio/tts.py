#!/usr/bin/env python3
"""ElevenLabs text-to-speech helper for Bhoot Bureau.

usage: tts.py <voice_id> <text_file> <out.mp3> [--model eleven_v4] [--speed 0.9] [--stability 0.4] [--timestamps]
With --timestamps the character timing is also saved next to the mp3 as <out>.json.
Reads ELEVENLABS_API_KEY from bhoot_bureau/.env. Never prints the key.
"""
import argparse, base64, json, os, sys, urllib.request, urllib.error

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def api_key():
    for line in open(os.path.join(ROOT, ".env")):
        if line.startswith("ELEVENLABS_API_KEY="):
            return line.split("=", 1)[1].strip()
    sys.exit("no ELEVENLABS_API_KEY in .env")

def main():
    p = argparse.ArgumentParser()
    p.add_argument("voice_id"); p.add_argument("text_file"); p.add_argument("out")
    p.add_argument("--model", default="eleven_v4")
    p.add_argument("--speed", type=float, default=0.9)
    p.add_argument("--stability", type=float, default=0.4)
    p.add_argument("--similarity", type=float, default=0.75)
    p.add_argument("--timestamps", action="store_true")
    a = p.parse_args()
    text = open(a.text_file).read().strip()
    body = json.dumps({
        "text": text,
        "model_id": a.model,
        "voice_settings": {"stability": a.stability, "similarity_boost": a.similarity, "speed": a.speed},
    }).encode()
    req = urllib.request.Request(
        f"https://api.elevenlabs.io/v1/text-to-speech/{a.voice_id}{'/with-timestamps' if a.timestamps else ''}?output_format=mp3_44100_128",
        data=body, method="POST",
        headers={"xi-api-key": api_key(), "Content-Type": "application/json", "Accept": "application/json" if a.timestamps else "audio/mpeg"})
    try:
        with urllib.request.urlopen(req, timeout=180) as r:
            data = r.read()
            cost = r.headers.get("character-cost") or r.headers.get("x-character-count")
    except urllib.error.HTTPError as e:
        sys.exit(f"HTTP {e.code}: {e.read().decode()[:500]}")
    if a.timestamps:
        j = json.loads(data)
        data = base64.b64decode(j.pop("audio_base64"))
        json.dump(j, open(os.path.splitext(a.out)[0] + ".json", "w"))
    open(a.out, "wb").write(data)
    print(f"{a.out}: {len(data)} bytes, {len(text)} chars, credits={cost}")

if __name__ == "__main__":
    main()
