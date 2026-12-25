# 🎬 Vidéos TikTok de Mall Drift (même format que Car Wash)

- plans de **5 s du vrai jeu**, plein écran **1080 × 1920, 60 images/s**, rendus plus nets (accentuation, couleurs un peu plus vives) ;
- **voix off** qui raconte une petite histoire ;
- **sous-titres mot à mot** en gros (jaune ; rouge pour `**mot**`, vert pour `++mot++`) ;
- **pastilles** : lieu (`📍 DUBAÏ`), gains (`+200 💰` avec la vraie icône des pièces du jeu) ;
- **carte de fin** : fond flou, icône du jeu, **MALL DRIFT**, **GRATUIT SUR ROBLOX**.

## Les étapes

1. **Filmer les plans** : colle `PROMPT_PLANS_A_FILMER.md` dans la conversation qui contrôle Roblox Studio.
   Mets les 30 fichiers (dossiers A à F, tous ensemble) dans `tiktok/plans/` (noms exacts : `drone-mall.mp4`, `drift-fontaine.mp4`…).
2. **Installer la voix** (une seule fois) :
   ```
   pip install kokoro-onnx soundfile pillow
   ```
   puis télécharge `kokoro-v1.0.onnx` et `voices-v1.0.bin` depuis
   https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0 et mets-les dans `tiktok/voix/`.
3. **Monter** (depuis le dossier `mall-drift`) :
   ```
   python3 tiktok/montage.py tiktok/histoires/1_pilote_interdit_fr.json tiktok/videos/1_pilote_interdit_fr.mp4
   ```

## Les histoires prêtes (`histoires/`)

| Fichier | Idée | Durée |
|---|---|---|
| `1_pilote_interdit_fr.json` | Le pilote qui drifte dans le mall interdit, finit N°1 et s'offre un kart en or ; code DRIFT | ~25 s |
| `1_forbidden_driver_en.json` | La même en anglais (voix d'homme) | ~25 s |
| `2_police_fugitifs_fr.json` | Une poursuite Police vs Fugitifs, du rez-de-chaussée au 1er étage | ~20 s |
| `3_code_secret_fr.json` | Le code NOEL (1 000 💰) : **à publier avant le 6 janvier** | ~13 s |

Pour en écrire une nouvelle : copie un fichier, change les phrases (`texte`), les plans (`clip`) et les pastilles.
Une musique libre de droits peut s'ajouter avec `"musique": "ma_musique.mp3"` (volume réglé à 12 %).

Voix : Kokoro (licence Apache 2.0). Police : Poppins (licence OFL, dans `polices/`).
