#!/usr/bin/env python3
"""Writes a picture timeline from a mixed sound's word timing: the long video, or one of the shorts.
Pictures are looked up in images/ by name; one that is not there yet shows as black fog, so the video can
be rendered at any time and fills in as pictures arrive.

  long video:  python3 build_timeline.py
  a short:     python3 build_timeline.py --mix short_s1 --out shorts/s1_the_ghost --vertical --partial s4 --endcard "They opened her grave.|FULL STORY ON THE CHANNEL"
then:          <render binary> . <out>.json
"""
import argparse, json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
ap = argparse.ArgumentParser()
ap.add_argument("--mix", default="full_mix")            # reads sound/<mix>.timing.json, plays sound/<mix>.m4a
ap.add_argument("--out", default="long/greenbrier_ghost")
ap.add_argument("--vertical", action="store_true")      # 9:16 short instead of the 16:9 long video
ap.add_argument("--partial", default="")                # sections that start part-way in
ap.add_argument("--endcard", default="")                # "big line|small line" on black after the voice
ap.add_argument("--opening", default="")                # silent line on screen before the voice starts
A = ap.parse_args()
LONG = not A.vertical
PARTIAL = set(filter(None, A.partial.split(",")))
T = json.load(open(f"{HERE}/sound/{A.mix}.timing.json"))
W, SPAN, DUR = T["words"], T["sections"], T["duration"]
ORDER = sorted(SPAN, key=lambda k: SPAN[k][0])
END_AT = max(v[1] for v in SPAN.values()) + 0.9         # where a short's end card begins
class Missing(Exception): pass
norm = lambda s: re.sub(r"[^a-z0-9 ]", "", s.lower())
FIX = {"Xu": "Shue"}                       # speech-to-text spellings to correct in captions

def find(sid, phrase, last=False):
    if sid not in W: raise Missing(sid)
    p = norm(phrase).split(); ws = [norm(w["text"]) for w in W[sid]]
    for i in range(len(ws) - len(p) + 1):
        if ws[i:i + len(p)] == p: return i + len(p) - 1 if last else i
    raise Missing(f"{sid}: {phrase}")
def start(sid, ph): i = find(sid, ph); return W[sid][i]["start"]
def end(sid, ph): i = find(sid, ph, True); return W[sid][i]["end"]

def img(name):
    for ext in (".jpg", ".png", ".jpeg"):
        if os.path.exists(f"{HERE}/images/{name}{ext}"): return f"images/{name}{ext}"
    return "black"

