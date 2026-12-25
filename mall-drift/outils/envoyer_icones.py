"""
Envoie les icônes du dossier icones/ sur Roblox (Open Cloud), attend qu'elles soient
APPROUVÉES par la modération, puis écrit l'ID de leur IMAGE dans
src/ReplicatedStorage/KartConfig.luau (Config.Icones) et reconstruit GoldenMallDrift.rbxlx.

  1. create.roblox.com > Tableau de bord > Clés API > « Créer une clé » :
     - API « Assets » : lecture + écriture
     - API « Legacy Assets » (ou « legacy-asset ») : gestion  ← indispensable pour l'ID de l'image
     - Adresse IP autorisée : 0.0.0.0/0
  2. Lance (depuis le dossier mall-drift) :
       ROBLOX_API_KEY=ta_cle python3 outils/envoyer_icones.py TON_USER_ID
     (TON_USER_ID = le nombre dans l'adresse de ton profil Roblox)

Seules les icônes encore à 0 dans KartConfig sont envoyées : tu peux relancer sans doublons.

Pourquoi l'ID de l'IMAGE et pas celui du Decal : l'ancienne version mettait une adresse
rbxthumb:// du Decal. Elle s'affichait pour le créateur du jeu, mais les autres joueurs
voyaient des carrés gris barrés.
"""
import json, os, re, sys, time, urllib.request, uuid

DOSSIER = "icones"
CONFIG = "src/ReplicatedStorage/KartConfig.luau"
API = "https://apis.roblox.com"
# nom du fichier → clé de Config.Icones
CLES = {
    "garage": "Garage", "roue": "Roue", "magasin": "Magasin", "tuto": "Tuto", "entrainement": "Entrainement",
    "enligne": "EnLigne", "battle": "Battle", "cadeau": "Cadeau", "serie": "Serie", "amis": "Amis",
    "notif": "Notif", "groupe": "Groupe", "pieces": "Pieces", "vip": "VIP", "trophee": "Trophee",
    "medailleor": "MedailleOr", "medailleargent": "MedailleArgent", "medaillebronze": "MedailleBronze",
    "etoile": "Etoile", "cadenas": "Cadenas", "eclair": "Eclair", "attention": "Attention",
    "exclamation": "Exclamation", "croix": "Croix", "valide": "Valide", "question": "Question",
    "horloge": "Horloge", "maison": "Maison", "coeur": "Coeur", "crane": "Crane", "de": "De",
    "diamant": "Diamant", "reapparaitre": "Reapparaitre", "robux": "Robux", "burger": "Burger",
    "pizza": "Pizza", "chat": "Chat",
    "reglages": "Reglages", "cible": "Cible", "ameliorer": "Ameliorer", "musique": "Musique", "son": "Son",
    "stats": "Stats", "repere": "Repere", "loupe": "Loupe", "banane": "Banane", "fusee": "Fusee",
    "cle": "Cle", "coffre": "Coffre", "ticket": "Ticket", "billets": "Billets", "sac": "Sac",
    "ballon": "Ballon", "bouclier": "Bouclier", "info": "Info", "passer": "Passer", "plus": "Plus",
    "code": "Code",
}


def appel(methode, chemin, cle, corps=None, entetes=None):
    req = urllib.request.Request(chemin if chemin.startswith("http") else API + chemin, data=corps, method=methode)
    req.add_header("x-api-key", cle)
    for k, v in (entetes or {}).items():
        req.add_header(k, v)
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read()


