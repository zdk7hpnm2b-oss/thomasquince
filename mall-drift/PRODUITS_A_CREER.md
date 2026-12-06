# Produits à créer sur create.roblox.com — Golden Mall Drift

Tant qu'un numéro est à `0`, l'achat est **gratuit dans Studio** (pour tester) et **ne rapporte rien** en ligne.

## Comment faire (pour chaque ligne)

1. create.roblox.com → **Créations** → ton expérience **Golden Mall Drift** → **Monétisation** → **Produits pour développeurs** → **Créer**.
2. Mets **exactement le Nom** du tableau (les emojis, accents et majuscules ne comptent pas : « Traînée de feu », « traînée de feu » ou « 🔥 Traînée de feu » marchent tous), la **Description** et le **Prix**. Ajoute une image (les icônes du dossier `icones/` conviennent).
3. Enregistre. **C'est tout !** Le jeu retrouve tout seul chaque produit grâce à son nom au démarrage du serveur (message dans l'Output : « X produits Robux branchés automatiquement »).

Plus besoin de recopier les numéros. (La colonne « Où coller le numéro » ne sert que si tu veux forcer un numéro à la main : un numéro écrit dans `KartConfig.luau` reste prioritaire.)

⚠️ Une faute d'orthographe dans le nom = le produit n'est pas trouvé (l'achat dit alors « Ce produit n'est pas encore en vente »).

## 1. Le Pass VIP → un GAME PASS (pas un produit)

Monétisation → **Passes** → Créer. Il apparaît aussi dans l'onglet *Boutique* de la page du jeu.

| Nom | Prix | Description | Où coller le numéro |
|---|---|---|---|
| 👑 Pass VIP | R$ 299 | Pièces x2 à vie + 2 tours de roue gratuits par jour + titre 👑 VIP | `Config.GamePassVIP = …` |

## 2. Magasin — Offres

| Nom | Prix | Description | Où coller le numéro |
|---|---|---|---|
| 🦄 Kart Licorne Galaxie | R$ 399 | Le kart EXCLUSIF : arc-en-ciel animé, ailes néon, paillettes ! | `Config.Boutique` → ligne `Id = "KartGalaxie"` → `ProduitId` |
| 🏆 Méga pack Légende | R$ 799 | 10 000 💰 + Chrome miroir + Lave + traînée de Feu + 5 tours de roue | `Config.Boutique` → ligne `Id = "PackLegende"` → `ProduitId` |
| 🎁 Pack de démarrage | R$ 45 | 1 000 💰 + la peinture Or 24 carats + 2 tours de roue | `Config.Boutique` → ligne `Id = "PackDemarrage"` → `ProduitId` |

## 3. Magasin — Noël

*(visible du 1er décembre au 6 janvier ; à créer quand même maintenant)*

| Nom | Prix | Description | Où coller le numéro |
|---|---|---|---|
| 🎁 Pack Noël | R$ 249 | Le Traîneau de Noël + la traînée Flocons + la tenue de Noël du pilote | `Config.Boutique` → ligne `Id = "PackNoel"` → `ProduitId` |
| 🛷 Traîneau de Noël | R$ 199 | Patins dorés, clochettes et sac de cadeaux : le kart des fêtes ! | `Config.Boutique` → ligne `Id = "KartTraineau"` → `ProduitId` |
| ❄️ Traînée Flocons | R$ 79 | Des flocons de neige derrière ton kart | `Config.Boutique` → ligne `Id = "TraineeFlocons"` → `ProduitId` |
| 🎅 Tenue de Noël | R$ 49 | Bonnet et écharpe de Noël pour ton pilote | `Config.Boutique` → ligne `Id = "TenueNoel"` → `ProduitId` |

## 4. Magasin — Traînées

| Nom | Prix | Description | Où coller le numéro |
|---|---|---|---|
| 🔥 Traînée de feu | R$ 79 | Des flammes derrière ton kart | `Config.Boutique` → ligne `Id = "TraineeFeu"` → `ProduitId` |
| 🌈 Traînée arc-en-ciel | R$ 99 | Un arc-en-ciel qui te suit partout | `Config.Boutique` → ligne `Id = "TraineeArcEnCiel"` → `ProduitId` |
| ✨ Traînée d'étoiles | R$ 99 | Une pluie d'étoiles dorées | `Config.Boutique` → ligne `Id = "TraineeEtoiles"` → `ProduitId` |
| ⚡ Traînée éclair | R$ 69 | Des étincelles électriques bleues | `Config.Boutique` → ligne `Id = "TraineeEclair"` → `ProduitId` |
| 💖 Traînée de cœurs | R$ 59 | Des cœurs roses partout derrière toi | `Config.Boutique` → ligne `Id = "TraineeCoeurs"` → `ProduitId` |
| 🌌 Traînée galaxie | R$ 129 | Le cosmos derrière ton kart | `Config.Boutique` → ligne `Id = "TraineeGalaxie"` → `ProduitId` |

## 5. Magasin — Roue