# ---- shots: (section, phrase where the shot starts or None = section start, picture, kind, options) ----
# kind: wide | detail (x, y = point of interest) | frame (small real photo as a framed print) | black
S = [
 ("s0", None, "courthouse_1974", "wide", dict(z0=1.34, z1=1.5, x0=.28, x1=.25, y0=.37, y1=.35, dark=.05, vz=1.45, vy=.36)),
 ("s0", "She swore", "courthouse_1974", "detail", dict(x=.30, y=.33, z0=2.1, z1=2.3, dark=.07, vz=1.75)),
 ("s0", "who had killed", "Elva_Zona_Heaster", "frame", {}),
 ("s0", "She knew", "Elva_Zona_Heaster", "detail", dict(x=.5, y=.32, z0=1.3, z1=1.5, tone="cold", dark=.06)),
 ("s0", "four weeks", "p03_grave_snow", "wide", dict(lead=.3, tone="cold", dark=.30, z0=1.25, z1=1.12, x0=.30, x1=.36, y0=.5, y1=.5)),
 ("title", None, "black", "black", {}),
 ("s1", None, "p04_valley", "wide", {}),
 ("s1", "A stranger comes", "p05_blacksmith", "wide", {}),
 ("s1", "Strong", "p05_blacksmith", "detail", dict(x=.60, y=.32)),
 ("s1", "He meets a young woman", "Elva_Zona_Heaster", "frame", {}),
 ("s1", "Zona's mother", "p07_mother_doorway", "wide", {}),
 ("s1", "She only knows", "p07_mother_doorway", "detail", dict(x=.76, y=.58)),
 ("s2", None, "ShueHouse", "frame", {}),
 ("s2", "Zona is found dead", "p09_bedroom", "wide", dict(dark=.04)),
 ("s2", "He has dressed her", "p09_bedroom", "detail", dict(x=.33, y=.40)),
 ("s2", "And when the doctor", "p10_husband_doctor", "wide", {}),
 ("s2", "The doctor leaves", "p10_husband_doctor", "detail", dict(x=.78, y=.42)),
 ("s2", "The death is recorded", "p11_funeral", "wide", dict(tone="cold")),
 ("s2", "and the very next day", "p11_funeral", "detail", dict(x=.46, y=.55, tone="cold")),
 ("s3", None, "p12_coffin", "wide", {}),
 ("s3", "They said", "p12_coffin", "detail", dict(x=.43, y=.45)),
 ("s3", "that he had wrapped", "p13_scarf", "wide", {}),
 ("s3", "and that whenever", "p13_scarf", "detail", dict(x=.62, y=.62, dark=.05)),
 ("s4", None, "p14_praying", "wide", {}),
 ("s4", "that her daughter would", "p14_praying", "detail", dict(x=.50, y=.33)),
 ("s4", "And then she said", "p15_dark_room", "wide", dict(tone="cold", dark=-.12, fog=.6)),
 ("s4", "First a light", "p15_dark_room", "detail", dict(x=.50, y=.42, tone="cold", dark=-.14, fog=.6)),
 ("s4", "then a shape", "p16_ghost", "wide", dict(tone="cold", z0=1.0, z1=1.06, vx=.60)),
 ("s4", "For four nights", "p16_ghost", "detail", dict(x=.78, y=.36, tone="cold", vx=.72)),
 ("s4", "that her husband was", "p16_ghost", "detail", dict(x=.80, y=.26, z0=1.65, z1=1.9, tone="cold", dark=.08, vx=.72, vz=1.5)),
 ("s4", "And then to show her", "p17_head_turned", "wide", dict(tone="cold", z0=1.0, z1=1.32, y0=.5, y1=.34, dark=-.04, fog=.7)),
 ("s5", None, "p18_prosecutor", "wide", {}),
 ("s5", "She sat in his office", "p18_prosecutor", "detail", dict(x=.27, y=.36)),
 ("s5", "Preston sent", "p18_prosecutor", "detail", dict(x=.72, y=.34)),
 ("s5", "That was enough", "p19_grave_opened", "wide", dict(tone="cold")),
 ("s5", "The grave was opened", "p19_grave_opened", "detail", dict(x=.5, y=.70, tone="cold", dark=.05)),
 ("s6", None, "p20_schoolhouse", "wide", dict(tone="cold", z0=1.02, z1=1.16, x0=.55, x1=.66, y0=.5, y1=.48)),
 ("s6", "and then", "p21_doctors", "wide", {}),
 ("s6", "The report reads", "p21_doctors", "detail", dict(x=.33, y=.62, dark=.24)),
 ("s6", "Exactly as her mother", "p02_mother_face", "detail", dict(x=.5, y=.34, z0=1.15, z1=1.3)),
 ("s7", None, "p22_jail", "wide", dict(z0=1.04, z1=1.16, x0=.44, x1=.38, y0=.5, y1=.46)),
 ("s7", "Zona was not his first", "p23_rings", "wide", {}),
 ("s7", "The first had divorced", "p23_rings", "detail", dict(x=.33, y=.58)),
 ("s7", "The second", "p23_rings", "detail", dict(x=.52, y=.58)),
 ("s7", "In jail", "p22_jail", "detail", dict(x=.30, y=.32)),
 ("s7", "He says he still plans", "p23_rings", "detail", dict(x=.70, y=.55, z0=1.55, z1=1.85, dark=.05)),
 ("s8", None, "courthouse_1974", "wide", dict(z0=1.5, z1=1.34, x0=.25, x1=.28, y0=.35, y1=.37, dark=.05)),
 ("s8", "The prosecutor is careful", "p01_witness_stand", "wide", {}),
 ("s8", "It is Shue's own lawyer", "p24_lawyer", "wide", {}),
 ("s8", "He questions her", "p24_lawyer", "detail", dict(x=.72, y=.40)),
 ("s8", "She never changes", "p02_mother_face", "wide", {}),
 ("s8", "The verdict", "black", "black", {}),
 ("s8", "A mob gathers", "p22_jail", "detail", dict(x=.68, y=.55, z0=1.5, z1=1.3, dark=.10)),
 ("s8", "Three years later", "penitentiary_exterior", "wide", dict(sat=0, dark=.14, z0=1.0, z1=1.12, y0=.42, y1=.38)),
 ("s8", "in the state penitentiary", "penitentiary_cellblock", "wide", dict(sat=0, dark=.12, lead=.1)),
 ("s8", "and is buried", "p25_prison_grave", "wide", dict(tone="cold", z0=1.02, z1=1.14, x0=.5, x1=.5, y0=.45, y1=.62)),
 ("s9", None, "p02_mother_face", "wide", {}),
 ("s9", "that it was the only way", "p02_mother_face", "detail", dict(x=.5, y=.32)),
 ("s9", "Maybe so", "black", "black", {}),
 ("s9", "But a roadside marker", "p26_marker", "wide", dict(z0=1.02, z1=1.14, x0=.46, x1=.40, y0=.5, y1=.47)),
 ("s9", "and it reads", "p26_marker", "detail", dict(x=.32, y=.40, dark=.26)),
 ("s9", "So you decide", "Elva_Zona_Heaster", "frame", {}),
 ("s9", "Did a mother lie", "p02_mother_face", "detail", dict(x=.5, y=.32, z0=1.3, z1=1.5)),
 ("s9", "Or did Zona come home", "p16_ghost", "wide", dict(tone="cold", z0=1.05, z1=1.3, x0=.6, x1=.74, y0=.45, y1=.36)),
]
TITLE_AT = SPAN["s0"][1] + 1.7 if "s0" in SPAN else 0
def shot_time(sid, phrase, opt):
    if sid == "title": return TITLE_AT
    if phrase is None: return 0.0 if sid == ORDER[0] else SPAN[sid][0] - 1.3
    return start(sid, phrase) - opt.get("lead", 0.3)

