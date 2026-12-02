"""
Envoie les icônes du dossier icones/ sur Roblox (Open Cloud) et écrit leurs ID
dans src/ReplicatedStorage/KartConfig.luau (Config.Icones), puis il suffit de
reconstruire la place (outils/make_place.py).

  1. create.roblox.com > Tableau de bord > Clés API > « Créer une clé » :
     API « Assets » avec les droits lecture + écriture (+ « legacy-asset » lecture si proposé).
  2. Lance (depuis le dossier mall-drift) :
       ROBLOX_API_KEY=ta_cle python3 outils/envoyer_icones.py TON_USER_ID
     (TON_USER_ID = le nombre dans l'adresse de ton profil Roblox)

Seules les icônes encore à 0 dans KartConfig sont envoyées : tu peux relancer sans doublons.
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


def image_du_decal(decal, cle):
    """Un « Decal » contient une « Image » : c'est elle qu'il faut dans une ImageLabel."""
    try:
        lien = json.loads(appel("GET", f"/asset-delivery-api/v1/assetId/{decal}", cle))["location"]
        xml = urllib.request.urlopen(lien, timeout=60).read().decode("utf-8", "ignore")
        m = re.search(r"\?id=(\d+)", xml)
        if m:
            return int(m.group(1))
    except Exception as e:  # (droit manquant sur la clé, etc.)
        print("   (image directe introuvable, on passe par la miniature :", e, ")")
    return f"rbxthumb://type=Asset&id={decal}&w=420&h=420"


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
        valeur = image_du_decal(envoyer(chemin, nom, cle, utilisateur), cle)
        valeur_lua = str(valeur) if isinstance(valeur, int) else json.dumps(valeur)
        bloc = re.sub(rf"\b{nom} = 0\b", f"{nom} = {valeur_lua}", bloc, count=1)
        texte = texte[:debut] + bloc + texte[fin:]
        open(CONFIG, "w", encoding="utf-8").write(texte)  # (enregistré à chaque icône)
        print("   ", valeur_lua)
    print("Fini ! Reconstruis la place : python3 outils/make_place.py src GoldenMallDrift.rbxlx")


if __name__ == "__main__":
    main()
