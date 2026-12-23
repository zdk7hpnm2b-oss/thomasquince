# 🧽 Lavage à domicile — prototype Roblox

Tu laves les voitures des particuliers, chez eux. Plus la voiture est propre, meilleure est la note. Plus ta réputation monte, plus tes clients sont riches.

## ⚡ Jouer dans Studio (1 minute)

1. Télécharge **[`LavageDomicile.rbxlx`](LavageDomicile.rbxlx)**.
2. **Double-clique** dessus : Roblox Studio l'ouvre.
3. Clique sur **Play** ▶️.

## 🎮 Commandes

| Action | Ordinateur | Téléphone | Manette |
|---|---|---|---|
| Laver | maintenir le clic gauche | bouton LAVER | R2 |
| Étape suivante (dès 60 %) | F | bouton vert | X |
| Boutique | B | bouton bleu | Y |

## 🔧 Modifier le jeu

Tous les réglages (quartiers, voitures, prix, notes, textes) sont dans `src/ReplicatedStorage/Config.luau`.
Pour refabriquer le fichier Studio :

    python3 outils/make_place.py src LavageDomicile.rbxlx

| Fichier | Rôle |
|---|---|
| `Config.luau` | Réglages |
| `Fabrique.luau` | Construit voitures, saleté, maisons, camionnette |
| `Serveur.server.luau` | Clients, lavage, notes, argent, sauvegarde |
| `Joueur.client.luau` | Vue, outil en main, écran |

## 🚀 Publier

1. **Fichier → Publier sur Roblox** → *Créer une nouvelle expérience*. ⚠️ Ne choisis pas un jeu existant : il serait remplacé.
2. **Paramètres du jeu → Sécurité** → active l'accès Studio aux services d'API (sauvegardes).
3. **Paramètres du jeu → Places** → **8 joueurs maximum** (il y a 8 terrains).
4. Laisse le jeu en **Privé** jusqu'à la fin des tests.