shots = []; seen = set()
for k, (sid, phrase, name, kind, opt) in enumerate(S):
    if sid == "title":
        if not (LONG and "s1" in W): continue
    elif sid not in W or (phrase is None and sid in PARTIAL): continue
    opt = dict(opt)
    try: t0 = shot_time(sid, phrase, opt)
    except Missing: continue                      # this part of the section is not in this cut
    if sid in PARTIAL and sid not in seen: t0 = 0.0 if sid == ORDER[0] else SPAN[sid][0] - 1.0
    seen.add(sid); opt.pop("lead", None)
    if A.endcard and t0 >= END_AT: continue
    image = "black" if kind == "black" else img(name)
    sh = {"image": image, "from": round(t0, 2)}
    flip = 1 if k % 2 else -1
    if image == "black":
        sh.update(fog=1.8, tone="none")
    elif kind == "frame":
        sh.update(fit="frame", z0=1.0, z1=1.07)
    elif A.vertical:
        # 9:16: the picture sits in a band; wide shots drift sideways, details hold on the point of interest
        look = {k2: v for k2, v in opt.items() if k2 in ("tone", "dark", "fog", "sat", "flicker")}
        if kind == "wide":
            cx = opt.get("vx", (opt["x0"] + opt["x1"]) / 2 if "x0" in opt else .5)
            vz, vy = opt.get("vz", 1.0), opt.get("vy", .5)
            sh.update(fit="band", z0=vz, z1=vz * 1.07, x0=cx - .07 * flip, x1=cx + .07 * flip, y0=vy, y1=vy)
        else:
            vz = opt.get("vz", 1.22)
            sh.update(fit="band", z0=vz, z1=vz * 1.115, x0=opt.get("vx", opt.get("x", .5)), x1=opt.get("vx", opt.get("x", .5)), y0=opt.get("y", .5), y1=opt.get("y", .5))
        opt = look
    elif kind == "wide":
        sh.update(z0=1.02, z1=1.12, x0=.5 - .02 * flip, x1=.5 + .02 * flip, y0=.5, y1=.47)
    else:
        x, y = opt.pop("x", .5), opt.pop("y", .5)
        sh.update(z0=1.38, z1=1.52, x0=x - .015 * flip, x1=x + .015 * flip, y0=y, y1=y - .015)
    for k2 in ("vx", "vy", "vz"): opt.pop(k2, None)
    if image != "black": sh.update(opt)
    shots.append(sh)
shots[0]["from"] = 0.0
if A.endcard: shots.append({"image": "black", "from": round(END_AT, 2), "fog": 1.8, "tone": "none"})
for a, b in zip(shots, shots[1:]): a["to"] = b["from"]
shots[-1]["to"] = round(DUR, 2)

