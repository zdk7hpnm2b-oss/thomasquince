# Prompts pour les icônes manquantes

Ces icônes n'ont pas d'équivalent dans le Free Icon Pack. Les prompts ci-dessous servent à les générer dans le même style, en planches de 16 (grille 4×4).

## Comment s'en servir

1. **Joins `reference_style.png` à chaque génération** (16 icônes du pack). Choisis « image de référence de style » ou « style reference » si l'outil le propose. Sans référence, aucun générateur ne copie fidèlement le style.
2. Colle le **bloc STYLE** puis le **bloc de la planche**.
3. Génère en carré, au moins 2048×2048 (chaque case fait alors au moins 512 px).
4. Découpe la planche en 16 cases, détoure le fond (fond transparent), puis redimensionne chaque icône en **256×256**. Garde une marge d'environ 8 % autour de l'icône, comme dans le pack.
5. Mets les PNG dans `icones/` avec le nom de fichier indiqué. Ajoute la clé dans `Config.Icones` et l'emoji dans `Config.IconeDeLEmoji` (KartConfig.luau). Relance ensuite `outils/envoyer_icones.py`, après y avoir ajouté la ligne `"nomfichier": "Cle"`.

> Licence du pack : tu peux utiliser ses icônes dans ton jeu, même payant. Tu ne peux pas les revendre, ni en faire un pack d'icônes. Les icônes générées « dans le style » sont pour ton jeu uniquement : ne les vends pas comme pack.

---

## BLOC STYLE (à coller en premier, à chaque fois)

```
A 4x4 grid sprite sheet of 16 separate mobile game UI icons, in EXACTLY the same art style as the attached reference image.
Style rules (match the reference precisely):
- chunky, cute, slightly chubby 3/4-view objects with visible side thickness/depth, like premium Roblox / mobile simulator game icons
- faceted "low-poly" flat shading: every surface is split into 2–3 hard-edged flat color planes (light top-left face, mid tone, darker shadow face on the bottom-right), NO soft gradients, NO texture, NO noise
- a very thick, uniform, dark navy outline around the whole silhouette, color #040435, about 6% of the icon width, with rounded joins; no inner black lines, inner edges are drawn only by color changes
- small sharp white glint highlights (thin pointed triangle/sliver shapes) on the upper-left edges
- light always coming from the top-left
- saturated candy palette taken from the reference: gold #F8C018 / #F8A018, orange #F87820, raspberry red #E82858, sky blue #30A8F8, teal #48A0C0 / #287080, green #40C048, white #FFFFFF
- simple readable silhouettes that still read at 32 px, no text, no letters, no numbers unless asked
- each icon centered in its own cell with generous empty padding, nothing touching or overlapping between cells
- pure flat white background (#FFFFFF), no shadows on the ground, no frames, no cell borders, no labels
```

---

## PLANCHE 1 — Course & Police  (16 icônes)

```
Icons, left to right, top to bottom:
1. a chubby police car seen 3/4 front, blue and white body, red-and-blue light bar on the roof (file: police)
2. a round police siren beacon light, red dome with a white glint, small light rays (file: sirene)
3. a cartoon running sneaker with small speed lines behind it, for "runaway" (file: fugitif)
4. a waving checkered racing flag on a short pole, black-and-white checks but outlined in navy (file: entrainement)
5. a small cute go-kart seen 3/4 front, gold body, big round tires (file: kart)
6. a racing helmet, red with a gold stripe and a blue visor (file: casque)
7. a chunky steering wheel, dark teal rim with gold center (file: volant)
8. a speedometer gauge with the needle in the red zone (file: compteur)
9. a blue nitro bottle with a gold cap and small wind puffs, for "boost" (file: nitro)
10. a white-and-light-blue wind gust swirl, three curled puffs (file: vent)
11. an orange-and-yellow comic crash burst star with jagged spikes (file: choc)
12. a red-and-white striped road barrier on two legs (file: barriere)
13. a pair of silver handcuffs, slightly open (file: menottes)
14. a gold police star badge (6-pointed sheriff star) with a blue center gem (file: insigne)
15. two crossed swords with gold hilts (file: duel)
16. a satellite radar dish with three signal arcs (file: radar)
```

## PLANCHE 2 — Noël & Exclusifs  (16 icônes)

```
Icons, left to right, top to bottom:
1. a chubby Christmas tree, faceted green layers, gold star on top, red and gold ball ornaments (file: sapin)
2. a Santa hat, red with a white fur rim and white pompom (file: bonnet)
3. a gold-and-red Christmas sleigh with curled gold runners (file: traineau)
4. a big six-branch snowflake, ice blue and white facets (file: flocon)
5. a candy cane, red-and-white stripes (file: sucredorge)
6. a gold Christmas bell with a red bow (file: cloche)
7. a gingerbread man with white icing details (file: biscuit)
8. a snow globe with a tiny tree inside, gold base (file: boule)
9. a cute unicorn head in profile, white with a gold horn and a rainbow mane (file: licorne)
10. a chunky rainbow arc with two little white clouds at its feet (file: arcenciel)
11. a purple-and-blue galaxy spiral with tiny white stars (file: galaxie)
12. a cluster of three gold sparkles / four-point stars (file: paillettes)
13. a cute round robot head, teal metal, glowing blue eyes, small antenna (file: robot)
14. a paint palette with red, blue, gold and green paint blobs and a brush (file: peinture)
15. a party popper cone shooting confetti and streamers (file: fete)
16. a dark navy broken heart split in two, for "lost life" (file: viperdue)
```

## PLANCHE 3 — Menu, réglages & ambiance  (16 icônes)

```
Icons, left to right, top to bottom:
1. a notification bell, gold, with a small red dot badge (file: notif)
2. a camera, teal body with a big blue lens (file: photo)
3. a movie clapperboard / video camera, for "replay" (file: video)
4. a game controller, teal with red and gold buttons (file: manette)
5. a pair of big cartoon eyes looking to the side, for "preview / look" (file: regarder)
6. a cool smiling face with sunglasses, gold face (file: cool)
7. a dizzy face with spiral eyes, gold face (file: etourdi)
8. a laughing face with tears of joy, gold face (file: rire)
9. a red-and-white stop sign octagon with a white bar, no text (file: interdit)
10. a red record dot inside a white circle, for "live" (file: direct)
11. a raised open hand, gold, for "stop / wait" (file: main)
12. a smiling sun with short triangular rays (file: soleil)
13. a crescent moon with a small star (file: lune)
14. a single blue water drop (file: goutte)
15. a pink frosted donut with sprinkles (file: donut)
16. an ice-cream cone with two scoops, pink and white (file: glace)
```

---

## Astuces pour que ce soit « hyper fidèle »

- **Une planche à la fois**, toujours avec la même image de référence. Si une planche sort bien, joins-la aussi comme référence pour les suivantes.
- Si le contour est trop fin ou noir pur, ajoute : `outline must be THICK dark navy #040435, never pure black, never thin`.
- Si l'outil fait des dégradés, ajoute : `cel-shaded flat facets only, zero gradients, zero airbrush`.
- Si l'outil met du texte, ajoute : `absolutely no text, no letters, no watermark`.
- Pour refaire une seule icône ratée, demande une planche 1×1 avec la même description.
- Vérifie chaque icône **en 32 px** (taille réelle à l'écran sur téléphone). Si tu ne la reconnais pas, simplifie la description.
