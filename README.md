# Audit et optimisation d'un PC Windows 11 : méthode pas à pas

> Tuto complet pour débutant : comment **mesurer** l'état d'un PC, **corriger** ce qui ne va pas, puis **prouver** le résultat avec un rapport avant/après.
> Tout est fait comme en support informatique : on observe d'abord en **lecture seule**, on change **une chose à la fois**, et on **vérifie** chaque modification.

---

## Sommaire

1. [Le PC audité](#1-le-pc-audité)
2. [Les règles de la méthode](#2-les-règles-de-la-méthode)
3. [Étape 0 : lancer l'audit en lecture seule](#3-étape-0--lancer-laudit-en-lecture-seule)
4. [Ce que l'audit a trouvé](#4-ce-que-laudit-a-trouvé)
5. [Correction 1 : l'écran tournait à 60 Hz au lieu de 240 Hz](#5-correction-1--lécran-tournait-à-60-hz-au-lieu-de-240-hz)
6. [Correction 2 : vérifier l'enregistrement de jeu en arrière-plan](#6-correction-2--vérifier-lenregistrement-de-jeu-en-arrière-plan)
7. [Correction 3 : remplacer les logiciels RGB qui tournent en fond](#7-correction-3--remplacer-les-logiciels-rgb-qui-tournent-en-fond)
8. [Correction 4 : les réglages du BIOS](#8-correction-4--les-réglages-du-bios)
9. [Correction 5 : libérer de la place sur le disque](#9-correction-5--libérer-de-la-place-sur-le-disque)
10. [Correction 6 : les programmes au démarrage](#10-correction-6--les-programmes-au-démarrage)
11. [Correction 7 : la souris gaming (mémoire intégrée)](#11-correction-7--la-souris-gaming-mémoire-intégrée)
12. [Correction 8 : la sécurité](#12-correction-8--la-sécurité)
13. [Vérification finale : analyser les erreurs Windows](#13-vérification-finale--analyser-les-erreurs-windows)
14. [Résultats avant / après](#14-résultats-avant--après)
15. [Mes erreurs pendant l'intervention (et ce que j'en retiens)](#15-mes-erreurs-pendant-lintervention-et-ce-que-jen-retiens)
16. [Différences avec une intervention en entreprise](#16-différences-avec-une-intervention-en-entreprise)
17. [Contenu du dépôt](#17-contenu-du-dépôt)

---

## 1. Le PC audité

| Composant | Modèle |
|---|---|
| Processeur | AMD Ryzen 7 7800X3D (8 cœurs / 16 threads) |
| Carte graphique | AMD Radeon RX 9070 XT (16 Go) |
| RAM | 32 Go DDR5 Corsair Vengeance RGB (2 × 16 Go, 6000 MT/s) |
| Carte mère | ASUS PRIME B650-PLUS |
| Stockage | SSD NVMe 2 To |
| Écran | 27 pouces 1440p, 240 Hz |
| Refroidissement | Watercooling AIO + 6 ventilateurs RGB |
| Système | Windows 11 Pro |

Le PC sert à la fois **au jeu** et **aux labs informatiques** (machines virtuelles, WSL).

---

## 2. Les règles de la méthode

Ces règles sont la partie la plus importante du tuto. Elles s'appliquent à **n'importe quelle** intervention sur un poste.

1. **Mesurer avant d'agir.** On ne touche à rien tant qu'on n'a pas un état des lieux complet. Sinon, on corrige au hasard et on ne peut pas prouver le résultat.
2. **L'audit est en lecture seule.** Le script de diagnostic ne modifie rien. On peut le lancer sans risque, autant de fois qu'on veut.
3. **Une modification à la fois, puis une vérification.** Si on change 10 choses d'un coup et que quelque chose casse, impossible de savoir laquelle est en cause.
4. **Une valeur technique se confirme dans l'interface.** Une valeur lue dans le Registre peut être trompeuse (voir [mes erreurs](#15-mes-erreurs-pendant-lintervention-et-ce-que-jen-retiens)).
5. **Logiciels et outils : uniquement depuis le site officiel de l'éditeur.** Surtout pour un outil qu'on lance en administrateur.
6. **On ne conclut jamais sans preuve.** Si on suppose quelque chose, on le vérifie avant d'agir.
7. **On trace tout** : capture avant, capture après, rapport avant, rapport après.

---

## 3. Étape 0 : lancer l'audit en lecture seule

### Ce que fait le script

Le script [`scripts/Analyse-PC.ps1`](scripts/Analyse-PC.ps1) lit des informations dans Windows et les écrit dans un fichier texte. **Il ne modifie rien.** Chaque bloc est commenté en français.

Il contrôle 15 points :

| Section | Ce qu'on regarde | Pourquoi |
|---|---|---|
| 1. Système | Version de Windows, carte mère, BIOS, durée depuis le dernier démarrage | Savoir sur quoi on travaille |
| 2. Processeur | Modèle, cœurs, charge actuelle | Repérer un processeur saturé |
| 3. RAM | Barrettes, vitesse réelle | Vérifier que le profil EXPO/XMP est actif |
| 4. Carte graphique et écrans | Pilote, résolution, **fréquence actuelle vs maximale** | Repérer un écran mal réglé |
| 5. Disques | Type, santé, usure, **place libre**, TRIM | Un SSD trop plein ralentit |
| 6. Alimentation et réglages Windows | Plan d'alimentation, Mode Jeu, VBS, fichier d'échange | Réglages qui influencent les performances |
| 7. Souris et clavier | Accélération, vitesse du pointeur, répétition des touches | Réglages importants en jeu |
| 8. Pilotes et périphériques | Pilotes importants, périphériques en erreur | Le point d'exclamation jaune du Gestionnaire de périphériques |
| 9. Démarrage | Programmes lancés avec Windows | Ralentissent le démarrage et consomment en fond |
| 10. Processus | Les plus gourmands en RAM et en processeur | Trouver ce qui consomme |
| 11. Services tiers | Services non-Windows qui tournent | Logiciels cachés en fond |
| 12. Logiciels | Liste complète des logiciels installés | Repérer les logiciels inutiles ou à risque |
| 13. Espace disque | Plus gros dossiers et fichiers | Savoir où est passée la place |
| 14. Réseau | Cartes réseau actives et leur vitesse | Vérifier la connexion |
| 15. Stabilité | Erreurs système des 7 derniers jours, mises à jour | Repérer un problème matériel ou logiciel |

### Lancer le script

1. Crée un dossier `Analyse-PC` sur le Bureau et mets-y le script.
2. Fais un **clic droit sur le bouton Démarrer**, puis clique sur **Terminal (administrateur)** et réponds **Oui**.
   *Pourquoi en administrateur ? Sans ces droits, le script ne peut pas lire la santé des SSD, la corbeille ni le cache de Windows Update.*
3. Place-toi dans le dossier du script :
   ```powershell
   cd "$HOME\Desktop\Analyse-PC"
   ```
   *`cd` signifie « change directory » (changer de dossier). `$HOME` est une variable qui contient le chemin de ton dossier utilisateur, par exemple `C:\Users\toi`.*
4. Lance le script :
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Analyse-PC.ps1
   ```
   *Par défaut, Windows bloque les scripts PowerShell. `-ExecutionPolicy Bypass` autorise **ce script, pour cette exécution seulement**. Ça ne change pas la sécurité de Windows de façon permanente.*

### Ce que tu dois voir

Les sections défilent en bleu. L'étape 13 (le scan du dossier utilisateur) peut prendre **plusieurs minutes**, c'est normal. À la fin, une ligne verte **TERMINE !** apparaît, et un fichier `Rapport-PC_date_heure.txt` est créé dans le dossier.

![Script d'audit terminé](docs/captures/01-script-audit-termine.png)

> **Confidentialité :** le rapport contient la liste de tes logiciels et de tes fichiers. Ne le publie pas tel quel. Ce dépôt ne contient que les scripts et un résumé des résultats.

---

## 4. Ce que l'audit a trouvé

Le premier rapport a été trié en trois catégories. C'est la première chose à faire après un audit : **classer par priorité**.

**Les problèmes graves (à corriger en premier) :**
- L'écran 240 Hz tournait à **60 Hz**.
- Le SSD était plein à **94 %** (108 Go libres sur 1,9 To).

**Les réglages à améliorer :**
- 6 logiciels de périphériques et de RGB tournaient en même temps. Les services ASUS et Corsair étaient **les plus gros consommateurs de processeur du PC**, devant Windows.
- Plusieurs programmes inutiles se lançaient au démarrage.
- Le PC n'avait pas redémarré depuis **15 jours**.
- Deux logiciels à risque : **µTorrent** et **TeamViewer** (service permanent).

**Ce qui était déjà bien réglé (on n'y touche pas) :**
- RAM à 6000 MT/s : le profil EXPO est actif.
- Pilote graphique à jour, planification GPU matérielle (HAGS) activée.
- SSD en bonne santé : 0 % d'usure, 45 °C, TRIM activé.
- Souris : accélération Windows désactivée, vitesse du pointeur à 10/20 (neutre).
- Sécurité VBS active. Elle coûte quelques % de performance en jeu, mais elle protège le système et elle est nécessaire à WSL et aux VMs. **On la garde.**

> **À retenir :** un bon audit dit aussi **ce qu'il ne faut pas toucher**. Changer un réglage qui fonctionne déjà, c'est prendre un risque pour rien.

---

## 5. Correction 1 : l'écran tournait à 60 Hz au lieu de 240 Hz

**Constat :** dans la section 4 du rapport, `Hz actuels = 60` alors que `Hz max = 240`.

**Pourquoi c'est grave :** l'écran n'affichait qu'**une image sur quatre** de ce que la carte graphique calculait. C'est le gain le plus visible de toute l'intervention.

**Procédure :**
1. Clic droit sur le Bureau, puis **Paramètres d'affichage**.
2. Descends et clique sur **Affichage avancé**.
3. Dans **Choisir une fréquence d'actualisation**, sélectionne **240 Hz**.
4. Clique sur **Conserver les modifications**.

**Si 240 Hz n'apparaît pas dans la liste :** c'est en général le câble. En 1440p, un câble HDMI ancien est limité à 144 Hz. Il faut un câble **DisplayPort**, branché sur la **carte graphique** et non sur la carte mère.

**Vérification :** va sur le site **testufo.com**. Il doit afficher **240 fps / 240 Hz**.

![TestUFO à 240 Hz](docs/captures/02-testufo-240hz.png)

---

## 6. Correction 2 : vérifier l'enregistrement de jeu en arrière-plan

**Constat :** le rapport indiquait `GameDVR_Enabled = 1`. J'en avais conclu que Windows enregistrait les parties en fond.

**Vérification dans l'interface :** **Paramètres** (Windows + I) > **Jeux** > **Captures**.

![Paramètres de captures](docs/captures/03-captures-jeu.png)

**Résultat :** « Enregistrer ce qui s'est passé » était **déjà désactivé**. La valeur du Registre n'était pas le bon indicateur.

> **Leçon :** c'est la règle n° 4 en action. Une valeur du Registre **se confirme toujours dans l'interface** avant de conclure.

---

## 7. Correction 3 : remplacer les logiciels RGB qui tournent en fond

### Le problème

Six logiciels étaient installés pour gérer les périphériques et l'éclairage :

| Logiciel | Sert à | Décision |
|---|---|---|
| Razer Synapse | Macros de la souris Razer Naga | **Garder** |
| Logitech G HUB | Réglages de la souris Logitech | **Garder**, mais retiré du démarrage |
| SteelSeries GG | Clavier + audio (Sonar) | **Garder** |
| Corsair iCUE | Seulement l'éclairage de la RAM | **Désinstaller** |
| ASUS Armoury Crate | Éclairage des ventilateurs + courbes de ventilation | **Désinstaller** |
| OpenRGB | Logiciel RGB libre et léger | **Garder** (remplace les deux précédents) |

**Le piège :** si on désinstalle iCUE ou Armoury Crate directement, l'éclairage repasse en **arc-en-ciel par défaut**. Il faut d'abord **graver la couleur dans le matériel**.

### 7.1 La RAM : enregistrer la couleur dans les barrettes (iCUE)

1. Ouvre **iCUE** et clique sur la RAM (**Vengeance RGB DDR5**).
2. Vérifie que **Mode Mémoire du périphérique** est activé. Dans ce mode, l'effet est stocké **dans les barrettes elles-mêmes**.

![iCUE mode mémoire du périphérique](docs/captures/04-icue-memoire-peripherique.png)

3. Dans **Type d'éclairage**, fais défiler la liste et choisis **Couleur statique**.
4. Choisis la couleur. Attention aux valeurs **R, G, B** : chaque couleur va de 0 (éteinte) à 255 (pleine puissance). Avec `R 18`, le rouge est presque noir.

![iCUE couleur statique](docs/captures/05-icue-couleur-statique.png)

5. Clique sur l'**icône jaune avec la flèche vers le bas** pour **écrire l'effet dans la mémoire des barrettes**. Sans ce clic, rien n'est sauvegardé.

> **Au passage :** iCUE affichait les zones **DIMM #2 et DIMM #4**. Avec 2 barrettes, ce sont les emplacements recommandés par le fabricant (A2 et B2). La RAM fonctionne donc en **double canal**.

### 7.2 Désinstaller iCUE proprement

1. **Paramètres** > **Applications** > **Applications installées**, cherche **corsair**.
2. Désinstalle **Corsair iCUE5 Software**.
3. Coche les **deux cases** : « Supprimer les paramètres pour tous les utilisateurs » et « Supprimer les sauvegardes iCUE ». La couleur est déjà dans la RAM, on ne perd rien. *Une désinstallation propre ne laisse pas de fichiers inutiles.*

![Désinstallation d'iCUE](docs/captures/06-icue-desinstallation.png)

4. Vérifie qu'il ne reste plus rien. Ici, le service « Corsair Device Control Service » est parti en même temps.

![Plus aucun logiciel Corsair](docs/captures/06b-icue-plus-installe.png)

**Équivalent en commande** (winget, le gestionnaire de paquets de Windows) :
```powershell
winget list corsair        # liste les logiciels Corsair installés
winget uninstall "Corsair iCUE5 Software"
```

### 7.3 Désinstaller Armoury Crate avec l'outil officiel

1. Dans **Armoury Crate** > **Éclairage et Aura Sync** > **Effets de base**, choisis **Statique** et la couleur.

![Aura Sync en statique](docs/captures/07-aura-statique.png)

2. **Ferme Armoury Crate.**
3. **Ne pas** le désinstaller par les Paramètres de Windows. Armoury Crate fonctionne avec plusieurs services séparés, et ASUS fournit un outil dédié pour tout retirer.
4. Télécharge l'**Armoury Crate Uninstall Tool** **uniquement** sur la page de support officielle d'ASUS (section Utilitaires) :
   `https://www.asus.com/supportonly/Armoury%20Crate/HelpDesk_Download/`
   *On trouve cet outil sur beaucoup de sites de téléchargement. Mais un exécutable lancé en administrateur se télécharge uniquement chez l'éditeur.*
5. Clic droit sur le .zip > **Extraire tout**, puis clic droit sur **Armoury Crate Uninstall Tool.exe** > **Exécuter en tant qu'administrateur**.
6. À la fin, clique sur **Terminé** (on redémarrera plus tard, dans le BIOS).

![Outil de désinstallation Armoury Crate](docs/captures/08-armoury-crate-uninstall-tool.png)

### 7.4 Les ventilateurs : OpenRGB et le piège des 0 LED

Après le redémarrage, la RAM était restée rouge, mais **les 6 ventilateurs étaient repassés en arc-en-ciel**. Les prises RGB de la carte mère ne gardaient pas la couleur d'Armoury Crate.

**Solution : OpenRGB** (libre, léger, compatible avec toutes les marques).

1. Lance **OpenRGB en administrateur** (sinon il ne détecte pas toujours la carte mère).
2. Clique sur l'onglet de la **carte mère** (ASUS PRIME B650-PLUS).
3. Le menu **Zone** propose : `Aura Mainboard`, `Aura Addressable 1`, `Aura Addressable 2`, `Aura Addressable 3`. Les ventilateurs sont branchés sur une des 3 prises **Addressable**.

**Le piège :** par défaut, OpenRGB considère qu'il y a **0 LED** sur ces prises. Il envoie bien la couleur… à zéro LED, donc rien ne se passe.

4. Pour chaque zone **Aura Addressable 1, 2 et 3** : sélectionne-la, clique sur **Éditer**, et mets une taille de **120** LED. *Mettre plus de LED qu'il n'y en a ne pose aucun problème. En mettre moins laisserait des LED en arc-en-ciel.*
5. Remets **Zone** sur **Toutes les zones**.
6. **Mode : Static** (et non « Direct »). *En mode Direct, OpenRGB pilote les LED en continu depuis Windows, et la sauvegarde matérielle n'est pas possible. En mode Static, la couleur peut être gravée dans la carte mère.*
7. Choisis la couleur, puis clique sur **Appliquer à la sélection**.
8. Clique sur **Sauvegarder dans le périphérique**.
9. Par sécurité, clique aussi sur **Sauvegarder le profil** (plan B : si la carte mère ne garde pas la couleur, OpenRGB pourra la réappliquer au démarrage).

> **Attention :** n'utilise pas « Appliquer à tous les périphériques ». Ça écraserait aussi l'éclairage du clavier et de la souris.

**Vérification :** après un redémarrage, **tout est resté rouge**, sans iCUE, sans Armoury Crate, et sans qu'OpenRGB tourne en fond.

---

## 8. Correction 4 : les réglages du BIOS

### Entrer dans le BIOS quand la touche Suppr ne marche pas

Sur les PC récents, l'option **Fast Boot** rend la fenêtre pour appuyer sur Suppr très courte. Parfois, le clavier n'est même pas encore reconnu. La méthode fiable consiste à **demander à Windows de redémarrer dans le BIOS** :

**Par l'interface :** **Paramètres** > **Système** > **Récupération** > **Démarrage avancé** > **Redémarrer maintenant**, puis **Dépannage** > **Options avancées** > **Paramètres du microprogramme UEFI** > **Redémarrer**.

**Par la commande** (terminal administrateur) :
```powershell
shutdown /r /fw /t 0
```
| Option | Signification |
|---|---|
| `/r` | Redémarrer |
| `/fw` | « Firmware » : aller dans le BIOS/UEFI au redémarrage |
| `/t 0` | Délai de 0 seconde, immédiatement |

> **Conseil :** avant d'entrer dans le BIOS, ouvre ce tuto sur ton téléphone. Le PC ne pourra plus l'afficher.

### Les réglages (BIOS ASUS en français, Mode avancé avec F7)

| Où | Réglage | Valeur | Pourquoi |
|---|---|---|---|
| **Outils** > ASUS Armoury Crate | Télécharger et installer l'application ARMOURY CRATE | **Désactivé** | Sinon, Windows propose de le réinstaller à chaque démarrage |
| **Avancé** > Paramètres de sous-système PCI | Adressage supérieur à 4 Go | **Activé** (déjà le cas) | Nécessaire pour le Resize BAR |
| **Avancé** > Paramètres de sous-système PCI | Prise en charge de Resize BAR | **Activé** (déjà le cas) | Le processeur accède à toute la mémoire de la carte graphique d'un coup (« Smart Access Memory » chez AMD). Quelques % de FPS gratuits |
| **Avancé** > Paramètres de sous-système PCI | Prise en charge SR-IOV | **Désactivé** | Sert à partager une carte PCIe entre VMs sur des serveurs, inutile ici |
| **Q-Fan (F6)** | Ventilateurs CPU et boîtier | **Standard** | Armoury Crate (Fan Xpert) ne pilote plus les ventilateurs, c'est maintenant le BIOS |
| **Q-Fan (F6)** | **AIO PUMP** | **Pleine vitesse** | Voir ci-dessous |

**Pourquoi la pompe du watercooling ne doit PAS être en Standard :** la pompe fait circuler le liquide entre le processeur et le radiateur. En profil Standard, le BIOS la ralentit quand le processeur est froid. Mais un processeur moderne chauffe d'un coup quand on lance un jeu, et une pompe lente ne suit pas. Certaines pompes **calent** même à faible vitesse. Les pompes sont conçues pour tourner à fond toute leur vie : **vitesse constante, pleine vitesse**.

Enregistre avec **F10**, vérifie le récapitulatif, puis **OK**.

**Vérification dans Windows :** **AMD Software: Adrenalin Edition** > roue dentée > **Système** > **Détails du matériel**. On y voit aussi `Paramètre actuel du bus : PCI Express 4.0 x16`. C'est normal : la carte graphique est en PCIe 5.0, mais le port de la carte mère B650 est en 4.0. L'écart de performance est d'environ 1 %, car le « x16 » (16 voies) donne déjà assez de bande passante.

---

## 9. Correction 5 : libérer de la place sur le disque

**Objectif :** au moins **15 à 20 % d'espace libre**. Un SSD presque plein ralentit, et Windows Update a besoin de place pour installer ses mises à jour.

**Méthode :** on utilise la section 13 du rapport, qui liste les plus gros dossiers et fichiers. On classe en 3 catégories :

1. **Les doublons** : même fichier présent à deux endroits. On garde la copie rangée, on supprime celle de Téléchargements.
2. **Les fichiers devenus inutiles** : archives et fichiers d'installation de logiciels déjà installés, vieilles ISO.
3. **Les fichiers à faire valider par l'utilisateur** : on ne supprime **jamais** sans son accord.

### Supprimer une machine virtuelle proprement

Deux anciennes VMs de formation prenaient 42 Go. **On ne supprime pas les fichiers directement dans l'Explorateur.** VirtualBox garde un registre de ses VMs, et il afficherait des VMs « inaccessibles » avec des erreurs.

1. Ouvre **VirtualBox**, clic droit sur la VM > **Supprimer…**
2. Choisis **Supprimer tous les fichiers**. *« Retirer seulement » enlève la VM de la liste, mais laisse ses fichiers sur le disque.*

**Équivalent en commande :**
```powershell
& "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" list vms
& "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" unregistervm "Nom de la VM" --delete
```

### Supprimer sans passer par la corbeille

Sélectionne les fichiers, puis **Maj + Suppr**. Sinon, les fichiers restent dans la corbeille, et donc sur le disque.

> **Attention aux dossiers OneDrive :** supprimer un fichier dans un dossier synchronisé le supprime aussi du cloud.

**Équivalent en commande** (voir la place libre) :
```powershell
Get-Volume -DriveLetter C | Select-Object DriveLetter, @{n='LibreGo';e={[math]::Round($_.SizeRemaining/1GB)}}
```

**Résultat :** de **108 Go libres (6 %)** à **591 Go libres (31 %)**.

---

## 10. Correction 6 : les programmes au démarrage

1. **Ctrl + Maj + Échap** pour ouvrir le **Gestionnaire des tâches**.
2. Dans le menu de gauche : **Applications de démarrage**.
3. Clic droit > **Désactiver** sur ce qui n'a pas besoin de tourner en permanence.

| Programme | Décision | Pourquoi |
|---|---|---|
| Logitech G HUB | Désactiver | La souris garde ses réglages en mémoire (voir [correction 7](#11-correction-7--la-souris-gaming-mémoire-intégrée)) |
| Epson Printer Connection Checker | Désactiver | Surveille l'imprimante en permanence pour rien |
| Gemini, GOG Galaxy, OneNote… | Désactiver | S'ouvrent à la main quand on en a besoin |
| Razer Synapse | Garder | Macros de la souris |
| SteelSeries GG | Garder | Clavier + audio |
| TRCC | Garder | Pilote l'écran de température du watercooling |
| Google Updater | Garder | Mises à jour de sécurité de Chrome |
| **Sécurité Windows** | **Toujours garder** | C'est l'antivirus |

> **Désactiver n'est pas désinstaller.** Le programme ne se lance plus tout seul, mais il reste utilisable et on peut le réactiver au même endroit.

**Équivalent en commande** (lecture seule, pour faire l'inventaire) :
```powershell
Get-CimInstance Win32_StartupCommand | Select-Object Name, Command, Location
```

---

## 11. Correction 7 : la souris gaming (mémoire intégrée)

**Le piège :** on a retiré G HUB du démarrage. Or ses réglages (« Bureau : Par défaut ») étaient dans **le logiciel**, pas dans la souris. Sans G HUB, la souris utilise **son propre profil interne**, qui peut être différent. Ici, le profil interne était à **1000 Hz** alors que G HUB la réglait à **8000 Hz**.

**Procédure :**
1. Dans G HUB, ouvre la souris, puis la **roue dentée** en bas à gauche.
2. Active **Mode mémoire intégrée**.
3. Pour copier un réglage dans la souris : désactive temporairement le mode mémoire intégrée, règle le DPI et le taux de rapport dans **Sensibilité**, clique sur l'**icône puce** et choisis **Emplacement 1**, puis réactive le mode mémoire intégrée.
4. Vérifie le résumé du profil : **800 DPI**, **taux de rapport sans fil 2000 Hz**.

### Pourquoi 2000 Hz et pas 8000 Hz ?

Le taux de rapport, c'est la fréquence à laquelle la souris envoie sa position :

| Taux | Intervalle | Gain par rapport au palier précédent |
|---|---|---|
| 1000 Hz | 1 ms | — |
| 2000 Hz | 0,5 ms | 0,5 ms |
| 8000 Hz | 0,125 ms | seulement 0,375 ms |

- **Rendements décroissants :** chaque palier rapporte moins que le précédent.
- **L'écran ne suit pas :** à 240 Hz, une image s'affiche toutes les 4,2 ms. À 2000 Hz, la souris envoie déjà 8 positions par image.
- **À 800 DPI**, en mouvement lent, beaucoup des 8000 envois par seconde ne contiennent presque rien.
- **Le coût :** une batterie qui dure plusieurs fois moins longtemps, et plus de charge processeur.

**Ne pas changer le DPI sans raison :** la visée repose sur la mémoire musculaire. Changer le DPI sans adapter la sensibilité dans le jeu décale complètement la visée.

---

## 12. Correction 8 : la sécurité

### µTorrent → remplacé par qBittorrent

µTorrent est financé par la publicité. Son installeur propose des logiciels indésirables, et il est classé comme **application potentiellement indésirable** par Microsoft Defender depuis 2020. Il a été remplacé par **qBittorrent**, open source, sans pub et sans logiciel ajouté.

```powershell
winget uninstall "µTorrent"
winget install qBittorrent.qBittorrent
```

### TeamViewer → service passé en manuel

Le service TeamViewer tournait **en permanence** et attendait des connexions entrantes : une porte d'accès à distance ouverte 24h/24. TeamViewer est très utilisé par les arnaqueurs au faux support technique.

**Par l'interface :**
1. **Windows + R**, tape `services.msc`, puis Entrée. *C'est la console des services Windows.*
2. Double-clic sur **TeamViewer**.
3. **Type de démarrage : Manuel**, puis **Arrêter**, puis **OK**.

**Équivalent en commande :**
```powershell
Stop-Service -Name TeamViewer
Set-Service  -Name TeamViewer -StartupType Manual
```

TeamViewer ne tourne plus que quand on l'ouvre soi-même.

### Applications installées sans le savoir

Le passage en revue de la liste des logiciels a fait apparaître un lecteur vidéo tiers (non officiel) distribué via un téléchargeur qui propose des logiciels supplémentaires. Ce type d'application arrive souvent **glissé dans l'installation d'un autre programme**. Il a été désinstallé.

> **Règle générale :** tout logiciel modifié, « déjà activé » ou téléchargé hors des sites officiels est un **vecteur de malware classique**. Les « activateurs » qu'ils contiennent ont un accès complet au système. Sur un poste qu'on veut sécuriser, on les supprime.

---

## 13. Vérification finale : analyser les erreurs Windows

### Ce qu'on a vu

Le rapport « après » affichait **19 puis 23 erreurs** système sur 7 jours, contre **1** dans le rapport « avant ». J'ai d'abord supposé que c'étaient des restes des désinstallations et qu'elles disparaîtraient seules. Le redémarrage suivant en a **ajouté 4 de plus** : ma supposition était donc incomplète.

**On ne conclut pas sans preuve.** J'ai écrit un 2ᵉ script, [`scripts/Erreurs-PC.ps1`](scripts/Erreurs-PC.ps1), qui affiche **uniquement les erreurs depuis le dernier démarrage**, avec leur message complet :

```powershell
powershell -ExecutionPolicy Bypass -File .\Erreurs-PC.ps1
```

### Résultat

| Source | ID | Message | Analyse | Action |
|---|---|---|---|---|
| Pare-feu Windows | 2042 (×2) | Échec de lecture de la configuration – Accès refusé | Bug connu de Windows 11 au démarrage : le pare-feu lit sa configuration trop tôt, échoue, puis réessaie avec succès | Aucune. Vérifier que le pare-feu est bien actif |
| Service Control Manager | 7023 | Le service Gestionnaire des cartes téléchargées s'est arrêté | Service des cartes hors ligne de Windows, il s'arrête car il n'a rien à faire | Optionnel : le désactiver |
| VBoxNetLwf | 12 | Erreur de pilote interne | Pilote réseau de VirtualBox, en conflit avec Hyper-V et VMware | VirtualBox n'étant plus utilisé, il a été désinstallé |

**La vraie explication :** ces erreurs apparaissent **à chaque démarrage**. Le PC n'avait pas redémarré depuis 15 jours, donc aucune n'apparaissait dans les 7 derniers jours. Le jour de l'intervention, il a redémarré 4 fois, d'où l'augmentation. **Ce n'était pas causé par le nettoyage.**

**Vérifier le pare-feu en commande :**
```powershell
Get-NetFirewallProfile | Select-Object Name, Enabled
```

**Désactiver le service des cartes hors ligne (optionnel) :**
```powershell
Set-Service -Name MapsBroker -StartupType Disabled
```

> **Leçon :** un compteur d'erreurs « sur 7 jours » dépend du nombre de redémarrages. Pour juger, il faut regarder **l'heure et le message de chaque erreur**, pas seulement le total.

---

## 14. Résultats avant / après

Les trois rapports ont été générés avec le même script : avant l'intervention (16h30), après les corrections (19h02), puis après un redémarrage (19h11).

| Indicateur | Avant | Après |
|---|---|---|
| Fréquence de l'écran | 60 Hz | **240 Hz** |
| Espace libre sur C: | 108 Go (6 %) | **591 Go (31 %)** |
| Charge processeur au repos | 13 % | **3 %** |
| Logiciels installés | 129 | **116** |
| Services tiers en fond | 25 | **18** |
| Plus gros consommateur de processeur en fond | Service de ventilation ASUS | **supprimé** |
| Logiciels RGB nécessaires en fond | 2 (iCUE + Armoury Crate) | **0** (couleurs gravées dans le matériel) |
| Ventilateurs | Pilotés par un logiciel | **Pilotés par le BIOS** |
| Souris | Réglages dépendants de G HUB | **Réglages stockés dans la souris** |
| µTorrent | Installé | **Remplacé par qBittorrent** |
| TeamViewer | Service automatique | **Manuel** |

---

## 15. Mes erreurs pendant l'intervention (et ce que j'en retiens)

| Erreur | Ce qui s'est passé | Ce que j'en retiens |
|---|---|---|
| Conclure d'après le Registre | `GameDVR_Enabled = 1` laissait penser que l'enregistrement était actif. Il était désactivé dans l'interface | Toujours confirmer dans l'interface |
| Rater l'entrée dans le BIOS | Le PC a redémarré trop vite pour la touche Suppr | Utiliser `shutdown /r /fw /t 0` |
| Ventilateurs repassés en arc-en-ciel | La carte mère ne gardait pas la couleur d'Armoury Crate | Vérifier où est stocké un réglage avant de supprimer le logiciel qui le gère |
| OpenRGB sans effet | Les zones ARGB étaient déclarées avec 0 LED | Régler la taille des zones avec « Éditer » |
| Souris à 1000 Hz sans G HUB | Le profil du logiciel et celui de la souris étaient différents | Activer la mémoire intégrée et vérifier le profil stocké |
| Supposer que les erreurs disparaîtraient | Le redémarrage suivant en a ajouté | Lire le détail des erreurs avant de conclure |

---

## 16. Différences avec une intervention en entreprise

Ce tuto a été réalisé sur un PC personnel. En entreprise, plusieurs choses se feraient différemment :

- **Point de restauration avant toute modification.** Ici, on ne l'a pas fait. En entreprise, c'est obligatoire avant de toucher au système :
  ```powershell
  Checkpoint-Computer -Description "Avant optimisation" -RestorePointType MODIFY_SETTINGS
  ```
  *Il faut que la protection du système soit activée sur C:.*
- **Validation des changements.** Les modifications (BIOS, désinstallations) passent par une demande de changement validée, avec un plan de retour arrière.
- **Déploiement centralisé.** On ne règle pas les postes un par un : on utilise les **GPO** (stratégies de groupe Active Directory) ou **Intune** pour appliquer les mêmes réglages à tout le parc.
- **Liste de logiciels autorisés.** Les logiciels comme µTorrent ou les outils d'accès à distance non validés sont bloqués par la politique de sécurité, et non retirés au cas par cas.
- **Inventaire automatisé.** Le script d'audit serait lancé à distance sur tout le parc, et les résultats centralisés dans un outil d'inventaire (GLPI, par exemple).
- **Rapport au client.** Le tableau avant/après et la liste des actions seraient consignés dans le ticket d'intervention.

---

## 17. Contenu du dépôt

```
.
├── README.md                    ← ce tuto
├── scripts/
│   ├── Analyse-PC.ps1           ← audit complet en lecture seule (15 sections)
│   └── Erreurs-PC.ps1           ← erreurs système depuis le dernier démarrage
└── docs/
    └── captures/                ← captures d'écran de l'intervention
```

Les deux scripts sont **en lecture seule** et commentés ligne par ligne. Ils fonctionnent sur Windows 10 et 11 avec PowerShell 5.1 (inclus dans Windows).
