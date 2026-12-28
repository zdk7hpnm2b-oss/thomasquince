"""
MONTAGE TIKTOK — même format que les vidéos Car Wash
  plans de 5 s du vrai jeu (1080 x 1920) + voix off + sous-titres mot à mot
  + étiquettes (📍 lieu, +200 💰) + carte de fin (icône, MALL DRIFT, GRATUIT SUR ROBLOX)

  python3 tiktok/montage.py tiktok/histoires/histoire_fr.json sortie.mp4

Il faut : ffmpeg, Pillow, et pour la voix : pip install kokoro-onnx soundfile
  + les 2 fichiers de la voix (kokoro-v1.0.onnx et voices-v1.0.bin) dans tiktok/voix/
  (téléchargement : https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0)
  Sans voix (« voix »: null dans l'histoire) : sous-titres seuls, au rythme de la lecture.

L'histoire (fichier .json) :
{
  "clips": "dossier des plans (relatif au fichier .json)",
  "voix": "ff_siwis", "langue": "fr-fr", "vitesse": 1.08,
  "musique": "musique.mp3 (facultatif)", "volume_musique": 0.12,
  "plans": [
    {"clip": "drone-mall.mp4", "debut": 0.5, "texte": "Dans ce mall, personne ne **drifte**.",
     "etiquette": "📍 DUBAÏ", "gain": "+200 💰"}
  ],
  "fin": {"clip": "fin.mp4", "icone": "../../miniature_1_mall_drift.jpg", "texte": "++Gratuit++ sur Roblox !",
          "titre": "MALL DRIFT", "sous_titre": "GRATUIT SUR ROBLOX", "duree": 3.2}
}
Dans « texte » : **mot** = en rouge, ++mot++ = en vert, sinon jaune (comme Car Wash).
"""
import json, os, re, subprocess, sys, tempfile, wave
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ICI = os.path.dirname(os.path.abspath(__file__))
POLICE = os.path.join(ICI, "polices", "Poppins-Black.woff")
ICONES = os.path.join(ICI, "..", "icones")
L, H, FPS = 1080, 1920, 60

JAUNE, ROUGE, VERT, BLANC = (255, 222, 40), (255, 70, 60), (90, 230, 80), (255, 255, 255)
CONTOUR = (25, 18, 30)
EMOJI_ICONE = {"💰": "pieces", "📍": "repere", "🏆": "trophee", "⭐": "etoile", "🎁": "cadeau", "🔥": "battle",
               "👑": "vip", "💎": "diamant", "🎟️": "ticket", "🎟": "ticket", "⚡": "eclair", "🥇": "medailleor"}


def police(taille):
    return ImageFont.truetype(POLICE, taille)


