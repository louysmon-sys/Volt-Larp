================================================================
  VOLT-Larp  -  lanceur personnalise pour GTA VI (fichiers Xbox)
  Cree le 2026-12-06 pour cette installation et ce PC.
================================================================

1. OU IL EST / COMMENT LANCER
----------------------------------------------------------------
Dossier :
  ...\GTA6.Xbox.v1.0.2.1-CYBERLEEK\VOLT-Larp\

Fichiers a double-cliquer :
  start.cmd    -> lance le jeu (menu de reglages rapide)
  gui.cmd      -> interface graphique v2 (profil, resolution, boutons, log)
  toolbox.cmd  -> suite d'outils v2 (benchmark, saves, cache, builds, mods)
  publish.cmd  -> genere un zip propre a partager sur Discord
  doctor.cmd   -> diagnostic : materiel, moteur, jeu, sauvegardes, cache
  restore.cmd  -> restaure le dernier settings.ini sauvegarde

Le lanceur reutilise le moteur deja installe :
  ..\Gimzzy-Larp\bin\larp.exe
Il ne copie ni ne modifie le jeu, et partage avec Gimzzy-Larp :
  - le cache de shaders  (donc pas de recompilation, pas de longs chargements)
  - les sauvegardes et le dossier data dans %APPDATA%\GimzzyLarp
  - les meme entrées/sorties et le meme menu F10 dans le jeu


2. CE QUI EST OPTIMISE POUR TON PC
----------------------------------------------------------------
Materiel detecte :
  RTX 5060 Ti (16 Go), Ryzen 5 7500F (12 threads), 32 Go RAM, ecran 1440p

Actions automatiques :
  - profil "balanced" choisi par detection (DLSS Balanced = 1487x836 internes
    pour une sortie 1440p) ;
  - generation d'images DLSS 2x : le compteur F9 affiche environ le double
    des images reellement rendues (ex. 30 rendues -> 60 affichees) ;
  - plafond a 60 FPS (donc toute valeur >= 40 atteinte est conservee) ;
  - Reflex active (latence souris/manette plus faible) ;
  - aucun effet n'est plus lourd que les reglages d'origine du jeu : reflets,
    ombres RT, eau, particules et eclairoge restent au plus egaux aux
    valeurs console, avec un net gain de temps GPU ;
  - texture detail = full, budget VRAM = default (16 Go suffisent largement),
    10 montées de texture par image (moins de textures floues, cout minime) ;
  - son : gain 1 (anti-craquement), reverberation conservee ;
  - 8 threads d'enregistrement (defaut larp) ; passer a 5 si le jeu se fige ;
  - ombres RT, volumetriques, reflets d'eau, tessellation et distance de
    detail ajustes selon le profil ;
  - tous les fichiers de configuration sont verifies avant lancement :
    une valeur invalide arrete le jeu avec un message clair au lieu de planter.


3. PROFILS DE QUALITE
----------------------------------------------------------------
Dans le menu de start.cmd (ou config\launcher.ini) :

  performance  Priorite FPS. DLSS Performance (1280x720 internes) + frame gen 2x.
               Le plus sur pour rester au-dessus de 40 FPS en pleine ville.
  balanced     Recommande ici. DLSS Balanced + frame gen 2x, effets legers.
  quality      DLSS Quality + effets au maximum, frame gen desactivee.
               Peut passer sous 40 FPS sur cette carte.

Si le scintillement du HUD ou des ombres genere par le frame gen vous gene :
  F10 -> Frame generation -> off  (change valable jusqu'au prochain lancement)
  ou editez frame_generation dans config\presets.ini puis relancez.

Changement de profil : le nouveau settings.ini est ecrit avec une sauvegarde
dans VOLT-Larp\backup\, puis plus rien n'est touche tant que le profil ne
change pas. Les reglages modifies dans le menu F10 du jeu sont donc gardes.


4. TOUCHES DANS LE JEU
----------------------------------------------------------------
  F9   panneau de performance (FPS, temps d'image, memoire VRAM)
  F10  menu des reglages (upscaler, frame generation, plein ecran, Reflex)
  F2   libere / reprend le pointeur souris

Si le panneau F9 affiche moins de 40 FPS :
  1) relance start.cmd et choisis "Performance" ;
  2) ou dans F10 -> Frame generation -> 2x (la RTX 5060 Ti le supporte).
     Cela affiche environ le double de FPS, avec un leger scintillement
     possible du HUD et des ombres (defaut connu du build).

Si le jeu se fige par moments dans les zones chargees :
  config\launcher.ini -> [launch] recording_threads = 5

Si la VRAM sature (rangee memoire du panneau F9) :
  config\launcher.ini -> [textures] detail = 1 level down
  ou budget = 5000


4b. SUITE V2 - LES OUTILS (toolbox.cmd)
----------------------------------------------------------------
Le menu "Toolbox" contient six modules :

  1. BENCHMARK : lit les FPS dans le titre de la fenêtre du jeu pendant
     N secondes (45 par defaut), calcule moyenne, 1% low, min/max, le
     pourcentage de temps au-dessus de 40, et recommande un profil.
     Rapport ecrit dans logs\benchmark-<date>.txt.
     NOTE : le titre affiche les FPS RENDUS, avant generation d'images.
  2. SAVES : liste les dossiers de sauvegarde avec dates et tailles,
     backup horodate dans VOLT-Larp\saves\, restauration du dernier
     backup (avec backup de secours avant ecriture).
  3. CACHE : taille et nombre de fichiers du cache de shaders, espace
     libre, et deplacement sur un autre disque avec robocopy + mise a
     jour de cache-dir.txt. A faire jeu ferme.
  4. ENGINES : detecte tous les builds larp present sur le PC
     (Gimzzy-Larp, larp, larp-amd-fix, ...) et permet de choisir celui
     que start.cmd utilisera. Choix note dans config\installs.ini.
     Entree "C" dans le menu pour revenir au moteur auto.
  5. INTEGRITE : verifie engine, jeu, settings.ini, DLL, dossiers DLSS/
     FSR/D3D12 et les clés de reglage. Affiche INTEGRITY: OK.
  6. MODS : etat de MFG Unlocker et de VI-Ultrawide ; "U" active/
     desactive le dxgi.dll ultrawide (experimental, peut crasher).