# ---- texts ---------------------------------------------------------------------------------------
texts = []
QUOTES = [  # spoken lines shown as a centred card instead of a caption
 ("s0", "four weeks", "four weeks", "Four weeks...\n ", None, 0.6),
 ("s0", "four weeks", "she was buried", "Four weeks...\nafter she was buried.", None, 1.4),
 ("s6", "The neck was broken", "the marks of fingers", "“The neck was broken,\nand the windpipe mashed.\nOn the throat were the marks of fingers.”", "AUTOPSY REPORT  ·  FEBRUARY 22, 1897", 1.6),
 ("s9", "Only known case", "convict a murderer", "“Only known case in which testimony\nfrom a ghost helped convict a murderer.”", "STATE HISTORICAL MARKER  ·  GREENBRIER COUNTY", 1.8),
]
hidden = []
for sid, a, b, text, sub, hold in QUOTES:
    try: t0, t1 = start(sid, a) - 0.15, end(sid, b) + hold
    except Missing: continue
    q = {"style": "quote", "text": text, "from": round(t0, 2), "to": round(t1, 2)}
    if sub: q["sub"] = sub
    texts.append(q); hidden.append((sid, find(sid, a), find(sid, b, True)))
if "s0" in W:
    texts[0]["to"] = round(start("s0", "after she was") + 0.5, 2)          # first card hands over to the second
    texts[1]["from"] = round(start("s0", "after she was") - 0.1, 2)
BIG = [("s8", "guilty", "Guilty", 2.2)]
for sid, ph, text, hold in BIG:
    try: texts.append({"style": "big", "text": text, "from": round(start(sid, ph) - 0.05, 2), "to": round(end(sid, ph) + hold, 2)})
    except Missing: pass

