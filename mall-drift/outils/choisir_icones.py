"""
Copie les icônes choisies du Free Icon Pack v3.1 (256 px, version « 1st Outline »)
dans icones/ :
    python3 outils/choisir_icones.py "chemin/vers/Free Icon Pack v3.1 (Basic)"

CHOIX : nom du fichier dans icones/ → nom de l'icône dans le pack.
Le fichier → clé de Config.Icones est dans outils/envoyer_icones.py (CLES).
"""
import glob, os, shutil, sys

PACK = sys.argv[1]
CHOIX = {
    # menu
    "garage": "Hammer", "roue": "Wheel", "magasin": "Golden Shopping Cart", "tuto": "Blue Book",
    "entrainement": "Golden Target", "enligne": "Green Planet", "battle": "Fire", "cadeau": "Red Gift",
    "serie": "Golden Calendar", "amis": "Friend", "notif": "Chat", "groupe": "4 Players",
    "pieces": "Golden Coin", "vip": "Crown",
    # dans les textes
    "trophee": "Golden Trophy", "medailleor": "Golden Medal", "medailleargent": "Silver Medal",
    "medaillebronze": "Bronze Medal", "etoile": "Golden Star", "cadenas": "Lock", "eclair": "Lighting",
    "attention": "Warning", "exclamation": "Exclamation Mark", "croix": "Close Button",
    "valide": "Checkmark Button", "question": "Question Mark", "horloge": "Golden Clock",
    "maison": "Yellow House", "coeur": "Heart", "crane": "Skull", "de": "Golden Dice",
    "diamant": "Blue Diamond", "reapparaitre": "Rebirth", "robux": "Golden Robux", "burger": "Burger",
    "pizza": "Pizza", "chat": "Cat",
    # nouvelles (version 3.1)
    "reglages": "Settings 2", "cible": "Target", "ameliorer": "Golden Upgrade", "musique": "Music ON",
    "son": "Sound ON", "stats": "Stats", "repere": "Location Pin", "loupe": "Magnifying Glass",
    "banane": "Banana", "fusee": "Rocket", "cle": "Golden Key", "coffre": "Chest",
    "ticket": "Golden Ticket", "billets": "Green Cash", "sac": "Golden Shopping Bag", "ballon": "Balloon",
    "bouclier": "Shield", "info": "Info", "passer": "Skip", "plus": "Plus", "code": "Codes",
}
os.makedirs("icones", exist_ok=True)
for cle, nom in CHOIX.items():
    t = (glob.glob(os.path.join(PACK, "**", f"{nom} 1st Outline 256px.png"), recursive=True)
         or glob.glob(os.path.join(PACK, "**", f"{nom} Outline 256px.png"), recursive=True))
    if not t:
        sys.exit(f"introuvable : {nom}")
    shutil.copy(t[0], f"icones/{cle}.png")
print(len(CHOIX), "icônes copiées")
