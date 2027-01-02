# Interface de Mall Drift : le système commun (Figma)

Fichier Figma : **Mall Drift – UI** (https://www.figma.com/design/2CWBxV2ALcV5C1W4oMb27c)
- Page **Système** : palette, typographie, composants Bouton, Bouton rond, Pastille, Panneau, règles d'écran.
- Page **Écrans** : maquettes des écrans refaits (d'abord le HUD de course sur téléphone).

## Palette (à utiliser partout dans le code, à la place des dizaines de nuances actuelles)
| Nom | RGB | Usage |
|---|---|---|
| fond/900 | 10, 10, 14 | fond des menus plein écran |
| surface/800 | 24, 24, 32 | panneaux (transparence 0,08) |
| surface/700 | 36, 36, 46 | cartes, bouton secondaire |
| bord/600 | 58, 58, 72 | contours fins |
| or/500 | 255, 208, 80 | accent : titres, prix, bouton principal (remplace 255,220,90 / 255,205,70 / 255,215,80 / 255,200,60 / 255,200,40) |
| or/300 | 255, 229, 154 | or clair, survol |
| rouge/500 | 225, 30, 45 | DRIFT, danger, soldes |
| vert/400 | 124, 242, 154 | succès, gain, EN LIGNE |
| bleu/400 | 110, 198, 255 | info, police |
| rose/400 | 255, 90, 200 | exclusif, VIP |
| texte/100 | 242, 242, 247 | texte principal |
| texte/400 | 166, 166, 184 | texte secondaire |

## Typographie
- Titres, boutons, chiffres : **FredokaOne** (Titre XL 44, Titre 30, Sous-titre 20, Bouton 18).
- Textes : **GothamMedium / GothamBold** (Corps 14, Petit 11). Dans Figma : Montserrat, son équivalent.

## Règles d'écran
1. Zone sûre : rien à moins de 24 px des bords, rien sous les boutons Roblox en haut à gauche (0–260 × 0–64 sur téléphone).
2. Bouton tactile : 44 px minimum ; aucun texte sous ou sur un bouton.
3. Un seul Titre XL par écran ; chiffres du HUD en FredokaOne avec contour noir 2 px.
4. L'or guide (action conseillée), le rouge pousse (DRIFT, soldes), le reste est neutre.
5. Textes longs : passage à la ligne dans un Panneau, jamais coupés par le bord de l'écran.