def captions(sid):
    ws = W[sid]; out = []; cur = []
    skip = set(i for s, a, b in hidden if s == sid for i in range(a, b + 1))
    weak = {"a", "an", "the", "of", "to", "in", "and", "who", "had", "her", "his", "that", "he", "she", "is", "was", "for", "at", "by", "with"}
    # 1) clauses: cut at every punctuation mark
    clauses = []; sent_end = []
    for i, w in enumerate(ws):
        if i in skip:
            if cur: clauses.append(cur); sent_end.append(True); cur = []
            continue
        cur.append(i)
        t = w["text"].rstrip("\"”’'")
        gap = ws[i + 1]["start"] - w["end"] if i + 1 < len(ws) else 0
        if t[-1:] in ".?!,": clauses.append(cur); sent_end.append(t[-1:] != "," or gap > 0.6); cur = []
        elif gap > 0.6: clauses.append(cur); sent_end.append(True); cur = []      # a spoken pause is a line break too
    if cur: clauses.append(cur); sent_end.append(True)
    # 2) join a very short clause to its neighbour inside the same sentence
    k = 0
    while k < len(clauses):
        if len(clauses[k]) < 3 and not sent_end[k] and k + 1 < len(clauses) and len(clauses[k]) + len(clauses[k + 1]) <= 7:
            clauses[k] += clauses.pop(k + 1); sent_end.pop(k); continue
        if len(clauses[k]) < 3 and k > 0 and not sent_end[k - 1] and len(clauses[k]) + len(clauses[k - 1]) <= 7:
            clauses[k - 1] += clauses.pop(k); sent_end[k - 1] = sent_end.pop(k); continue
        k += 1
    # 3) split a long clause into even lines that do not end on a small joining word
    for c in clauses:
        n = -(-len(c) // 7)
        while c:
            if n == 1: out.append(c); break
            cut = round(len(c) / n)
            while cut > 2 and norm(ws[c[cut - 1]]["text"]) in weak: cut -= 1
            out.append(c[:cut]); c = c[cut:]; n -= 1
    res = []
    for k, c in enumerate(out):
        a, b = ws[c[0]]["start"] - 0.08, ws[c[-1]]["end"] + 0.4
        if k + 1 < len(out): b = min(b, ws[out[k + 1][0]]["start"] - 0.08)
        text = " ".join(FIX.get(ws[i]["text"].strip(".,"), ws[i]["text"]) if ws[i]["text"].strip(".,") in FIX else ws[i]["text"] for i in c)
        for bad, good in FIX.items(): text = re.sub(rf"\b{bad}\b", good, text)
        text = text.replace('"', "").replace("“", "").replace("”", "")
        res.append({"style": "caption", "text": text, "from": round(a, 2), "to": round(b, 2)})
    return res
for sid in sorted(W): texts += captions(sid)

if LONG and "s1" in W:
    texts.append({"style": "title", "text": "The Greenbrier Ghost", "sub": "A true story — West Virginia, 1897",
                  "from": round(TITLE_AT + 0.4, 2), "to": round(SPAN["s1"][0] - 1.6, 2)})
card = lambda style, text, sub, a, b: texts.append({"style": style, "text": text, "sub": sub, "from": round(a, 2), "to": round(b, 2)})
CARDS = [
 lambda: card("date", "Summer 1897", "Lewisburg, West Virginia", 0.9, 8.9),
 lambda: card("date", "October 1896", "Greenbrier County, West Virginia", SPAN["s1"][0] - 0.4, start("s1", "A stranger comes") + 2.5),
 lambda: card("date", "January 23, 1897", "Three months after the wedding", SPAN["s2"][0] - 0.4, start("s2", "Zona is found dead") + 2.5),
 lambda: card("date", "February 22, 1897", "Four weeks after the burial", SPAN["s6"][0] - 0.4, start("s6", "and then") - 0.3),
 lambda: card("date", "June 22, 1897", "Greenbrier County Courthouse, Lewisburg", SPAN["s8"][0] - 0.4, start("s8", "The prosecutor is careful") + 2.0),
 lambda: card("name", "Zona Heaster Shue", "found dead on January 23, 1897", start("s0", "who had killed") + 0.6, start("s0", "four weeks") - 0.6),
 lambda: card("name", "Edward Shue", "blacksmith, new to the valley", start("s1", "His name is") - 0.2, start("s1", "He meets a young woman") - 0.5),
 lambda: card("name", "Zona Heaster", "born about 1873", start("s1", "named Zona Heaster") - 0.2, start("s1", "Zona's mother") - 0.5),
 lambda: card("name", "Mary Jane Heaster", "Zona's mother", start("s1", "Zona's mother") + 0.6, end("s1", "does not like him") + 2.2),
 lambda: card("name", "John Alfred Preston", "county prosecutor", start("s5", "Preston sent") + 0.3, start("s5", "That was enough") - 0.6),
]
for c in CARDS:
    try: c()
    except (Missing, KeyError): pass            # that section is not in this cut
if not LONG:                                    # a short has no date cards of its own: keep one label up top
    texts[:] = [t for t in texts if t["style"] != "date"]
    card("date", "A true story", "West Virginia, 1897", 0.3, END_AT - 0.3)
CHAPTERS = {"s2": "The Death", "s3": "The Wake", "s4": "The Ghost", "s5": "The Prosecutor", "s6": "The Autopsy",
            "s7": "The Husband", "s8": "The Trial", "s9": "The Question"}
for prev, sid in zip(ORDER, ORDER[1:]):
    if LONG and sid in CHAPTERS:
        texts.append({"style": "chapter", "text": CHAPTERS[sid], "from": round(SPAN[prev][1] + 0.35, 2), "to": round(SPAN[sid][0] - 0.15, 2)})
if A.opening:
    t1 = round(SPAN[ORDER[0]][0] - 0.25, 2)
    texts.append({"style": "quote", "text": A.opening, "from": 0.3, "to": t1})
    # the first picture stays dim under the opening line, then lifts as the voice starts
    f = shots[0]; g = dict(f); p = (t1 - f["from"]) / (f["to"] - f["from"])
    for k0, k1 in (("z0", "z1"), ("x0", "x1"), ("y0", "y1")):
        if k0 in f: mid = f[k0] + (f[k1] - f[k0]) * p; f[k1] = g[k0] = round(mid, 4)
    f["to"] = g["from"] = t1; f["dark"] = f.get("dark", 0) + .34
    shots.insert(1, g)
if A.endcard:
    big, _, small = A.endcard.partition("|")
    q = {"style": "quote", "text": big.replace("\\n", "\n"), "from": round(END_AT + 0.5, 2), "to": round(DUR - 0.1, 2)}
    if small: q["sub"] = small
    texts.append(q)

missing = sorted(set(n for _, _, n, k, _ in S if k != "black" and img(n) == "black"))
out = {"width": 1080 if A.vertical else 1920, "height": 1920 if A.vertical else 1080, "fps": 30, "duration": round(DUR, 2),
       "audio": f"sound/{A.mix}.m4a", "out": f"{A.out}.mp4", "shots": shots, "texts": texts}
json.dump(out, open(f"{HERE}/{A.out}.json", "w"), indent=1)
lens = [s["to"] - s["from"] for s in shots]
print(f"{len(shots)} shots (average {sum(lens)/len(lens):.1f} s, longest {max(lens):.1f} s), {len(texts)} texts, {DUR:.0f} s")
print("pictures still missing:", len(missing), missing)
