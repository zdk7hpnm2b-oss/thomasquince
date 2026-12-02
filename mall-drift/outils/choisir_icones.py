"""Copie les icônes choisies du pack (256 px, version « 1st Outline ») dans icones/."""
import glob, os, shutil, sys
PACK = sys.argv[1]
CHOIX = {
    # icônes du menu (déjà branchées)
    "garage": "Hammer", "roue": "Wheel", "magasin": "Golden Shopping Cart", "tuto": "Blue Book",
    "enligne": "Green Planet", "battle": "Fire", "cadeau": "Red Gift", "serie": "Golden Calendar",
    "amis": "Friend", "groupe": "4 Players", "pieces": "Golden Coin", "vip": "Crown",
    # nouvelles
    "trophee": "Golden Trophy", "medailleor": "Golden Medal", "medailleargent": "Silver Medal",
    "medaillebronze": "Bronze Medal", "etoile": "Golden Star", "cadenas": "Lock", "eclair": "Lighting",
    "attention": "Warning", "exclamation": "Exclamation Mark", "croix": "X", "valide": "Checkmark",
    "question": "Question Mark", "horloge": "Golden Clock", "maison": "Yellow House", "coeur": "Heart",
    "crane": "Skull", "de": "Golden Dice", "diamant": "Blue Diamond", "reapparaitre": "Rebirth",
    "robux": "Golden Robux", "burger": "Burger", "pizza": "Pizza", "chat": "Cat",
}
os.makedirs("icones", exist_ok=True)
for cle, nom in CHOIX.items():
    t = glob.glob(os.path.join(PACK, "**", f"{nom} 1st Outline 256px.png"), recursive=True)
    if not t:
        sys.exit(f"introuvable : {nom}")
    shutil.copy(t[0], f"icones/{cle}.png")
print(len(CHOIX), "icônes copiées")
