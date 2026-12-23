#!/usr/bin/env python3
"""ElevenLabs sound-effect helper for Bhoot Bureau.

usage: sfx.py "<description>" <seconds> <out.mp3> [--influence 0.4] [--loop]
Reads ELEVENLABS_API_KEY from bhoot_bureau/.env. Never prints the key.
"""
import argparse, json, os, sys, urllib.request, urllib.error

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def api_key():
    for line in open(os.path.join(ROOT, ".env")):
        if line.startswith("ELEVENLABS_API_KEY="):
            return line.split("=", 1)[1].strip()
    sys.exit("no ELEVENLABS_API_KEY in .env")

def main():
    p = argparse.ArgumentParser()
    p.add_argument("text"); p.add_argument("seconds", type=float); p.add_argument("out")
    p.add_argument("--influence", type=float, default=0.4)
    p.add_argument("--loop", action="store_true")
    a = p.parse_args()
    body = {"text": a.text, "duration_seconds": a.seconds, "prompt_influence": a.influence}
    if a.loop:
        body["loop"] = True
    req = urllib.request.Request(
        "https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128",
        data=json.dumps(body).encode(), method="POST",
        headers={"xi-api-key": api_key(), "Content-Type": "application/json", "Accept": "audio/mpeg"})
    try:
        with urllib.request.urlopen(req, timeout=300) as r:
            data = r.read()
            cost = r.headers.get("character-cost")
    except urllib.error.HTTPError as e:
        sys.exit(f"HTTP {e.code}: {e.read().decode()[:500]}")
    open(a.out, "wb").write(data)
    print(f"{a.out}: {len(data)} bytes, credits={cost}")

if __name__ == "__main__":
    main()
