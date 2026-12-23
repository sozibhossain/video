#!/usr/bin/env python3
"""Writes a sound plan for 01 Greenbrier Ghost: where every pause, music bed and sound effect goes.
Cues are given as phrases from the narration, so they stay right if a section is re-recorded.

  long video:  python3 build_mix.py
  a short:     python3 build_mix.py --name short_s1 --sections s0,s4 --start "s4=And then she said" --gaps s0=0.4,s4=1.6 --tail 4.6
then:          <mix binary> . sound/<name>.json
"""
import argparse, json, re, os

HERE = os.path.dirname(os.path.abspath(__file__))
ALL = ["s0_cold_open", "s1_the_marriage", "s2_the_death", "s3_the_wake", "s4_the_ghost",
       "s5_the_prosecutor", "s6_the_autopsy", "s7_the_husband", "s8_the_trial", "s9_the_question"]
FILE = {n.split("_")[0]: n for n in ALL}
GAP = {"s0": 3.5, "s1": 8.5, "s2": 2.6, "s3": 2.4, "s4": 3.2, "s5": 4.0, "s6": 2.8, "s7": 3.0, "s8": 2.8, "s9": 3.4}
TRIM_END = {"s1": 31.1}          # the take repeats its first line after this point

ap = argparse.ArgumentParser()
ap.add_argument("--name", default="mix_full"); ap.add_argument("--sections", default=",".join(FILE))
ap.add_argument("--start", action="append", default=[]); ap.add_argument("--gaps", default=""); ap.add_argument("--tail", type=float, default=9)
A = ap.parse_args()
SECTIONS = A.sections.split(",")
for g in filter(None, A.gaps.split(",")): GAP[g.split("=")[0]] = float(g.split("=")[1])
OUT = "full_mix" if A.name == "mix_full" else A.name

norm = lambda s: re.sub(r"[^a-z0-9 ]", "", s.lower())
class Missing(Exception): pass
raw = {sid: json.load(open(f"{HERE}/voice/takes/{FILE[sid]}.words.json")) for sid in SECTIONS}
TRIM_START = {}
for item in A.start:
    sid, phrase = item.split("=", 1); p = norm(phrase).split(); ws = [norm(w["text"]) for w in raw[sid]]
    i = next(i for i in range(len(ws)) if ws[i:i + len(p)] == p)
    TRIM_START[sid] = round(raw[sid][i]["start"] - 0.15, 3)
words = {}
for sid in SECTIONS:
    ws = raw[sid]
    if sid in TRIM_END: ws = [w for w in ws if w["end"] <= TRIM_END[sid]]
    if sid in TRIM_START: ws = [w for w in ws if w["start"] >= TRIM_START[sid] - 0.05]
    words[sid] = [norm(w["text"]) for w in ws]

def find(sid, phrase, last=True):
    if sid not in words: raise Missing(sid)
    p = norm(phrase).split(); ws = words[sid]
    for i in range(len(ws) - len(p) + 1):
        if ws[i:i + len(p)] == p: return i + len(p) - 1 if last else i
    raise Missing(f"{sid}: {phrase}")
def after(sid, phrase, plus=0.0):  return {"sec": sid, "w": find(sid, phrase), "edge": "end", "plus": plus}
def before(sid, phrase, plus=0.0): return {"sec": sid, "w": find(sid, phrase, last=False), "edge": "start", "plus": plus}
def sec(sid, edge="start", plus=0.0):
    if sid not in words: raise Missing(sid)
    return {"sec": sid, "edge": edge, "plus": plus}

PAUSES = {
    "s0": {"had told her": 1.6, "four weeks": 0.7},
    "s2": {"the very next day": 0.9, "will not let go": 1.3},
    "s3": {"the body was moved": 0.8},
    "s4": {"Zona came": 1.6, "then a shape": 1.1, "then the cold": 1.5, "around her throat": 1.4,
           "broke her neck": 1.9, "turned her head slowly": 0.9, "all the way around": 1.2},
    "s5": {"That was enough": 1.3},
    "s6": {"the doctors find it": 1.5, "The report reads": 0.9, "the marks of fingers": 1.6},
    "s7": {"She was his third": 1.3, "The second": 0.7},
    "s8": {"The verdict": 1.0, "guilty": 1.2, "life in prison": 1.3},
    "s9": {"Maybe so": 1.4, "and it reads": 1.0, "convict a murderer": 1.8, "So you decide": 1.4, "to catch a killer": 1.2},
}
plan = {"voice": {"sentenceGap": 1.0, "lowShelfDb": 4, "reverbWet": 0.35, "gainDb": 0, "sections": []},
        "beds": [], "fx": [], "tail": A.tail, "out": f"sound/{OUT}"}
for sid in SECTIONS:
    s = {"id": sid, "file": f"voice/takes/{FILE[sid]}.mp3", "words": f"voice/takes/{FILE[sid]}.words.json", "gapBefore": GAP[sid], "pauses": {}}
    for ph, secs in PAUSES.get(sid, {}).items():
        try: s["pauses"][str(find(sid, ph))] = secs
        except Missing: pass
    if sid in TRIM_END: s["trimEnd"] = TRIM_END[sid]
    if sid in TRIM_START: s["trimStart"] = TRIM_START[sid]
    plan["voice"]["sections"].append(s)

