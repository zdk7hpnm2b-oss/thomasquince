#!/usr/bin/env python3
"""Vidéo « trend » : plans coupés sur le rythme (128 BPM), sans voix, sans texte, sans son,
puis la carte de fin du jeu (icône + MALL DRIFT + GRATUIT SUR ROBLOX), comme les autres vidéos.
La musique s'ajoute ensuite dans TikTok / YouTube Shorts.

    python3 tiktok/trend.py                       (depuis mall-drift/)
"""
import os, subprocess, sys, tempfile

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
from montage import carte_fin  # noqa: E402

BPM = 128
TEMPS = 60 / BPM
PLANS = [  # (clip, début en s, nombre de temps)
    ("drift-ras-du-sol", 1.5, 4), ("drift-fontaine", 1, 2), ("aquarium", 1, 2), ("drift-boutiques", 2, 2),
    ("police-poursuite", 0, 2), ("drift-rampe", 0, 2), ("drift-parking", 1, 2), ("drift-battle", 1, 2),
    ("drift-cote", 1, 2), ("mall-lustre", 0, 2), ("drone-etage", 3, 2), ("podium", 1, 2),
    ("drift-fixe", 2, 2), ("drone-mall", 1, 4),
]
TEMPS_FIN = 4  # la carte de fin dure 4 temps


def main():
    plans = os.path.join(ICI, "plans")
    sortie = os.path.join(ICI, "videos", "MallDrift_Trend_SansSon.mp4")
    os.makedirs(os.path.dirname(sortie), exist_ok=True)
    tmp = tempfile.mkdtemp()
    # carte de fin, sur une image floue du dernier plan
    dernier, debut, n = PLANS[-1]
    fond = os.path.join(tmp, "fond.png")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-ss", str(debut + n * TEMPS - 0.05), "-i",
                    os.path.join(plans, dernier + ".mp4"), "-frames:v", "1", "-vf", "scale=1080:1920", fond], check=True)
    carte = os.path.join(tmp, "carte.png")
    carte_fin(fond, os.path.join(ICI, "..", "miniature_1_mall_drift.jpg"), "MALL DRIFT", "GRATUIT SUR ROBLOX", carte)

    args = ["ffmpeg", "-y", "-loglevel", "error"]
    filtres = []
    for i, (nom, debut, n) in enumerate(PLANS):
        args += ["-ss", str(debut), "-t", f"{n * TEMPS:.4f}", "-i", os.path.join(plans, nom + ".mp4")]
        filtres.append(f"[{i}:v]trim=duration={n * TEMPS:.4f},setpts=PTS-STARTPTS,fps=60,scale=1080:1920,setsar=1,"
                       f"unsharp=5:5:0.6,eq=saturation=1.18:contrast=1.04[v{i}]")
    k = len(PLANS)
    d_fin = TEMPS_FIN * TEMPS
    args += ["-loop", "1", "-t", f"{d_fin:.4f}", "-i", carte]
    # petite entrée de la carte : léger zoom avant + fondu depuis le blanc
    filtres.append(f"[{k}:v]fps=60,scale=1188:2112,zoompan=z='1+0.04*on/{int(d_fin * 60)}':d=1:s=1080x1920:fps=60,"
                   f"trim=duration={d_fin:.4f},setpts=PTS-STARTPTS,fade=t=in:st=0:d=0.18:color=white,setsar=1[v{k}]")
    filtres.append("".join(f"[v{i}]" for i in range(k + 1)) + f"concat=n={k + 1}:v=1:a=0[v]")
    args += ["-filter_complex", ";".join(filtres), "-map", "[v]", "-an", "-c:v", "libx264", "-preset", "slow",
             "-crf", "17", "-pix_fmt", "yuv420p", "-movflags", "+faststart", sortie]
    subprocess.run(args, check=True)
    print("OK", sortie)


if __name__ == "__main__":
    main()
