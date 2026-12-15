#!/usr/bin/env python3
"""Cuts the game's sounds and music from the downloaded source packs.

usage: make_audio.py <packs dir> <music dir> [sfx]     (needs ffmpeg and numpy)
       add "sfx" to remake the sounds only and leave the music files alone

<packs dir> holds the unpacked OpenGameArt packs (all CC0):
  swishes/            "Swishes Sound Pack" by artisticdude
  rpg_sound_pack/     "RPG Sound Pack" by artisticdude
  hits/               "37 hits/punches" by Independent.nu
  sword_-_starninjas_1/  "20 Sword Sound Effects" by StarNinjas
  footsteps/          "Fantozzi's Footsteps (Grass/Sand & Stone)" by Fantozzi
<music dir> holds Kevin MacLeod's mp3s from incompetech.com (CC BY 4.0).
Every sound is trimmed to start on its first instant, optionally re-pitched,
faded out and levelled, then written to godot/assets/audio.
"""
import glob, os, subprocess, sys, wave
import numpy as np

R = 44100
PACKS, MUSIC = sys.argv[1], sys.argv[2]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")
SW = "swishes/swishes/swish-%s.wav"
SD = "sword_-_starninjas_1/sword - StarNinjas/sword.%s.ogg"
HT = "hits/hits/hit%s.mp3.flac"
RP = "rpg_sound_pack/RPG Sound Pack/"
FS = "footsteps/Fantozzi-footsteps/ogg/Fantozzi-%s.ogg"

# name: list of versions; a version is a list of layers (file, pitch, gain, delay s, max seconds)
def one(f, pitch=1.0, gain=1.0, delay=0.0, cut=9.0):
    return [(f, pitch, gain, delay, cut)]
SFX = {
    # swings of a staff, spear or bare hand: air only
    "swing": [one(SW % n, 0.62) for n in (3, 4, 8, 6)],
    "swing_heavy": [one(SW % n, 0.45) for n in (7, 9, 1)],
    "thrust": [one(SW % n, 0.8) for n in (10, 12, 13)],
    # swings of an edged weapon: steel through the air
    "slash": [one(SD % n) for n in (1, 2, 7, 4)],
    "slash_heavy": [one(SD % 9, 0.92), one(SD % 10, 0.92), one(SD % 1, 0.8)],
    "stab": [one(SD % 3, 1.08), one(SD % 4, 1.1), one(SD % 2, 1.2, cut=0.3)],
    "dodge": [one(RP + "inventory/cloth.wav", 0.85), one(RP + "inventory/cloth-heavy.wav"), one(SW % 9, 0.5)],
    "hit": [one(HT % n) for n in ("10", "11", "17", "23", "31")],
    "hit_heavy": [one(HT % n) for n in ("19", "24", "37", "25")],
    "hurt": [one(HT % n) for n in ("22", "15", "14")],
    "kill": [one(HT % "09") + one(HT % "35", 0.9, 0.5), one(HT % "36") + one(HT % "02", 0.9, 0.5), one(HT % "21") + one(HT % "35", 0.8, 0.5)],
    "boom": [one(HT % "02", 0.72) + one(HT % "19", 0.6, 0.6), one(HT % "35", 0.75) + one(HT % "24", 0.6, 0.6), one(HT % "07", 0.7) + one(HT % "37", 0.55, 0.6)],
    # the bite of an edge, laid quietly over a blow
    "cut": [one(RP + "battle/sword-unsheathe%s.wav" % n, 1.0, 1.0, 0.0, 0.16) for n in ("2", "4", "5")],
    "clang": [one(SD % 8), one(SD % 5), one(RP + "inventory/metal-small1.wav", 0.8) + one(SD % 6, 0.9, 0.6)],
    "parry": [one(SD % 6) + one(RP + "inventory/metal-ringing.wav", 1.0, 0.7), one(SD % 8, 1.15) + one(RP + "inventory/metal-ringing.wav", 1.12, 0.6),
        one(SD % 5, 1.1) + one(RP + "inventory/metal-ringing.wav", 0.9, 0.6)],
    "skill": [one(RP + "battle/magic1.wav"), one(RP + "battle/magic1.wav", 1.18)],
    "coin": [one(RP + "inventory/coin%s.wav" % n) for n in ("", "2", "3")],
    "ui": [one(RP + "interface/interface1.wav"), one(RP + "interface/interface4.wav", 1.1)],
    # footfalls, left and right in turn: paved ground, and earth or grass
    "step_stone": [one(FS % ("Stone" + n)) for n in ("L1", "R1", "L2", "R2", "L3", "R3")],
    "step_soft": [one(FS % ("Sand" + n)) for n in ("L1", "R1", "L2", "R2", "L3", "R3")],
}