| Nom | Prix | Description | Où coller le numéro |
|---|---|---|---|
| 🎡 3 tours de roue | R$ 49 | 3 tours de la roue des cadeaux | `Config.Boutique` → ligne `Id = "Tours3"` → `ProduitId` |
| 🎡 10 tours de roue | R$ 129 | 10 tours : le meilleur prix ! | `Config.Boutique` → ligne `Id = "Tours10"` → `ProduitId` |

## 6. Magasin — Pièces

| Nom | Prix | Description | Où coller le numéro |
|---|---|---|---|
| 💰 1 500 pièces | R$ 49 | Le Chariot Turbo tout de suite ! | `Config.Boutique` → ligne `Id = "Pieces1000"` → `ProduitId` |
| 💰 7 500 pièces | R$ 149 | Le Bolide Sport tout de suite ! | `Config.Boutique` → ligne `Id = "Pieces5000"` → `ProduitId` |
| 💰 30 000 pièces | R$ 449 | Le coffre géant : le Kart Pro Dubaï tout de suite ! | `Config.Boutique` → ligne `Id = "Pieces15000"` → `ProduitId` |

## 7. Peintures premium (garage)

| Nom | Prix | Description | Où coller le numéro |
|---|---|---|---|
| 🎨 Chrome miroir | R$ 49 | Peinture premium « Chrome miroir » pour ton kart, à vie | `Config.PeinturesPremium` → ligne `Nom = "Chrome miroir"` → `ProduitId` |
| 🎨 Or 24 carats | R$ 49 | Peinture premium « Or 24 carats » pour ton kart, à vie | `Config.PeinturesPremium` → ligne `Nom = "Or 24 carats"` → `ProduitId` |
| 🎨 Arc-en-ciel | R$ 99 | Peinture premium « Arc-en-ciel » pour ton kart, à vie | `Config.PeinturesPremium` → ligne `Nom = "Arc-en-ciel"` → `ProduitId` |
| 🎨 Rouge bonbon | R$ 29 | Peinture premium « Rouge bonbon » pour ton kart, à vie | `Config.PeinturesPremium` → ligne `Nom = "Rouge bonbon"` → `ProduitId` |
| 🎨 Cyan néon | R$ 39 | Peinture premium « Cyan néon » pour ton kart, à vie | `Config.PeinturesPremium` → ligne `Nom = "Cyan néon"` → `ProduitId` |
| 🎨 Vert toxique | R$ 39 | Peinture premium « Vert toxique » pour ton kart, à vie | `Config.PeinturesPremium` → ligne `Nom = "Vert toxique"` → `ProduitId` |
| 🎨 Licorne pastel | R$ 99 | Peinture premium « Licorne pastel » pour ton kart, à vie | `Config.PeinturesPremium` → ligne `Nom = "Licorne pastel"` → `ProduitId` |
| 🎨 Galaxie | R$ 79 | Peinture premium « Galaxie » pour ton kart, à vie | `Config.PeinturesPremium` → ligne `Nom = "Galaxie"` → `ProduitId` |
| 🎨 Lave | R$ 59 | Peinture premium « Lave » pour ton kart, à vie | `Config.PeinturesPremium` → ligne `Nom = "Lave"` → `ProduitId` |
| 🎨 Glace polaire | R$ 59 | Peinture premium « Glace polaire » pour ton kart, à vie | `Config.PeinturesPremium` → ligne `Nom = "Glace polaire"` → `ProduitId` |
| 🎨 Carbone | R$ 49 | Peinture premium « Carbone » pour ton kart, à vie | `Config.PeinturesPremium` → ligne `Nom = "Carbone"` → `ProduitId` |
| 🎨 Bonbon rose | R$ 39 | Peinture premium « Bonbon rose » pour ton kart, à vie | `Config.PeinturesPremium` → ligne `Nom = "Bonbon rose"` → `ProduitId` |

## 8. Produits spéciaux

| Nom | Prix | Description | Où coller le numéro |
|---|---|---|---|
| ⚡ Jackpot de la série | R$ 49 | Récupère tout de suite tous les cadeaux restants de ta série de 7 jours | `Config.Cadeaux.ProduitJackpot` |
| ⚡ Vengeance | R$ 25 | Reviens tout de suite dans la manche en ligne après ton arrestation | `Config.Partie.ProduitVengeance` |

## 9. Karts exclusifs dans le garage

Rien à créer en plus : les karts **Licorne Galaxie** et **Traîneau de Noël** du garage utilisent automatiquement les produits « 🦄 Kart Licorne Galaxie » et « 🛷 Traîneau de Noël » du magasin.

## À activer aussi (sans code)

- **Serveurs privés** : Monétisation → Serveurs privés → activer, prix conseillé **R$ 100 / mois**.
- **Groupe Roblox** : crée le groupe du jeu, puis mets son numéro dans `Config.Cadeaux.GroupeId` (bonus de 500 💰 pour l'avoir rejoint).
- Les **prix affichés** dans le jeu se mettent à jour tout seuls depuis Roblox dès que le numéro est rempli.