Interface graphique (gui.cmd) : meme chose en fenetre avec les trois
profils en boutons radio, resolution/console en listes, options, boutons
PLAY / TOOLBOX / DIAGNOSE / PUBLISH / CLOSE et journal d'activite.
Le bouton PLAY enregistre tes choix dans launcher.ini puis lance le jeu.

5. CONFIGURATION (config\launcher.ini)
----------------------------------------------------------------
[launch]
  preset            auto / performance / balanced / quality
  console           series-x ou series-s
  resolution        auto / 3840x2160 / 2560x1440 / 1920x1080 / 1664x936 / 1280x720
  fps_cap           30 / 40 / 60
  intro             on ou off
  shader_wait       full (attend la compilation) ou skip (demarrage rapide)
  recording_threads default ou 5 a 8

[audio]
  gain              0 a 4 (1 recommande contre les craquements)
  reverb            on ou off

[input]
  keyboard          on ou off
  mouse_sensitivity default ou 0.001 / 0.003 ...

[textures]
  detail            full / 1 level down / 2 levels down
  budget            default ou un nombre de Mo
  upgrades_per_frame 1 / 2 / 5 / 10 / 20 / 40

Les profils eux-memes sont dans config\presets.ini (modifiables).
config\pc-profile.ini contient le materiel detecte et le profil recommande.
Supprime-le ou lance -Redetect pour le refaire.


6. LIGNE DE COMMANDE (avances)
----------------------------------------------------------------
Depuis une invite de commande dans le dossier VOLT-Larp :

  powershell -ExecutionPolicy Bypass -File bin\volt.ps1 -NoMenu
      demarrage direct sans menu, avec les valeurs de launcher.ini

  powershell -ExecutionPolicy Bypass -File bin\volt.ps1 -NoMenu -Preset performance -Resolution 1920x1080
      force un profil et une resolution pour cette fois

  ... -SeriesS     profil Xbox Series S
  ... -Intro       garde la video d'intro
  ... -DryRun      affiche le plan complet sans rien ecrire ni lancer
  ... -ApplyOnly   prepare les reglages sans lancer le jeu
  ... -ForceApply  reecrit settings.ini meme si le profil est deja applique
  ... -Redetect    refait la detection materielle
  ... -Doctor      diagnostic
  ... -Restore     restaure le dernier settings.ini sauvegarde
  ... -Toolbox     ouvre directement le menu des outils
  ... -Version     affiche la version

Outils directs (bin\volt-tools.ps1) :
  -Benchmark -Seconds 45   mesure les FPS rendus et recommande un profil
  -Saves  -Cache  -Installs  -Verify  -Mods  -Menu

Interface : gui.cmd -SelfTest (verifie que la fenetre se construit).
Publication : publish.ps1 cree dist\VOLT-Larp-v2.0-<date>.zip avec
  un SHA256, sans logs/, state/, backup/ ni saves/ (donnees personnelles).


7. FICHIERS ET LOGS
----------------------------------------------------------------
  logs\volt.log        historique du lanceur
  logs\game.log        sortie du moteur (erreurs du jeu)
  state\applied.hash   empreinte du profil applique
  backup\settings.ini.* sauvegardes automatiques (10 dernieres)
  bin\volt.ps1         logique principale
  bin\volt-core.ps1    fonctions communes
  bin\volt-tools.ps1   benchmark, saves, cache, engines, integrite, mods
  bin\volt-gui.ps1     interface graphique WinForms
  bin\publish.ps1      generation du zip de diffusion
  dist\                zips propres generes par publish.cmd
  saves\               backups de sauvegardes horodates
  DISCORD.txt          message pret a coller sur Discord + FAQ


8. DEPANNAGE
----------------------------------------------------------------
"larp.exe not found" : VOLT-Larp doit etre a cote de Gimzzy-Larp (ou dans
  le dossier du jeu). Lance doctor.cmd pour voir les chemins.
"settings.ini not found" : lance une fois play.cmd de Gimzzy-Larp, puis
  redemarre VOLT-Larp (le dossier data est cree dans %APPDATA%).
Erreur de configuration : le message indique la cle et la valeur attendue ;
  corrige config\launcher.ini ou config\presets.ini.
Retour arriere : restore.cmd, ou copie manuelle d'un fichier de backup.
F9 affiche ~30 FPS avec "1% low 3 fps / 0,1% low 1 fps" : ce sont souvent les
  à-coups du tout premier lancement (compilation des shaders, cache 5 Go).
  Le cache se remplit au fil des parties ; laissez le jeu tourner quelques
  minutes. Le frame gen 2x des presets performance/balanced double le compteur.
Mise a jour du jeu :VOLT-Larp garde tes reglages (ils sont dans %APPDATA%
  et dans ses propres dossiers) ; seul l'eventuel nouveau settings.ini
  necessitera -ForceApply ou un changement de profil.