DRONE, GHOST, WIND = "sound/music_dark_drone.mp3", "sound/music_ghost_presence.mp3", "sound/fx/wind_house.mp3"
def bed(f, a, b, g, duck, fi=2.5, fo=3.5):
    try:
        d = {"file": f, "from": a(), "gainDb": g, "duckDb": duck, "fadeIn": fi, "fadeOut": fo}
        if b: d["to"] = b()
        plan["beds"].append(d)
    except Missing: pass
def fx(f, at, g, **k):
    try: plan["fx"].append(dict({"file": f, "at": at(), "gainDb": g}, **k))
    except Missing: pass
T0 = lambda: {"t": 0}
if "s4" in words:
    # dark music: full until the ghost arrives, very low under the ghost, back afterwards
    bed(DRONE, T0, lambda: before("s4", "And then she said", 1.5), -6, -9, 1.2 if A.name != "mix_full" else 2.5)
    bed(DRONE, lambda: before("s4", "And then she said", -1.5), lambda: sec("s4", "end", 4.0), -14, -6, 3, 4)
    bed(DRONE, lambda: sec("s4", "end", 1.0), None, -6, -9, 3.5, 5)
    bed(GHOST, lambda: before("s4", "And then she said", -1.0), lambda: sec("s4", "end", 4.5), -7, -7, 3, 4.5)
else:
    bed(DRONE, T0, None, -6, -9, 1.2 if A.name != "mix_full" else 2.5, 4)
bed(GHOST, lambda: before("s9", "Or did Zona come home", -0.5), None, -9, -6, 2.5, 5)
bed(WIND, T0, None, -14, -5, 3, 5)
bed("sound/fx/clock_tick.mp3", lambda: before("s2", "Zona is found dead", -0.6), lambda: sec("s2", "end", 0.5), -12, -5, 1.5, 2.5)
bed("sound/fx/clock_tick.mp3", lambda: sec("s5", "start", -0.5 if A.name == "mix_full" else -0.3), lambda: after("s5", "That was enough", 0.6), -12, -5, 1.5, 1.5)
bed("sound/fx/heartbeat.mp3", lambda: before("s4", "that her husband was", 0), lambda: after("s4", "broke her neck", 0.3), -6, -4, 2.5, 0.25)
bed("sound/fx/heartbeat.mp3", lambda: before("s6", "The report reads", -0.3), lambda: after("s6", "the marks of fingers", 1.2), -7, -4, 1.5, 1.2)
W, B = "sound/fx/ghost_whisper.mp3", "sound/fx/boom.mp3"
if A.name == "mix_full": fx("sound/fx/courtroom_murmur.mp3", lambda: {"t": 0.4}, -8, fadeIn=1.2, fadeOut=3.5)
fx(W, lambda: after("s0", "had told her", 0.05), -7, fadeIn=0.3, fadeOut=1.5, pan=-0.35)
fx(B, lambda: after("s0", "she was buried", 0.45), 2)
fx("sound/fx/anvil.mp3", lambda: before("s1", "blacksmith", -0.4), -11, fadeIn=0.2, fadeOut=2.0, pan=0.3)
fx("sound/fx/floor_creak.mp3", lambda: after("s2", "will not let go", 0.15), -8, fadeOut=1.0, pan=-0.3)
fx("sound/fx/bell_toll.mp3", lambda: after("s2", "Zona is buried", 0.3), -5, fadeOut=2.5)
fx("sound/fx/floor_creak.mp3", lambda: before("s3", "never left the coffin", -0.2), -10, fadeOut=1.0, pan=0.3)
fx(B, lambda: after("s3", "to one side", 0.35), -3)
fx(W, lambda: after("s4", "Zona came", 0.1), -6, fadeIn=0.3, fadeOut=1.5, pan=0.35)
fx(B, lambda: after("s4", "broke her neck", 0.3), 2)
fx(W, lambda: after("s4", "looking backward", 0.4), -5, fadeIn=0.3, fadeOut=2.0, pan=-0.3)
fx("sound/fx/shovel.mp3", lambda: after("s5", "The grave was opened", 0.3), -6, fadeOut=1.5)
fx(B, lambda: after("s6", "the doctors find it", 0.25), -3)
fx(B, lambda: after("s6", "her mother had said", 0.5), 0) if A.name != "mix_full" else None
fx("sound/fx/jail_door.mp3", lambda: after("s7", "is arrested", 0.1), -7, fadeOut=1.2)
fx(B, lambda: after("s7", "seven women", 0.5), 1) if A.name != "mix_full" else None
fx("sound/fx/courtroom_murmur.mp3", lambda: sec("s8", "start", -1.2), -9, fadeIn=1.0, fadeOut=3.0)
fx("sound/fx/gavel.mp3", lambda: after("s8", "guilty", 0.15), -6, fadeOut=0.8)
fx("sound/fx/mob.mp3", lambda: before("s8", "A mob gathers", -0.3), -10, fadeIn=0.6, fadeOut=2.5)
fx("sound/fx/bell_toll.mp3", lambda: after("s8", "an unmarked grave", 0.4), -6, fadeOut=2.5)
fx(W, lambda: after("s9", "one last time", 0.5), -5, fadeIn=0.3, fadeOut=2.0, pan=0.3)
fx(B, lambda: after("s9", "one last time", 2.6), 1)
json.dump(plan, open(f"{HERE}/sound/{A.name}.json", "w"), indent=1)
print(f"wrote sound/{A.name}.json:", len(plan["beds"]), "beds,", len(plan["fx"]), "effects")