def envoyer(fichier, nom, cle, utilisateur):
    limite = uuid.uuid4().hex
    demande = json.dumps({
        "assetType": "Decal", "displayName": f"GMD {nom}", "description": "Golden Mall Drift - icône",
        "creationContext": {"creator": {"userId": str(utilisateur)}},
    })
    with open(fichier, "rb") as f:
        png = f.read()
    corps = (
        f"--{limite}\r\nContent-Disposition: form-data; name=\"request\"\r\n\r\n{demande}\r\n"
        f"--{limite}\r\nContent-Disposition: form-data; name=\"fileContent\"; filename=\"{nom}.png\"\r\n"
        f"Content-Type: image/png\r\n\r\n"
    ).encode() + png + f"\r\n--{limite}--\r\n".encode()
    op = json.loads(appel("POST", "/assets/v1/assets", cle, corps, {"Content-Type": f"multipart/form-data; boundary={limite}"}))
    chemin = op.get("path") or ("operations/" + op["operationId"])
    for _ in range(30):
        if op.get("done"):
            return int(op["response"]["assetId"])
        time.sleep(2)
        op = json.loads(appel("GET", "/assets/v1/" + chemin, cle))
    raise RuntimeError("Roblox n'a pas fini de traiter " + nom)


def attendre_moderation(decal, cle, nom):
    """Attend que Roblox approuve le Decal (sinon l'image ne s'affiche pas chez les autres joueurs)."""
    for _ in range(90):  # jusqu'à ~6 minutes
        try:
            info = json.loads(appel("GET", f"/assets/v1/assets/{decal}?readMask=moderationResult", cle))
            etat = str((info.get("moderationResult") or {}).get("moderationState", "")).upper()
        except Exception:
            etat = ""
        if "APPROV" in etat:
            return
        if "REJECT" in etat:
            raise RuntimeError(f"{nom} : image refusée par la modération Roblox")
        time.sleep(4)
    raise RuntimeError(f"{nom} : toujours en cours de modération, relance le script dans quelques minutes")


def image_du_decal(decal, cle):
    """Un « Decal » contient une « Image » : c'est son ID qu'il faut dans une ImageLabel."""
    try:
        lien = json.loads(appel("GET", f"/asset-delivery-api/v1/assetId/{decal}", cle))["location"]
        xml = urllib.request.urlopen(lien, timeout=60).read().decode("utf-8", "ignore")
    except Exception as e:
        sys.exit(f"Impossible de lire le Decal {decal} ({e}).\n"
                 "Ajoute à ta clé API l'API « Legacy Assets » (gestion), puis relance.")
    m = re.search(r"\?id=(\d+)", xml) or re.search(r"/asset/(\d+)", xml)
    if not m:
        sys.exit(f"ID de l'image introuvable dans le Decal {decal}")
    return int(m.group(1))


def main():
    cle = os.environ.get("ROBLOX_API_KEY")
    if not cle or len(sys.argv) < 2:
        sys.exit(__doc__)
    utilisateur = sys.argv[1]
    texte = open(CONFIG, encoding="utf-8").read()
    for fichier, nom in CLES.items():
        chemin = os.path.join(DOSSIER, fichier + ".png")
        debut = texte.index("Config.Icones = {")
        fin = texte.index("\n}", debut)
        bloc = texte[debut:fin]
        if not os.path.exists(chemin) or not re.search(rf"\b{nom} = 0\b", bloc):
            continue
        print("→", nom)
        decal = envoyer(chemin, nom, cle, utilisateur)
        attendre_moderation(decal, cle, nom)
        valeur = image_du_decal(decal, cle)
        bloc = re.sub(rf"\b{nom} = 0\b", f"{nom} = {valeur}", bloc, count=1)
        texte = texte[:debut] + bloc + texte[fin:]
        open(CONFIG, "w", encoding="utf-8").write(texte)  # (enregistré à chaque icône)
        print("   ", valeur)
    restantes = re.findall(r"\b(\w+) = 0\b", texte[texte.index("Config.Icones = {"):texte.index("\n}", texte.index("Config.Icones = {"))])
    if restantes:
        print("Encore à 0 :", ", ".join(restantes))
    import subprocess
    subprocess.run([sys.executable, "outils/make_place.py", "src", "GoldenMallDrift.rbxlx"], check=True)
    print("Fini ! Ouvre GoldenMallDrift.rbxlx dans Studio et publie (Fichier > Publier sur Roblox).")


if __name__ == "__main__":
    main()