def lancer(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit("ffmpeg a échoué :\n" + r.stderr[-2000:])


# ------------------------------------------------------------------ voix
_kokoro = None


def voix(texte, reglages, sortie):
    """Écrit la voix off en .wav et renvoie sa durée (s)."""
    global _kokoro
    import soundfile as sf
    nom_voix = reglages.get("voix", "ff_siwis")
    if nom_voix.startswith("piper:"):
        # 🎙 voix Piper (ex. « piper:fr_FR-tom-medium », modèle .onnx dans tiktok/voix/)
        import wave
        from piper import PiperVoice, SynthesisConfig
        modele = PiperVoice.load(os.path.join(ICI, "voix", nom_voix[6:] + ".onnx"))
        brut = sortie + ".brut.wav"
        with wave.open(brut, "wb") as w:
            modele.synthesize_wav(texte, w, syn_config=SynthesisConfig(length_scale=1 / reglages.get("vitesse", 1.0)))
        son, taux = sf.read(brut)
        os.remove(brut)
        sf.write(sortie, son, taux)
        return len(son) / taux
    if _kokoro is None:
        from kokoro_onnx import Kokoro
        d = os.path.join(ICI, "voix")
        _kokoro = Kokoro(os.path.join(d, "kokoro-v1.0.onnx"), os.path.join(d, "voices-v1.0.bin"))
    son, taux = _kokoro.create(texte, voice=reglages.get("voix", "ff_siwis"),
                               speed=reglages.get("vitesse", 1.08), lang=reglages.get("langue", "fr-fr"))
    sf.write(sortie, son, taux)
    return len(son) / taux


def silence(sortie, duree, taux=24000):
    with wave.open(sortie, "w") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(taux)
        w.writeframes(b"\0\0" * int(duree * taux))


# ------------------------------------------------------------------ textes
def mots(texte):
    """« Dans ce **mall** » → [(mot, couleur)]"""
    sortie = []
    for brut in texte.split():
        c = JAUNE
        if brut.startswith("**") or brut.endswith("**") or "**" in brut:
            c = ROUGE
        elif "++" in brut:
            c = VERT
        sortie.append((brut.replace("**", "").replace("++", ""), c))
    return sortie


def morceaux(liste):
    """Groupes de 1 ou 2 mots courts (comme Car Wash : « un client », « Dégoûtant! »)."""
    groupes, i = [], 0
    while i < len(liste):
        g = [liste[i]]
        if (i + 1 < len(liste) and len(liste[i][0]) + len(liste[i + 1][0]) <= 10
                and not re.search(r"[.!?,:;]$", liste[i][0])):
            g.append(liste[i + 1])
        groupes.append(g)
        i += len(g)
    return groupes


def image_texte(groupe, taille=96):
    f = police(taille)
    bord = max(6, taille // 11)
    espace = int(taille * 0.28)
    largeurs = [f.getbbox(m)[2] for m, _ in groupe]
    lt = sum(largeurs) + espace * (len(groupe) - 1) + 2 * bord + 20
    ht = int(taille * 1.45) + 2 * bord
    im = Image.new("RGBA", (lt, ht), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    x = bord + 10
    for (m, c), lw in zip(groupe, largeurs):
        # ombre portée douce puis contour épais (le style des sous-titres Car Wash)
        d.text((x + 4, bord + 6), m, font=f, fill=(0, 0, 0, 120), stroke_width=bord, stroke_fill=(0, 0, 0, 120))
        d.text((x, bord), m, font=f, fill=c, stroke_width=bord, stroke_fill=CONTOUR)
        x += lw + espace
    return im


def icone(nom, taille):
    chemin = os.path.join(ICONES, nom + ".png")
    if not os.path.exists(chemin):
        return None
    return Image.open(chemin).convert("RGBA").resize((taille, taille), Image.LANCZOS)


def pastille(texte, fond, taille=64):
    """Pastille arrondie : « 📍 DUBAÏ » (fond blanc / texte coloré) ou « +200 💰 » (fond vert)."""
    f = police(taille)
    icones = [e for e in EMOJI_ICONE if e in texte]
    propre = texte
    for e in icones:
        propre = propre.replace(e, "")
    propre = propre.strip()
    ti = int(taille * 1.15)
    lw = f.getbbox(propre)[2]
    pad = int(taille * 0.5)
    lt = lw + 2 * pad + (ti + 12) * len(icones)
    ht = int(taille * 1.7)
    im = Image.new("RGBA", (lt + 16, ht + 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((8, 8, 8 + lt, 8 + ht), radius=ht // 2, fill=fond, outline=BLANC, width=7)
    x = 8 + pad
    avant = [e for e in icones if texte.strip().startswith(e)]
    apres = [e for e in icones if e not in avant]
    for e in avant:
        ic = icone(EMOJI_ICONE[e], ti)
        if ic:
            im.alpha_composite(ic, (x, 8 + (ht - ti) // 2)); x += ti + 12
    couleur = BLANC if fond != BLANC else (40, 150, 70)
    d.text((x, 8 + (ht - taille * 1.25) / 2), propre, font=f, fill=couleur,
           stroke_width=3 if fond != BLANC else 0, stroke_fill=CONTOUR)
    x += lw + 12
    for e in apres:
        ic = icone(EMOJI_ICONE[e], ti)
        if ic:
            im.alpha_composite(ic, (x, 8 + (ht - ti) // 2)); x += ti + 12
    return im


def carte_fin(fond_png, icone_chemin, titre, sous_titre, sortie):
    """Fond flou + icône du jeu arrondie + titre jaune + « GRATUIT SUR ROBLOX »."""
    fond = Image.open(fond_png).convert("RGB").resize((L, H)).filter(ImageFilter.GaussianBlur(28))
    fond = Image.blend(fond, Image.new("RGB", (L, H), (0, 0, 0)), 0.12).convert("RGBA")
    if icone_chemin and os.path.exists(icone_chemin):
        ic = Image.open(icone_chemin).convert("RGBA")
        c = min(ic.size)
        ic = ic.crop(((ic.width - c) // 2, (ic.height - c) // 2, (ic.width + c) // 2, (ic.height + c) // 2)).resize((600, 600), Image.LANCZOS)
        masque = Image.new("L", (600, 600), 0)
        ImageDraw.Draw(masque).rounded_rectangle((0, 0, 599, 599), radius=110, fill=255)
        cadre = Image.new("RGBA", (630, 630), (0, 0, 0, 0))
        ImageDraw.Draw(cadre).rounded_rectangle((0, 0, 629, 629), radius=125, fill=BLANC)
        cadre.paste(ic, (15, 15), masque)
        ombre = Image.new("RGBA", (L, H), (0, 0, 0, 0))
        ImageDraw.Draw(ombre).rounded_rectangle(((L - 630) // 2 + 10, 380, (L + 630) // 2 + 10, 1030), radius=125, fill=(0, 0, 0, 110))
        fond.alpha_composite(ombre.filter(ImageFilter.GaussianBlur(18)))
        fond.alpha_composite(cadre, ((L - 630) // 2, 360))
    d = ImageDraw.Draw(fond)
    for texte, taille, couleur, y in ((titre, 150, JAUNE, 1420), (sous_titre, 78, BLANC, 1600)):
        f = police(taille)
        while f.getbbox(texte)[2] > L - 80 and taille > 40:
            taille -= 6; f = police(taille)
        lw = f.getbbox(texte)[2]
        d.text(((L - lw) / 2 + 5, y + 8), texte, font=f, fill=(0, 0, 0, 140), stroke_width=12, stroke_fill=(0, 0, 0, 140))
        d.text(((L - lw) / 2, y), texte, font=f, fill=couleur, stroke_width=12, stroke_fill=CONTOUR)
    fond.save(sortie)


# ------------------------------------------------------------------ un plan
def plan(p, reglages, base, tmp, n, avec_voix):
    texte = p.get("texte", "")
    wav = os.path.join(tmp, f"v{n}.wav")
    if avec_voix and texte:
        duree_voix = voix(re.sub(r"\*\*|\+\+", "", texte), reglages, wav)
    else:
        duree_voix = max(1.2, len(texte) * 0.065)
        silence(wav, duree_voix)
    duree = max(p.get("duree_min", 1.2), duree_voix + 0.18)
    if p.get("duree"):
        duree = max(duree, p["duree"])
        if duree_voix < duree:
            pass
    # silence en fin de plan pour coller la voix à la durée de l'image
    wav_plan = os.path.join(tmp, f"p{n}.wav")
    lancer(["ffmpeg", "-y", "-i", wav, "-af", f"apad=whole_dur={duree:.3f}", "-ar", "24000", "-ac", "1", wav_plan])

    # sous-titres : chaque groupe s'affiche à son tour, au prorata des lettres (pauses sur la ponctuation)
    groupes = morceaux(mots(texte)) if texte else []
    poids = [sum(len(m) + 2 for m, _ in g) + (4 if re.search(r"[.!?]$", g[-1][0]) else 0) for g in groupes]
    total = sum(poids) or 1
    entrees, filtres, t = [], [], 0.08
    for i, (g, w) in enumerate(zip(groupes, poids)):
        dt = (duree_voix - 0.1) * w / total
        png = os.path.join(tmp, f"t{n}_{i}.png")
        image_texte(g).save(png)
        entrees += ["-i", png]
        filtres.append((len(entrees) // 2, f"(W-w)/2", "H*0.64", t, t + dt))
        t += dt
    for cle, fond, y in (("etiquette", BLANC, "H*0.035"), ("gain", (30, 160, 70), "H*0.09")):
        if p.get(cle):
            png = os.path.join(tmp, f"{cle}{n}.png")
            pastille(p[cle], fond).save(png)
            entrees += ["-i", png]
            filtres.append((len(entrees) // 2, "(W-w)/2", y, 0.0 if cle == "etiquette" else 0.25, duree))

    clip = os.path.join(base, p["clip"])
    if not os.path.exists(clip):
        sys.exit("Plan introuvable : " + clip)
    # image : plein écran 1080 x 1920 (recadrée, jamais de bandes), très nette, couleurs un peu plus vives
    chaine = (f"[0:v]scale={L}:{H}:force_original_aspect_ratio=increase:flags=lanczos,crop={L}:{H},"
              f"fps={FPS},unsharp=5:5:0.55:3:3:0,eq=saturation=1.08:contrast=1.03,setsar=1[v0]")
    precedent = "v0"
    for k, (idx, x, y, a, b) in enumerate(filtres):
        chaine += f";[{precedent}][{idx}:v]overlay=x={x}:y={y}:enable='between(t,{a:.3f},{b:.3f})'[v{k + 1}]"
        precedent = f"v{k + 1}"
    sortie = os.path.join(tmp, f"plan{n}.mp4")
    source = (["-loop", "1", "-i", clip] if clip.lower().endswith((".png", ".jpg", ".jpeg"))
              else ["-stream_loop", "-1", "-ss", str(p.get("debut", 0)), "-i", clip])
    lancer(["ffmpeg", "-y"] + source + entrees +
           ["-filter_complex", chaine, "-map", f"[{precedent}]", "-t", f"{duree:.3f}", "-an",
            "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-pix_fmt", "yuv420p", sortie])
    # 🔊 le son du jeu (moteur, drift) sous la voix, si le plan en a un
    vol_jeu = reglages.get("son_jeu", 0)
    if vol_jeu and not clip.lower().endswith((".png", ".jpg", ".jpeg")):
        a_son = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "a", "-show_entries", "stream=index",
                                "-of", "csv=p=0", clip], capture_output=True, text=True).stdout.strip()
        if a_son:
            mix = os.path.join(tmp, f"m{n}.wav")
            lancer(["ffmpeg", "-y", "-i", wav_plan, "-stream_loop", "-1", "-ss", str(p.get("debut", 0)), "-i", clip,
                    "-filter_complex", f"[1:a]aresample=24000,pan=mono|c0=0.5*c0+0.5*c1,volume={vol_jeu},afade=t=in:d=0.08[j];"
                    f"[0:a][j]amix=inputs=2:duration=first:normalize=0[a]",
                    "-map", "[a]", "-t", f"{duree:.3f}", "-ar", "24000", "-ac", "1", mix])
            wav_plan = mix
    return sortie, wav_plan


def main():
    fichier, sortie = sys.argv[1], sys.argv[2]
    h = json.load(open(fichier, encoding="utf-8"))
    base = os.path.join(os.path.dirname(os.path.abspath(fichier)), h.get("clips", "."))
    avec_voix = h.get("voix") is not None
    tmp = tempfile.mkdtemp()
    videos, sons = [], []
    for n, p in enumerate(h["plans"]):
        print(f"plan {n + 1}/{len(h['plans'])} : {p['clip']}")
        v, s = plan(p, h, base, tmp, n, avec_voix)
        videos.append(v); sons.append(s)
    fin = h.get("fin")
    if fin:
        print("carte de fin")
        clip_fin = os.path.join(base, fin.get("clip", h["plans"][-1]["clip"]))
        image_fond = os.path.join(tmp, "fond_fin.png")
        lancer(["ffmpeg", "-y", "-ss", "1", "-i", clip_fin, "-frames:v", "1",
                "-vf", f"scale={L}:{H}:force_original_aspect_ratio=increase,crop={L}:{H}", image_fond])
        icone_chemin = os.path.join(os.path.dirname(os.path.abspath(fichier)), fin["icone"]) if fin.get("icone") else None
        carte = os.path.join(tmp, "carte_fin.png")
        carte_fin(image_fond, icone_chemin, fin.get("titre", "MALL DRIFT"), fin.get("sous_titre", "GRATUIT SUR ROBLOX"), carte)
        p = {"clip": carte, "texte": fin.get("texte", ""), "duree": fin.get("duree", 3.0)}
        # (la carte de fin est une image : on la boucle ; ses sous-titres passent au-dessus du titre)
        v, s = plan(p, h, "/", tmp, len(videos), avec_voix)
        videos.append(v); sons.append(s)
    liste = os.path.join(tmp, "liste.txt")
    open(liste, "w").write("".join(f"file '{v}'\n" for v in videos))
    open(liste + ".a", "w").write("".join(f"file '{s}'\n" for s in sons))
    video = os.path.join(tmp, "video.mp4")
    voixf = os.path.join(tmp, "voix.wav")
    lancer(["ffmpeg", "-y", "-f", "concat", "-safe", "0", "-i", liste, "-c", "copy", video])
    lancer(["ffmpeg", "-y", "-f", "concat", "-safe", "0", "-i", liste + ".a", "-c", "copy", voixf])
    entrees = ["-i", video, "-i", voixf]
    audio = "[1:a]loudnorm=I=-14:TP=-1.5:LRA=11,aresample=44100[a]"
    if h.get("musique"):
        musique = os.path.join(os.path.dirname(os.path.abspath(fichier)), h["musique"])
        entrees += ["-stream_loop", "-1", "-i", musique]
        audio = (f"[1:a]aresample=44100,volume=1.6[vx];[2:a]aresample=44100,volume={h.get('volume_musique', 0.12)}[mu];"
                 f"[vx][mu]amix=inputs=2:duration=first:dropout_transition=0,loudnorm=I=-14:TP=-1.5:LRA=11[a]")
    lancer(["ffmpeg", "-y"] + entrees + ["-filter_complex", audio, "-map", "0:v", "-map", "[a]",
            "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-shortest", "-movflags", "+faststart", sortie])
    print("OK", sortie)


if __name__ == "__main__":
    main()
