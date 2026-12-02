# Camra's Tool — DMA Speedtest

Speedtest, diagnostic et flash de cartes DMA (FT601 / LeechCore) pour Windows 10/11 64 bits. Interface FR/EN.

**Télécharger** : **[Camras-Tool-Lanceur.exe](https://github.com/camraa/dma/releases/latest/download/Camras-Tool-Lanceur.exe)** (conseillé : garde l'outil à jour tout seul) · [Camras-Tool.exe](https://github.com/camraa/dma/releases/latest/download/Camras-Tool.exe) (l'outil seul). Toutes les apps : https://camraa.github.io

## Compiler
Visual Studio avec le développement C++ (MSVC x64 et SDK Windows), puis :
- `build.bat` : `out\Camra's Tool.exe`
- `make_dist.bat` : paquet client `dist\Camras-Tool-1.4.2.zip`

## Tests
`Camra's Tool.exe --test --data=DOSSIER` : tests sans carte (simulation), résultat dans `DOSSIER\tests.txt`, code de sortie = nombre d'échecs. Lancés par GitHub à chaque modification.

## Lanceur
`Camras-Tool-Lanceur.exe` lance Camra's Tool ; si une version plus récente est publiée, il affiche « Mise à jour disponible » et propose de la télécharger (empreinte SHA-256 vérifiée, jamais de retour à une version plus ancienne). Il se met à jour lui-même et crée les raccourcis au premier lancement. `version.json`, joint à chaque version par `tools/version.ps1`, contient la version, les empreintes et les nouveautés lues dans `NOTES.md`. L'application, les réglages et l'historique sont dans `%LOCALAPPDATA%\CamrasTool\app`.

## Mises à jour signées
Sans signature, un compte GitHub piraté suffirait à publier un exe et son empreinte : le lanceur l'installerait.
Avec la signature, `version.json` (qui contient les empreintes) doit être signé par la clé privée de l'éditeur,
qui reste sur son PC (ECDSA P-256, vérifiée par Windows). Tant que `src/update_key.h` est vide, rien ne change.
1. Une seule fois : `tools\signature.ps1 -NouvelleCle` (clé privée dans `%APPDATA%\CamrasTool-publication` :
   **en garder une copie de secours**), puis commit de `src\update_key.h`.
2. Publier la version comme d'habitude (tag `vX.Y.Z`) ; les versions installées avant n'exigent pas encore de signature.
3. Après la publication : `tools\signature.ps1 -Ver X.Y.Z` ajoute `version.json.sig` à la Release.
   Sans ce fichier, la nouvelle version est ignorée par les applications et lanceurs qui ont la clé.

## Organisation
- `src/` : application (Dear ImGui + DirectX 11)
  - `leech.cpp` LeechCore et simulation · `bench.cpp` mesures, stabilité, historique · `diag.cpp` diagnostic
  - `sysinfo.cpp` USB et pilotes · `firmware.cpp` OpenOCD/CH347 · `pages.cpp` onglets · `ui.h` thème
- `resources/` : DLL et kit intégrés à l'exe (OpenOCD, bitstreams, pilotes), à ne pas modifier
- `tools/pack.cpp` : compression du kit
- `tools/signature.ps1` : clé et signature des mises à jour (voir plus haut)
- `tools/sauvegarde.ps1 -Dest DOSSIER` : copie du code sur un autre disque
- `docs/` : page de téléchargement (GitHub Pages)
- `dist_files/` : textes livrés aux clients

## Options de lancement
`--sim` `--en` `--light` `--page=0..7` `--mode=0..4` `--autostart` `--diag` `--noconnect` `--nocard` `--algos` `--selftest` `--guide` `--cable` `--data=DOSSIER`

## Licence
Copyright (C) 2026 1sfk. Le code de Camra's Tool (`src/`, `tools/`, scripts) est sous [GNU GPL version 3](LICENSE).

La GPL ne s'applique pas aux composants tiers de `resources/` et `third_party/` : chacun garde sa propre licence. Les fichiers FTDI, WCH et Microsoft sont propriétaires. Voir [LICENCES-TIERCES.txt](dist_files/LICENCES-TIERCES.txt).
