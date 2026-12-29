#!/usr/bin/env python3
"""Vidéos « trend » / edits : plans coupés sur le rythme d'une musique, sans voix, sans texte,
sans son, puis la carte de fin du jeu (icône + MALL DRIFT + GRATUIT / FREE ON ROBLOX).
La musique tendance s'ajoute ensuite DANS TikTok (sons sous licence) ou YouTube Shorts.

    python3 tiktok/trend.py                 → les 3 edits
    python3 tiktok/trend.py rapide          → un seul (base, rapide, phonk)

Effets par plan : « zoom » (petit coup de zoom sur le temps), « ralenti » (vitesse ÷ 2),
« flash » (flash blanc au début du plan).
"""
import os, subprocess, sys, tempfile

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
from montage import carte_fin  # noqa: E402

EDITS = {
    # 128 BPM, 2 temps par plan : la version d'origine (carte de fin en français)
    "base": dict(bpm=128, sortie="MallDrift_Trend_SansSon.mp4", sous_titre="GRATUIT SUR ROBLOX", plans=[
        ("drift-ras-du-sol", 1.5, 4, ""), ("drift-fontaine", 1, 2, ""), ("aquarium", 1, 2, ""), ("drift-boutiques", 2, 2, ""),
        ("police-poursuite", 0, 2, ""), ("drift-rampe", 0, 2, ""), ("drift-parking", 1, 2, ""), ("drift-battle", 1, 2, ""),
        ("drift-cote", 1, 2, ""), ("mall-lustre", 0, 2, ""), ("drone-etage", 3, 2, ""), ("podium", 1, 2, ""),
        ("drift-fixe", 2, 2, ""), ("drone-mall", 1, 4, "")]),
    # 128 BPM, UN plan par temps + coup de zoom : pour les sons très énergiques (international)
    "rapide": dict(bpm=128, sortie="MallDrift_Edit_Rapide_EN.mp4", sous_titre="FREE ON ROBLOX", plans=[
        ("drift-ras-du-sol", 1.2, 2, "zoom"), ("drift-fontaine", 1, 1, "zoom"), ("drift-boutiques", 2, 1, "zoom"),
        ("aquarium", 1.5, 1, "zoom"), ("drift-cote", 1, 1, "zoom"), ("police-poursuite", 0.5, 2, "zoom"),
        ("drift-rampe", 0.3, 1, "zoom"), ("drift-parking", 1.5, 1, "zoom"), ("drift-battle", 1, 1, "zoom"),
        ("mall-foodcourt", 2, 1, "zoom"), ("drift-fixe", 2.5, 2, "zoom"), ("drone-etage", 3, 1, "zoom"),
        ("drift-fontaine", 4.5, 1, "zoom"), ("drift-boutiques", 5, 1, "zoom"), ("drift-ras-du-sol", 4, 1, "zoom"),
        ("police-poursuite", 4, 1, "zoom"), ("podium", 1, 2, "zoom"), ("mall-lustre", 1, 2, "zoom"),
        ("drone-mall", 1, 4, "")]),
    # 140 BPM, style « phonk drift » : ralentis sur les drifts, flashs blancs sur les coupes
    "phonk": dict(bpm=140, sortie="MallDrift_Edit_Phonk_EN.mp4", sous_titre="FREE ON ROBLOX", plans=[
        ("drift-ras-du-sol", 1, 4, "ralenti"), ("drift-fontaine", 1, 2, "flash"), ("drift-boutiques", 2, 2, "flash"),
        ("drift-cote", 1, 2, "flash"), ("police-poursuite", 0, 4, "ralenti"), ("drift-rampe", 0, 2, "flash"),
        ("drift-parking", 1, 2, "flash"), ("drift-battle", 1, 2, "flash"), ("drift-fixe", 1.5, 4, "ralenti"),
        ("aquarium", 1, 2, "flash"), ("drone-etage", 3, 2, "flash"), ("podium", 1, 2, "flash"),
        ("drone-mall", 1, 4, "flash")]),
    # ── Avec les plans du dossier G (traînées, téléporteur, arrestation…) ──
    "rapide2": dict(bpm=128, sortie="MallDrift_Edit_Rapide2_EN.mp4", sous_titre="FREE ON ROBLOX", plans=[
        ("trainee-feu", 1.2, 2, "zoom"), ("trainee-arcenciel", 1.5, 1, "zoom"), ("trainee-galaxie", 2, 2, "zoom"),
        ("teleporteur", 1.8, 2, "zoom"), ("zone-drift-score", 3, 2, "zoom"), ("licorne-vitesse", 3.95, 2, "zoom"),
        ("police-arrestation", 4.6, 2, "zoom"), ("police-arrestation", 6.6, 2, ""), ("traineau-noel", 2.5, 1, "zoom"),
        ("trainee-arcenciel", 4, 1, "zoom"), ("roue-du-jour", 5.6, 4, ""), ("kart-avant-apres", 2.8, 6, "gros"),
        ("drone-mall", 1, 4, "")]),
    "phonk2": dict(bpm=140, sortie="MallDrift_Edit_Phonk2_EN.mp4", sous_titre="FREE ON ROBLOX", plans=[
        ("battle-depart", 0.6, 6, ""), ("trainee-feu", 1.2, 4, "ralenti"), ("trainee-galaxie", 2, 2, "flash"),
        ("trainee-arcenciel", 1.5, 2, "flash"), ("licorne-vitesse", 3.9, 4, "ralenti"), ("teleporteur", 1.8, 2, "flash"),
        ("police-arrestation", 4.4, 4, "ralenti"), ("police-arrestation", 6.6, 2, "flash"), ("zone-drift-score", 3, 2, "flash"),
        ("traineau-noel", 2.5, 2, "flash"), ("kart-avant-apres", 3.3, 4, "gros"), ("drone-mall", 1, 4, "flash")]),
    # Avant / après du kart (plans H, filmés en vrai portrait) : la coupe tombe sur le drop
    "avantapres": dict(bpm=128, sortie="MallDrift_AvantApres_EN.mp4", sous_titre="FREE ON ROBLOX", plans=[
        ("H/kart-avant-apres", 0.3, 8, ""), ("H/kart-avant-apres", 4.06, 8, "flash+zoom")]),
    # Le meilleur des plans G + H en 20 s : départ de la Drift Battle, traînées, arrestation, roue, avant / après
    "soir": dict(bpm=128, sortie="MallDrift_Best_FR.mp4", sous_titre="GRATUIT SUR ROBLOX", plans=[
        ("H/battle-depart", 3.0, 6, ""), ("trainee-galaxie", 2, 2, "flash"), ("trainee-arcenciel", 1.5, 2, "zoom"),
        ("teleporteur", 1.8, 2, "zoom"), ("H/trainee-feu", 2.0, 4, "zoom"), ("police-arrestation", 6.6, 2, "flash"),
        ("zone-drift-score", 3, 2, "zoom"), ("roue-du-jour", 5.6, 4, ""), ("H/kart-avant-apres", 2.2, 4, ""),
        ("H/kart-avant-apres", 4.06, 6, "flash+zoom"), ("drone-mall", 1, 4, "")]),
}
EDITS["soir_en"] = dict(EDITS["soir"], sortie="MallDrift_Best_EN.mp4", sous_titre="FREE ON ROBLOX")
TEMPS_FIN = 4  # la carte de fin dure 4 temps
FINITION = "unsharp=5:5:0.6,eq=saturation=1.18:contrast=1.04"


