#!/usr/bin/env python3
"""ElevenLabs image helper for Bhoot Bureau.

usage: image.py "<prompt>" <out.jpg> [--model gemini-3.1-flash-lite-image] [--ratio 16:9] [--ref picture.jpg ...]
Starts the generation, waits for it, downloads the picture and saves it as JPEG.
Reads ELEVENLABS_API_KEY from bhoot_bureau/.env. Never prints the key.
"""
import utils.session
import argparse, json, os, subprocess, sys, time, urllib.request, urllib.error

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
API = "https://api.elevenlabs.io"

def api_key():
    for line in open(os.path.join(ROOT, ".env")):
        if line.startswith("ELEVENLABS_API_KEY="):
            return line.split("=", 1)[1].strip()
    sys.exit("no ELEVENLABS_API_KEY in .env")

def call(method, path, body=None):
    req = urllib.request.Request(API + path, method=method, data=json.dumps(body).encode() if body else None,
                                 headers={"xi-api-key": api_key(), "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            return json.loads(r.read())
    except urllib.error.HTTPError as e:
        sys.exit(f"HTTP {e.code}: {e.read().decode()[:600]}")

def credits():
    j = call("GET", "/v1/user/subscription")
    return j["character_count"]

def main():
    p = argparse.ArgumentParser()
    p.add_argument("prompt"); p.add_argument("out")
    p.add_argument("--model", default="gemini-3.1-flash-lite-image")
    p.add_argument("--ratio", default="16:9")
    a = p.parse_args()
    before = credits()
    gen = call("POST", "/v1/flows/image", {"prompt": a.prompt, "model_id": a.model, "aspect_ratio": a.ratio})
    gid = gen["id"]
    for _ in range(90):
        time.sleep(4)
        g = call("GET", f"/v1/flows/image/{gid}")
        if g["status"] == "completed": break
        if g["status"] == "failed": sys.exit(f"failed: {g.get('failure_reason')}: {g.get('error_message')}")
    else:
        sys.exit("timed out waiting for the picture")
    tmp = a.out + ".download"
    with urllib.request.urlopen(g["content_url"], timeout=120) as r: open(tmp, "wb").write(r.read())
    subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "90", tmp, "--out", a.out], check=True, capture_output=True)
    os.remove(tmp)
    time.sleep(2)
    print(f"{a.out}: {g['content_mime_type']}, credits used {credits() - before}")

if __name__ == "__main__":
    main()
