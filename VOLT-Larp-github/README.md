# VOLT-Larp v2

**Lanceur optimisé pour GTA VI (fichiers Xbox Series) sur PC.**

VOLT-Larp pilote le moteur `larp.exe` (build Gimzzy) déjà présent dans ton dossier de jeu. Il ne contient **ni le jeu, ni le moteur** : il configure et optimise tout autour.

## Résultat

Sur RTX 5060 Ti 16 Go / Ryzen 5 7500F / 32 Go RAM :

- profil **Performance** + 1920×1080 + Series S + frame gen 2x
- **35 fps rendus → 71 fps affichés**, VRAM 9,0 / 14,9 Go
- après respiration du cache de shaders : **60 fps rendus**, 100 % du temps au-dessus de 40

## Fonctionnalités

- 🔍 Détection automatique du matériel (GPU, VRAM, RAM, CPU) et du profil adapté
- ⚡ 44 réglages graphiques appliqués : DLSS, Reflex, frame gen 2x, ombres RT, volumétriques, eau, reflets, détail des textures
- 🖼️ Textures (détail, budget VRAM, montées par image) et son (gain anti-craquement, réverbération)
- 💾 Cache de shaders et sauvegardes **partagés avec Gimzzy-Larp** : rien à recompiler, progression conservée
- 🛡️ Validation des réglages, sauvegarde avant écriture, les changements du menu F10 ne sont pas écrasés
- 🩺 Suite d'outils : benchmark, gestion des saves, déplacement du cache, choix du build larp, contrôle d'intégrité, mods
- 🖥️ Interface graphique optionnelle (`gui.cmd`)
- 📦 Générateur de zip propre pour diffusion (`publish.cmd`)

## Prérequis

- Windows 10/11 x64
- Carte **NVIDIA** avec driver récent (DLSS / Reflex)
- Les fichiers du jeu + un build **Gimzzy-Larp** (`bin\larp.exe`)
- Avoir lancé `play.cmd` de Gimzzy-Larp **une fois** (crée `%APPDATA%\GimzzyLarp\data\...\settings.ini` et le cache)
- SSD conseillé : le cache de shaders fait environ 5 Go

## Installation

1. Mets le dossier `VOLT-Larp\` **à côté de `Gimzzy-Larp\`**, dans le dossier du jeu.
2. Double-clique sur `doctor.cmd` → doit afficher `STATUS: OK - ready to launch`.
3. Double-clique sur `start.cmd` (menu texte) ou `gui.cmd` (interface graphique).
4. En jeu : **F9** panneau de performance, **F10** réglages, **F2** souris.

## Profils

| Profil | Upscaling | Frame gen | Usage |
|---|---|---|---|
| Performance | DLSS Performance | 2x | viser 40+ partout |
| Balanced | DLSS Balanced | 2x | un peu plus net, toujours léger |
| Quality | DLSS Quality | off | maximum de détail, peut passer sous 40 |

Réglage recommandé : **Performance + 1920×1080 + Series S**. Si tu as un crash `device removed` (code `-2147483645`) en Series X, passe en Series S. Les à-coups du début viennent de la compilation des shaders : laisse tourner quelques minutes.

## Fichiers

- `start.cmd` — lancement avec menu
- `gui.cmd` — interface graphique
- `toolbox.cmd` — benchmark / saves / cache / builds / intégrité / mods
- `publish.cmd` — zip propre + SHA256 dans `dist\`
- `doctor.cmd`, `restore.cmd`
- `config\launcher.ini`, `config\presets.ini`, `config\pc-profile.ini`
- `bin\` — scripts PowerShell

Documentation complète : `README.txt`. Message Discord prêt à l'emploi : `DISCORD.txt`.

## Licence

Basé sur larp (build Gimzzy, GPL-3.0-or-later) — merci aux auteurs d'origine. Ce dépôt ne contient que le lanceur et sa configuration, aucun fichier du jeu ni binaire du moteur.
