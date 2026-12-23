# 🧽 Garage mystère — prototype Roblox

Chaque voiture arrive couverte de boue. Nettoie-la pour découvrir laquelle c'est, puis vends-la ou expose-la pour agrandir ton garage.

## ⚡ Méthode rapide (1 minute) : le fichier tout prêt

1. Télécharge **[`GarageMystere.rbxlx`](GarageMystere.rbxlx)** (sur GitHub : ouvre le fichier, puis bouton **Télécharger** ⬇️).
2. **Double-clique** dessus : Roblox Studio l'ouvre (ou **Fichier > Ouvrir depuis un fichier**).
3. Clique sur **Play** ▶️.

Le script est déjà rangé au bon endroit. Pour garder la progression, suis l'étape 1 de [`PUBLICATION.md`](PUBLICATION.md).

## 🎮 Commandes

- **Passer la souris** sur la boue (ou la toucher sur téléphone) : nettoyer
- **E** : vendre la voiture, ou acheter une amélioration
- **F** : exposer la voiture

## 🔧 Modifier le jeu

Les réglages (voitures, chances, prix) sont en haut de `src/ServerScriptService/GarageMystere.server.luau`.
Pour refabriquer le fichier Studio :

    python3 outils/make_place.py src GarageMystere.rbxlx