def faire(nom: str):
    e = EDITS[nom]
    temps = 60 / e["bpm"]
    plans = os.path.join(ICI, "plans")
    sortie = os.path.join(ICI, "videos", e["sortie"])
    os.makedirs(os.path.dirname(sortie), exist_ok=True)
    tmp = tempfile.mkdtemp()
    # carte de fin, sur une image floue du dernier plan
    dernier, debut, n, _ = e["plans"][-1]
    fond = os.path.join(tmp, "fond.png")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-ss", str(debut + n * temps - 0.05), "-i",
                    os.path.join(plans, dernier + ".mp4"), "-frames:v", "1", "-vf", "scale=1080:1920", fond], check=True)
    carte = os.path.join(tmp, "carte.png")
    carte_fin(fond, os.path.join(ICI, "..", "miniature_1_mall_drift.jpg"), "MALL DRIFT", e["sous_titre"], carte)

    args = ["ffmpeg", "-y", "-loglevel", "error"]
    filtres = []
    for i, (clip, debut, n, effet) in enumerate(e["plans"]):
        d = n * temps
        lu = d / 2 if "ralenti" in effet else d
        args += ["-ss", str(debut), "-t", f"{lu + 0.05:.4f}", "-i", os.path.join(plans, clip + ".mp4")]
        f = f"[{i}:v]trim=duration={lu:.4f},setpts=PTS-STARTPTS"
        if "ralenti" in effet:
            f += ",setpts=2*PTS"
        f += ",fps=60,scale=1080:1920:flags=lanczos,setsar=1"
        if "gros" in effet:  # plan resserré sur le kart (le garage filmé de loin)
            f += ",crop=iw/1.6:ih/1.6:(iw-ow)/2:ih*0.45-oh/2,scale=1080:1920:flags=lanczos"
        if "zoom" in effet:  # coup de zoom 1,18 → 1 en 9 images, sur le temps
            f += (",scale=1296:2304,zoompan=z='if(lt(on,9),1.18-0.18*on/9,1)':d=1:s=1080x1920:fps=60"
                  ":x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)'")
        if "flash" in effet and i > 0:
            f += ",fade=t=in:st=0:d=0.09:color=white"
        f += f",trim=duration={d:.4f},setpts=PTS-STARTPTS,{FINITION},setsar=1[v{i}]"
        filtres.append(f)
    k = len(e["plans"])
    d_fin = TEMPS_FIN * temps
    args += ["-loop", "1", "-t", f"{d_fin:.4f}", "-i", carte]
    # entrée de la carte : léger zoom avant + flash blanc
    filtres.append(f"[{k}:v]fps=60,scale=1188:2112,zoompan=z='1+0.04*on/{int(d_fin * 60)}':d=1:s=1080x1920:fps=60,"
                   f"trim=duration={d_fin:.4f},setpts=PTS-STARTPTS,fade=t=in:st=0:d=0.18:color=white,setsar=1[v{k}]")
    filtres.append("".join(f"[v{i}]" for i in range(k + 1)) + f"concat=n={k + 1}:v=1:a=0[v]")
    args += ["-filter_complex", ";".join(filtres), "-map", "[v]", "-an", "-c:v", "libx264", "-preset", "slow",
             "-crf", "17", "-pix_fmt", "yuv420p", "-movflags", "+faststart", sortie]
    subprocess.run(args, check=True)
    print("OK", sortie)


if __name__ == "__main__":
    for nom in (sys.argv[1:] or ["rapide2", "phonk2"]):
        faire(nom)