def load(path, rate=R):
    raw = subprocess.run(["ffmpeg", "-v", "quiet", "-i", path, "-ac", "1", "-ar", str(rate), "-f", "f32le", "-"], capture_output=True).stdout
    assert raw, "cannot read " + path
    return np.frombuffer(raw, dtype=np.float32).copy()

def layer(f, pitch, gain, delay, cut):
    x = load(os.path.join(PACKS, f), int(round(R / pitch)))   # read slower = play higher
    x /= np.abs(x).max() or 1.0
    first = int(np.argmax(np.abs(x) > 0.04))
    x = x[max(0, first - int(0.002 * R)):]
    loud = np.where(np.abs(x) > 0.006)[0]
    x = x[:min(len(x), loud[-1] + int(0.03 * R), int(cut * R))]
    fade = min(len(x), int(0.03 * R))
    x[-fade:] *= np.linspace(1.0, 0.0, fade)
    x[:32] *= np.linspace(0.0, 1.0, 32)
    return np.concatenate([np.zeros(int(delay * R), np.float32), x * gain])

def sfx():
    d = os.path.join(OUT, "sfx")
    os.makedirs(d, exist_ok=True)
    for f in glob.glob(d + "/*.wav"):
        os.remove(f)
    for name, versions in SFX.items():
        for i, layers in enumerate(versions):
            parts = [layer(*l) for l in layers]
            mix = np.zeros(max(len(p) for p in parts), np.float32)
            for p in parts:
                mix[:len(p)] += p
            mix *= 0.89 / (np.abs(mix).max() or 1.0)
            w = wave.open("%s/%s_%d.wav" % (d, name, i + 1), "wb")
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
            w.writeframes((mix * 32767).astype("<i2").tobytes())
            w.close()
            print("%-16s %.2fs" % ("%s_%d" % (name, i + 1), len(mix) / R))

# track: (file, start s or "kick" = where the loud part begins, fade-in s)
TRACKS = {
    "town": ("Shenyang.mp3", 0.0, 0.0),
    "wild": ("Guzheng_City.mp3", 0.0, 0.0),
    "dark": ("Eastern_Thought.mp3", 14.0, 2.0),
    "battle": ("Mountain_Emperor.mp3", 0.0, 0.0),
    "boss": ("Big_Mojo.mp3", "kick", 0.05),
}

def music():
    d = os.path.join(OUT, "music")
    os.makedirs(d, exist_ok=True)
    for name, (f, start, fin) in TRACKS.items():
        src = os.path.join(MUSIC, f)
        x = load(src, 11025)
        w = 1102
        env = np.array([np.sqrt(np.mean(x[i:i + w] ** 2)) for i in range(0, len(x) - w, w)])   # 0.1 s steps
        if start == "kick":
            top = np.percentile(env, 90)
            start = max(0.0, float(np.argmax(env > top * 0.5)) * 0.1 - 0.1)
        last = np.where(env > env.max() * 0.03)[0][-1] * 0.1 + 0.3
        dur = last - start
        af = "afade=t=in:st=0:d=%.2f,afade=t=out:st=%.2f:d=0.6,loudnorm=I=-16:TP=-1.5:LRA=11" % (max(fin, 0.01), dur - 0.6)
        out = "%s/%s.ogg" % (d, name)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", "%.2f" % start, "-t", "%.2f" % dur, "-i", src, "-af", af,
            "-ar", "44100", "-ac", "2", "-c:a", "libvorbis", "-q:a", "2.5", out], check=True)
        print("%-8s from %.1fs, %.0fs long, %d KB" % (name, start, dur, os.path.getsize(out) // 1024))

sfx()
if "sfx" not in sys.argv[3:]:
    music()
