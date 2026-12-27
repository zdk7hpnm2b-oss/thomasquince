# Night Tow

Jeu Roblox original : une dépanneuse, la nuit, des voitures abandonnées… et certaines sont vivantes.

- **Jouer / tester** : ouvre `NightTow.rbxlx` dans Roblox Studio, puis F5.
- **Réglages** : tout est dans `src/shared/Config.luau`.
- **Vérifier et reconstruire** : `outils/verifier.sh` (types, tests, puis `NightTow.rbxlx`).
- **Revoir les anciens jeux** : `outils/recuperer-reference.sh` recrée `reference/`.

## Avancement
- [x] 1. Projet, Config, carte simple, dépanneuse (validé)
- [x] 2. Voitures abandonnées, treuil, remorquage, livraison (validé : conduire et remorquer est amusant)
- [x] 3. Argent, améliorations, interface, sauvegarde (à tester dans Studio)
- [ ] 4 à 10. Voir le cahier des charges

## Ce qu'on reprend des anciens jeux
| Étape | Module d'origine | Quoi |
|---|---|---|
| 1 | Mall Drift, KartController | vitesse découpée en avant / côté, volant progressif, caméra, flèches et pédales tactiles |
| 1 | Mall Drift, KartBuilder | un seul bloc physique sans frottement, `AlignOrientation`, siège qu'on ne prend pas en touchant |
| 1 | Mall Drift, MallDriftServer | `asseoir` avec plusieurs essais, conduite donnée au propriétaire |
| 1 | Car Wash, Config et Ecran | réglages au même endroit, version à l'écran, encoche et barre du haut |
| 3 | Mall Drift, MallDriftServer | `UpdateAsync` avec verrou de session, 3 essais, sauvegarde toutes les 2 min |
| 5 | Mall Drift, Tutoriel ; Car Wash, Guide | apprendre en conduisant, un seul conseil à la fois |
| 6 | Car Wash, Bonus et Progres | missions, amis, album, voitures rares, badges, semaine |
| 7 | Car Wash, Langue ; Mall Drift, Statistiques | langue du compte, entonnoir, gains regroupés chaque minute |
| 7 | Car Wash, Serveur | reçus gardés, distance et fréquence des actions |
| 8 | Mall Drift, Graphismes | Beau / Fluide / Automatique, lumières proches seulement, travail par paquets |

## Ce qu'on évite
| Vu dans | Problème | Ici |
|---|---|---|
| MallDriftServer (4 387 lignes) | script géant | 400 lignes maximum par module |
| MallDriftServer, `sauvegarder` | `return true` même si le verrou a bloqué l'écriture, donc achat validé sans être enregistré | « réussi » seulement si c'est écrit |
| Car Wash, `ecrire` | `SetAsync` sans verrou | `UpdateAsync` avec verrou |
| Car Wash, `ProcessReceipt` | seuls les 60 derniers reçus sont gardés | à traiter à l'étape 7 |
| Mall Drift, Ecran | `Tactile()` change selon le dernier appui | décidé une fois au démarrage |
| Mall Drift, caméra | un objet qu'on traverse peut cacher le mur derrière lui | seuls les objets solides comptent |
| Mall Drift | streaming coupé, 140 à 220 personnages, 32 produits | streaming activé, 10 au plus, 5 produits |
