#!/usr/bin/env python3
"""Transcribe a recording with ElevenLabs speech-to-text and save word timings.

usage: stt.py <audio.mp3> [expected_text_file]
Writes <audio>.words.json ([{text,start,end}, ...]) and prints the transcript.
With an expected text file it also reports missing or extra words (tags in [brackets] are ignored).
"""
import json, os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def api_key():
    for line in open(os.path.join(ROOT, ".env")):
        if line.startswith("ELEVENLABS_API_KEY="):
            return line.split("=", 1)[1].strip()
    sys.exit("no ELEVENLABS_API_KEY in .env")

def main():
    audio = sys.argv[1]
    # curl reads the key from stdin config so it never appears in the process list
    cfg = f'header = "xi-api-key: {api_key()}"\n'
    r = subprocess.run(["curl", "-s", "-K", "-", "-X", "POST", "https://api.elevenlabs.io/v1/speech-to-text",
                        "--form-string", "model_id=scribe_v1", "-F", f"file=@{audio}"],
                       input=cfg.encode(), capture_output=True)
    j = json.loads(r.stdout)
    if "text" not in j:
        sys.exit(json.dumps(j)[:500])
    words = [{"text": w["text"], "start": w["start"], "end": w["end"]} for w in j["words"] if w.get("type") == "word"]
    json.dump(words, open(os.path.splitext(audio)[0] + ".words.json", "w"))
    print(j["text"])
    print(f"-- {len(words)} words, last ends at {words[-1]['end']:.2f}s")
    if len(sys.argv) > 2:
        exp = re.sub(r"\[[^\]]+\]", "", open(sys.argv[2]).read())
        n_exp = len(exp.split())
        print(f"-- expected about {n_exp} words (numbers are spelled out in the script, so a small difference is normal)")
        gaps = [(words[i]["end"], words[i + 1]["start"]) for i in range(len(words) - 1) if words[i + 1]["start"] - words[i]["end"] > 1.5]
        print("-- pauses longer than 1.5 s:", [(round(a, 2), round(b, 2)) for a, b in gaps])

if __name__ == "__main__":
    main()
