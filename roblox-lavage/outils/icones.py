"""Transforme les icônes du pack « Free Icon Pack » (@gvesster) en module Roblox : rien à importer à la main.
   Usage : python3 outils/icones.py <dossier du pack décompressé> src/ReplicatedStorage/Icones.luau"""
import glob, itertools, os, sys
from PIL import Image

CHOIX = {
    "argent": "Green Cash 1st", "clients": "Calendar 1st", "ameliorer": "Golden Upgrade 1st", "maison": "Blue House 1st",
    "trophee": "Golden Trophy 1st", "medaille_or": "Golden Medal 1st", "medaille_argent": "Silver Medal 1st", "medaille_bronze": "Bronze Medal 1st",
    "cadenas": "Lock 1st", "lieu": "Location Pin 1st", "etoile": "Golden Star 2nd", "eclair": "Blue Lighting 1st",
    "coche": "Checkmark 1st", "fermer": "Close Button 1st", "suivant": "Skip 1st", "couronne": "Crown 1st", "stats": "Stats 1st",
}
TAILLE = 96
LETTRES = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ!#$&*+-/"
fichiers = {os.path.basename(f): f for f in glob.glob(os.path.join(sys.argv[1], "**", "*.png"), recursive=True)}
sortie = ["--[[ ICÔNES : fichier fabriqué par outils/icones.py. Icônes de @gvesster (Free Icon Pack), utilisées dans le jeu avec sa licence. ]]",
          "return { taille = %d, lettres = \"%s\", images = {" % (TAILLE, LETTRES)]
for nom, source in CHOIX.items():
    im = Image.open(fichiers[source + " Outline 256px.png"]).convert("RGBA")
    im.thumbnail((TAILLE, TAILLE), Image.LANCZOS)
    carre = Image.new("RGBA", (TAILLE, TAILLE), (10, 12, 40, 0))
    carre.paste(im, ((TAILLE - im.width) // 2, (TAILLE - im.height) // 2))
    q = carre.quantize(len(LETTRES), method=Image.Quantize.FASTOCTREE)
    palette = q.getpalette("RGBA")
    couleurs = ["%02x%02x%02x%02x" % tuple(palette[i:i + 4]) for i in range(0, len(palette), 4)][:len(LETTRES)]
    pixels = "".join(LETTRES[k] + (str(n) if n > 1 else "") for k, g in itertools.groupby(q.tobytes()) for n in [len(list(g))])
    sortie.append('\t%s = { "%s", "%s" },' % (nom, "".join(couleurs), pixels))
open(sys.argv[2], "w", encoding="utf-8").write("\n".join(sortie + ["} }", ""]))
