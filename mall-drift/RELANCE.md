# 🚀 Relance de Golden Mall Drift : le plan pour lui donner une seconde vie

Tout ce qui est dans le jeu est déjà fait (voir la liste en bas). Ce fichier, c'est **ce que toi tu fais**
autour du jeu pour ramener des joueurs, dans l'ordre.

---

## 1. Le jour de la mise à jour (30 minutes)

1. **Studio** : ouvre `GoldenMallDrift.rbxlx` → **Fichier → Paramètres de l'expérience → Sécurité** :
   - « Accès Studio aux services d'API » : **activé**
   - « Autoriser les API Mesh / Image » : **activé** (sinon les icônes deviennent des emojis)
   - **Enregistrer**, puis **Fichier → Publier sur Roblox** (sur l'expérience existante).
2. **Badges** (5 min, gratuit jusqu'à 5 badges par jour) : create.roblox.com → ton expérience →
   **Engagement → Badges → Créer**. Crée Bienvenue, Premier drift, Niveau 5, Niveau 10, Niveau 20,
   Avec un ami, Code (une icône de `icones/` convient). Colle les numéros dans `Config.Badges`
   (`src/ReplicatedStorage/KartConfig.luau`), relance `python3 outils/make_place.py src GoldenMallDrift.rbxlx`, republie.
3. **Titre du jeu** pendant 2 semaines (Creator Hub → Configurer → Infos de base) :

   | Langue | Titre |
   |---|---|
   | Français | [MISE À JOUR] Mall Drift (Go Kart) 🎟️ CODES |
   | English | [UPDATE] Mall Drift (Go Kart) 🎟️ CODES |
   | Español | [ACTUALIZACIÓN] Mall Drift (Go Kart) 🎟️ CÓDIGOS |

   Les tags [UPDATE] et CODES font cliquer : les joueurs Roblox cherchent les jeux à codes.
   Après 2 semaines, remets le titre normal (garder [UPDATE] trop longtemps fait perdre confiance).
4. **Début de la description** : ajoute ces lignes TOUT EN HAUT (au-dessus du texte de `PAGE_DU_JEU.md`) :

   **Français**
   ```
   🆕 MISE À JOUR : codes cadeaux, bonus des amis, top 3 de la semaine, badges !
   🎟️ CODES : DRIFT · GOLDEN · DUBAI · NOEL (jusqu'au 6 janvier)
   👥 +10 % de pièces par ami dans ton serveur !
   ```
   **English**
   ```
   🆕 UPDATE: gift codes, friend bonus, weekly top 3, badges!
   🎟️ CODES: DRIFT · GOLDEN · DUBAI · NOEL (until January 6)
   👥 +10% coins for every friend in your server!
   ```
   **Español**
   ```
   🆕 ACTUALIZACIÓN: códigos de regalo, bonus de amigos, top 3 semanal, ¡insignias!
   🎟️ CÓDIGOS: DRIFT · GOLDEN · DUBAI · NOEL (hasta el 6 de enero)
   👥 ¡+10 % de monedas por cada amigo en tu servidor!
   ```
5. **Nouvelle icône + 3 miniatures** : la miniature compte plus que tout pour le clic.
   Une image avec un kart en plein drift, de la fumée, l'or du mall, et un gros texte « UPDATE ! » ou « CODES ! »
   en haut à droite. Mets la plus forte en 1re position.

---

## 2. TikTok / YouTube Shorts (le moteur gratuit)

Tu fais déjà des vidéos : c'est ta meilleure arme. **1 vidéo par jour pendant 14 jours.**

| Jour | Idée de vidéo (15 à 30 s, format vertical) |
|---|---|
| 1 | « Le jeu Roblox de drift dans un mall revient avec une MISE À JOUR » + les 3 codes à l'écran |
| 2 | Le plus gros drift possible autour de la fontaine (Mode Tournage, touche P) |
| 3 | Police vs Fugitifs : une évasion de justesse filmée en plan cinéma |
| 4 | « Ce code donne 1 000 pièces » (NOEL) : le montrer en jeu, du menu au garage |
| 5 | Le kart le plus rapide contre le plus lent : qui gagne ? |
| 6 | ASMR kart : juste les sons du moteur et des pneus dans le mall (ça marche très fort) |
| 7 | « Je deviens N°1 de la semaine » : le titre doré au-dessus de la tête |
| 8-14 | Refais les 3 vidéos qui ont le mieux marché, avec un angle différent |

**Toujours** : le nom du jeu écrit à l'écran, « lien en bio », et un code en fin de vidéo.
Crée un **nouveau code par vidéo qui marche** (ex. `TIKTOK1`) dans `Config.Codes` : les joueurs reviennent pour l'essayer.

---

## 3. Publicité Roblox (petit budget, au bon moment)

- create.roblox.com → **Publicités** → **Sponsoriser l'expérience**.
- Commence à **5 à 10 € par jour pendant 3 jours**, dès la mise à jour publiée.
- Regarde la page **Statistiques** : si le **temps de jeu moyen dépasse 8 minutes** et que les joueurs reviennent
  le lendemain (rétention J1 > 10 %), augmente. Sinon, arrête et améliore d'abord le début du jeu.
- Ne paie jamais de pub tant que les badges et les icônes ne sont pas vérifiés en ligne.

---

## 4. Faire revenir les joueurs (chaque semaine)

- **Le lundi** : le classement de la semaine repart à zéro. Poste une vidéo du N°1 de la semaine.
- **Toutes les 2 semaines** : une petite mise à jour (un kart, une traînée, un circuit) + change
  `Config.Nouveautes.Version` et ses lignes → les joueurs qui reviennent voient la fenêtre « Nouveautés ».
- **Les fêtes** : Noël est déjà dans le jeu jusqu'au 6 janvier. Prépare la suivante (Saint-Valentin : traînée de cœurs
  en promo, code `LOVE`).
- **Groupe Roblox** : crée un groupe, mets son numéro dans `Config.Cadeaux.GroupeId` → la carte « Rejoins le groupe »
  (500 💰) apparaît. Les membres du groupe reçoivent tes annonces.

---

## 5. Ce qu'il faut surveiller (create.roblox.com → Statistiques, repères approximatifs)

| Chiffre | Bon | À travailler |
|---|---|---|
| Temps de jeu moyen | > 10 min | < 5 min : le début ennuie |
| Rétention J1 | > 12 % | < 6 % : pas assez de raisons de revenir |
| Taux de paiement (payeurs / joueurs) | > 1,5 % | < 0,5 % : offres mal placées ou trop chères |
| Entonnoir du tuto | > 70 % finissent | < 50 % : tuto trop long |

---

## ✅ Ce qui est déjà dans le jeu (mise à jour « v2-relance »)

- Icônes du Free Icon Pack v3.1 **dessinées dans le jeu** : tout le monde les voit (plus de carrés gris)
- 🎟️ Codes cadeaux (DRIFT, GOLDEN, DUBAI, NOEL)
- 👥 +10 % de pièces par ami présent (4 au plus)
- 🏅 7 badges (à créer sur create.roblox.com)
- 🏆 Titre doré « N°1 / N°2 / N°3 DE LA SEMAINE » au-dessus de la tête
- 🆕 Fenêtre « Nouveautés » pour les joueurs qui reviennent
- 🎁 Pack de démarrage proposé une seule fois au bon moment
- 💰 « Il te manque X 💰 » au garage avec le pack de pièces conseillé
