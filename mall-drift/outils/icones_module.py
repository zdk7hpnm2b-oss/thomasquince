"""
Range les icônes de icones/ DANS le jeu (module IconesDessin) : elles sont dessinées
sur l'écran de chaque joueur au lancement, sans rien envoyer sur Roblox.
Même méthode que le jeu Lavage à domicile.
    python3 outils/icones_module.py
puis : python3 outils/make_place.py src GoldenMallDrift.rbxlx
"""
import itertools, os, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from envoyer_icones import CLES  # nom du fichier → clé de Config.Icones

TAILLE = 96
LETTRES = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ!#$&*+-/"
sortie = ["--[[ IconesDessin (ModuleScript) : fichier fabriqué par outils/icones_module.py, ne pas modifier à la main.",
          "     Icônes de @gvesster (Free Icon Pack v3.1), utilisées dans le jeu avec sa licence. ]]",
          'return { taille = %d, lettres = "%s", images = {' % (TAILLE, LETTRES)]
for fichier, cle in CLES.items():
    chemin = os.path.join("icones", fichier + ".png")
    if not os.path.exists(chemin):
        continue
    im = Image.open(chemin).convert("RGBA")
    im.thumbnail((TAILLE, TAILLE), Image.LANCZOS)
    carre = Image.new("RGBA", (TAILLE, TAILLE), (4, 4, 53, 0))
    carre.paste(im, ((TAILLE - im.width) // 2, (TAILLE - im.height) // 2))
    q = carre.quantize(len(LETTRES), method=Image.Quantize.FASTOCTREE)
    palette = q.getpalette("RGBA")
    couleurs = ["%02x%02x%02x%02x" % tuple(palette[i:i + 4]) for i in range(0, len(palette), 4)][:len(LETTRES)]
    pixels = "".join(LETTRES[k] + (str(n) if n > 1 else "") for k, g in itertools.groupby(q.tobytes()) for n in [len(list(g))])
    sortie.append('\t%s = { "%s", "%s" },' % (cle, "".join(couleurs), pixels))
open("src/ReplicatedStorage/IconesDessin.luau", "w", encoding="utf-8").write("\n".join(sortie + ["} }", ""]))
print(len(sortie) - 3, "icônes rangées dans src/ReplicatedStorage/IconesDessin.luau")
