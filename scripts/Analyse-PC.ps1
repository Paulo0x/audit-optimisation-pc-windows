<#
 ===============================================================================
  Analyse-PC.ps1  -  Audit complet de ton PC en LECTURE SEULE
 ===============================================================================
  Ce script ne modifie RIEN sur ton PC : il lit des informations
  (materiel, reglages, place disque...) et les ecrit dans un rapport texte
  qui sera cree dans le meme dossier que ce script.

  Comment le lancer :
    1. Clic droit sur le bouton Demarrer > "Terminal (administrateur)"
       (en admin, le script voit plus de choses : sante des SSD, corbeille...)
    2. Tape :  cd "$HOME\Desktop\Analyse-PC"
    3. Tape :  powershell -ExecutionPolicy Bypass -File .\Analyse-PC.ps1

  "-ExecutionPolicy Bypass" autorise CE script, pour CETTE execution seulement.
  Ca ne change pas la securite de Windows de facon permanente.
 ===============================================================================
#>

# ------------------------------------------------------------------------------
# 0. PREPARATION : outils qu'on va reutiliser partout dans le script
# ------------------------------------------------------------------------------

# $PSScriptRoot = le dossier ou se trouve ce script. Le rapport sera cree a cote,
# avec la date et l'heure dans le nom pour ne jamais ecraser un ancien rapport.
$Rapport = Join-Path $PSScriptRoot ("Rapport-PC_" + (Get-Date -Format "yyyy-MM-dd_HH-mm") + ".txt")

# Si une commande echoue (droit manquant, info absente...), on continue
# au lieu d'arreter tout le script.
$ErrorActionPreference = "SilentlyContinue"

# Ecrire : ajoute une ligne de texte a la fin du rapport (UTF-8 = garde les accents)
function Ecrire($texte) { Add-Content -Path $Rapport -Value $texte -Encoding UTF8 }

# Section : ecrit un grand titre dans le rapport ET l'affiche a l'ecran
# (comme ca tu vois ou en est le script pendant qu'il tourne)
function Section($titre) {
    Write-Host ">> $titre" -ForegroundColor Cyan
    Ecrire ""
    Ecrire ("=" * 80)
    Ecrire "  $titre"
    Ecrire ("=" * 80)
}

# Tableau / Liste : transforment des objets PowerShell en texte lisible
# (Format-Table = colonnes, Format-List = une info par ligne)
function Tableau($objets) { Ecrire (($objets | Format-Table -AutoSize -Wrap | Out-String -Width 300).TrimEnd()) }
function Liste($objets)   { Ecrire (($objets | Format-List | Out-String -Width 300).TrimEnd()) }

# LireReg : lit une valeur dans le Registre Windows (la base de reglages de Windows)
function LireReg($chemin, $nom) { (Get-ItemProperty -Path $chemin -Name $nom -ErrorAction SilentlyContinue).$nom }

# TailleGo : calcule la taille d'un dossier en Go (additionne tous ses fichiers)
function TailleGo($chemin) {
    if (-not (Test-Path -LiteralPath $chemin)) { return $null }
    $somme = (Get-ChildItem -LiteralPath $chemin -Recurse -File -Force -ErrorAction SilentlyContinue |
              Measure-Object -Property Length -Sum).Sum
    return [math]::Round(($somme / 1GB), 2)
}

# Est-ce que le script tourne en administrateur ? (True / False)
$EstAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
             [Security.Principal.WindowsBuiltInRole]::Administrator)

Write-Host ""
Write-Host "Analyse du PC en cours (lecture seule, rien n'est modifie)..." -ForegroundColor Green
Ecrire "RAPPORT D'ANALYSE PC - $(Get-Date -Format 'dd/MM/yyyy HH:mm')"
Ecrire "Lance en administrateur : $EstAdmin"

# ------------------------------------------------------------------------------
# 1. SYSTEME : version de Windows, carte mere, BIOS
# ------------------------------------------------------------------------------
Section "1. SYSTEME (Windows, carte mere, BIOS)"
$os   = Get-CimInstance Win32_OperatingSystem   # infos Windows
$cs   = Get-CimInstance Win32_ComputerSystem    # infos generales du PC
$bios = Get-CimInstance Win32_BIOS              # version du BIOS
$cm   = Get-CimInstance Win32_BaseBoard         # modele de carte mere
Liste ([pscustomobject]@{
    'Windows'             = "$($os.Caption) (build $($os.BuildNumber)) $($os.OSArchitecture)"
    'Allume depuis'       = "{0:N1} jours" -f ((Get-Date) - $os.LastBootUpTime).TotalDays
    'Carte mere'          = "$($cm.Manufacturer) $($cm.Product)"
    'BIOS'                = "$($bios.SMBIOSBIOSVersion) du $($bios.ReleaseDate.ToString('dd/MM/yyyy'))"
    'Hyperviseur present' = $cs.HypervisorPresent   # True = Hyper-V/VBS tourne (impacte VirtualBox et un peu les jeux)
})

# ------------------------------------------------------------------------------
# 2. PROCESSEUR (CPU)
# ------------------------------------------------------------------------------
Section "2. PROCESSEUR"
Tableau (Get-CimInstance Win32_Processor | Select-Object Name,
    @{n='Coeurs';       e={$_.NumberOfCores}},
    @{n='Threads';      e={$_.NumberOfLogicalProcessors}},
    @{n='FreqBase(MHz)';e={$_.MaxClockSpeed}},
    @{n='Charge(%)';    e={$_.LoadPercentage}})

# ------------------------------------------------------------------------------
# 3. MEMOIRE VIVE (RAM)
# ------------------------------------------------------------------------------
Section "3. MEMOIRE VIVE (RAM)"
$ram = Get-CimInstance Win32_PhysicalMemory     # une ligne par barrette
Tableau ($ram | Select-Object DeviceLocator, Manufacturer, PartNumber,
    @{n='Go';                  e={[math]::Round($_.Capacity/1GB)}},
    @{n='Vitesse(MT/s)';       e={$_.Speed}},
    @{n='VitesseReelle(MT/s)'; e={$_.ConfiguredClockSpeed}})
$slots = (Get-CimInstance Win32_PhysicalMemoryArray | Measure-Object -Property MemoryDevices -Sum).Sum
Ecrire ("Total : {0} Go - barrettes installees : {1} / emplacements sur la carte mere : {2}" -f `
        [math]::Round(($ram | Measure-Object Capacity -Sum).Sum/1GB), @($ram).Count, $slots)
Ecrire "A savoir : si VitesseReelle est plus basse que la vitesse ecrite sur la boite des barrettes"
Ecrire "(ex : 4800 au lieu de 6000), le profil EXPO/XMP n'est pas active dans le BIOS."

# ------------------------------------------------------------------------------
# 4. CARTE GRAPHIQUE ET ECRANS
# ------------------------------------------------------------------------------
Section "4. CARTE GRAPHIQUE ET ECRANS"
Tableau (Get-CimInstance Win32_VideoController | Select-Object Name, DriverVersion,
    @{n='DatePilote'; e={ if ($_.DriverDate) { $_.DriverDate.ToString('dd/MM/yyyy') } }},
    @{n='Resolution'; e={"$($_.CurrentHorizontalResolution)x$($_.CurrentVerticalResolution)"}},
    @{n='Hz actuels'; e={$_.CurrentRefreshRate}},
    @{n='Hz max';     e={$_.MaxRefreshRate}})

# Noms des ecrans branches (Windows les stocke sous forme de codes de lettres)
foreach ($e in Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorID) {
    $fab = ($e.ManufacturerName | Where-Object { $_ -ne 0 } | ForEach-Object { [char]$_ }) -join ''
    $nom = ($e.UserFriendlyName | Where-Object { $_ -ne 0 } | ForEach-Object { [char]$_ }) -join ''
    Ecrire "Ecran detecte : $fab $nom"
}

# HAGS = "Planification GPU a acceleration materielle" (reglage Windows pour le GPU)
$hags = LireReg "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" "HwSchMode"
Ecrire ("Planification GPU a acceleration materielle (HAGS) : " +
        $(if ($hags -eq 2) { 'ACTIVEE' } elseif ($hags -eq 1) { 'desactivee' } else { 'non definie (valeur par defaut)' }))

# ------------------------------------------------------------------------------
# 5. DISQUES : type, sante, place libre
# ------------------------------------------------------------------------------
Section "5. DISQUES"
Tableau (Get-PhysicalDisk | Select-Object FriendlyName, MediaType, BusType, HealthStatus,
    @{n='Go'; e={[math]::Round($_.Size/1GB)}})

# Sante detaillee des SSD (temperature, usure) : demande les droits admin
if ($EstAdmin) {
    Ecrire "-- Sante detaillee (Wear = % d'usure du SSD, 0 = neuf) --"
    Tableau (Get-PhysicalDisk | Get-StorageReliabilityCounter | Select-Object DeviceId,
        Temperature, TemperatureMax, Wear, ReadErrorsTotal, WriteErrorsTotal, PowerOnHours)
} else {
    Ecrire "(Sante detaillee des SSD non lue : relance le script en administrateur pour l'avoir)"
}

# Place libre sur chaque lecteur (C:, D:...)
Tableau (Get-Volume | Where-Object DriveLetter | Select-Object DriveLetter, FileSystemLabel, FileSystem,
    @{n='TotalGo'; e={[math]::Round($_.Size/1GB,1)}},
    @{n='LibreGo'; e={[math]::Round($_.SizeRemaining/1GB,1)}},
    @{n='Libre%';  e={ if ($_.Size) { [math]::Round(100*$_.SizeRemaining/$_.Size) } }})

# TRIM = fonction qui garde les SSD rapides dans le temps. "= 0" veut dire active (c'est bien)
Ecrire "TRIM SSD (DisableDeleteNotify = 0 -> active, c'est bien) :"
Ecrire ((fsutil behavior query DisableDeleteNotify) -join "`n")

# ------------------------------------------------------------------------------
# 6. ALIMENTATION ET REGLAGES WINDOWS QUI JOUENT SUR LES PERFORMANCES
# ------------------------------------------------------------------------------
Section "6. ALIMENTATION ET REGLAGES WINDOWS"
Ecrire "Plan d'alimentation actif : $(powercfg /getactivescheme)"
Ecrire "Plans disponibles :"
Ecrire ((powercfg /list) -join "`n")
Ecrire ""

# Chaque ligne = un reglage lu dans le Registre, avec la signification des valeurs
$reglages = [ordered]@{
    'Mode Jeu (1 = active)'                                = LireReg "HKCU:\Software\Microsoft\GameBar" "AutoGameModeEnabled"
    'Enregistrement Game DVR en fond (0 = desactive)'      = LireReg "HKCU:\System\GameConfigStore" "GameDVR_Enabled"
    'Demarrage rapide (1 = active)'                        = LireReg "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power" "HiberbootEnabled"
    'Integrite de la memoire HVCI (1 = activee)'           = LireReg "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" "Enabled"
    'Effets visuels (0 auto,1 apparence,2 perf,3 perso)'   = LireReg "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects" "VisualFXSetting"
    'Transparence (1 = activee)'                           = LireReg "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" "EnableTransparency"
}
$reglages.GetEnumerator() | ForEach-Object { Ecrire ("{0,-55} : {1}" -f $_.Key, $_.Value) }

# VBS = securite basee sur la virtualisation (protege Windows, mais coute un peu de perf)
$vbs = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard
Ecrire "Securite basee sur la virtualisation VBS (0 off, 1 configuree, 2 en marche) : $($vbs.VirtualizationBasedSecurityStatus)"

# Fichier d'hibernation : peut prendre plusieurs Go sur C:
$hiber = Get-Item "C:\hiberfil.sys" -Force -ErrorAction SilentlyContinue
Ecrire ("Fichier d'hibernation hiberfil.sys : " + $(if ($hiber) { "{0:N1} Go" -f ($hiber.Length/1GB) } else { 'absent' }))

# Fichier d'echange (memoire virtuelle sur le disque quand la RAM est pleine)
Ecrire "Fichier d'echange gere automatiquement par Windows : $($cs.AutomaticManagedPagefile)"
Tableau (Get-CimInstance Win32_PageFileUsage | Select-Object Name,
    @{n='TailleMo';     e={$_.AllocatedBaseSize}},
    @{n='PicUtiliseMo'; e={$_.PeakUsage}})

# ------------------------------------------------------------------------------
# 7. SOURIS ET CLAVIER (reglages Windows)
# ------------------------------------------------------------------------------
Section "7. SOURIS ET CLAVIER"
$souris = Get-ItemProperty "HKCU:\Control Panel\Mouse"
Ecrire "Acceleration souris 'Ameliorer la precision du pointeur' (MouseSpeed 0 = desactivee) : $($souris.MouseSpeed)"
Ecrire "Vitesse du pointeur Windows (1 a 20, 10 = neutre, pas de saut de pixels) : $($souris.MouseSensitivity)"
$clavier = Get-ItemProperty "HKCU:\Control Panel\Keyboard"
Ecrire "Delai avant repetition des touches (0 = le plus court, 3 = le plus long) : $($clavier.KeyboardDelay)"
Ecrire "Vitesse de repetition des touches (0 a 31, 31 = la plus rapide) : $($clavier.KeyboardSpeed)"
Ecrire "-- Souris / claviers detectes --"
Tableau (Get-CimInstance Win32_PointingDevice | Select-Object Name, Manufacturer)
Tableau (Get-CimInstance Win32_Keyboard | Select-Object Name, Description)

# ------------------------------------------------------------------------------
# 8. PILOTES IMPORTANTS ET PERIPHERIQUES EN ERREUR
# ------------------------------------------------------------------------------
Section "8. PILOTES IMPORTANTS ET PERIPHERIQUES EN ERREUR"
# On garde : carte graphique (DISPLAY), reseau (NET), son (MEDIA), et chipset AMD/Intel (SYSTEM)
Tableau (Get-CimInstance Win32_PnPSignedDriver | Where-Object {
            ($_.DeviceClass -in 'DISPLAY','NET','MEDIA') -or
            ($_.DeviceClass -eq 'SYSTEM' -and $_.Manufacturer -match 'AMD|Advanced Micro|Intel') } |
         Sort-Object DeviceClass, DeviceName -Unique |
         Select-Object DeviceClass, DeviceName, Manufacturer, DriverVersion,
            @{n='Date'; e={ if ($_.DriverDate) { $_.DriverDate.ToString('dd/MM/yyyy') } }})

# Un peripherique "en erreur" = le point d'exclamation jaune dans le Gestionnaire de peripheriques
$erreurs = Get-CimInstance Win32_PnPEntity | Where-Object { $_.ConfigManagerErrorCode -ne 0 }
if ($erreurs) { Ecrire "-- Peripheriques en erreur --"; Tableau ($erreurs | Select-Object Name, ConfigManagerErrorCode) }
else          { Ecrire "Aucun peripherique en erreur." }

# ------------------------------------------------------------------------------
# 9. PROGRAMMES QUI SE LANCENT AU DEMARRAGE DE WINDOWS
# ------------------------------------------------------------------------------
Section "9. PROGRAMMES AU DEMARRAGE"
# Windows note dans le Registre si tu as desactive un programme dans le Gestionnaire des taches
# (1er octet pair = active, impair = desactive)
$etats = @{}
foreach ($cle in "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run",
                 "HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run",
                 "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder") {
    $p = Get-ItemProperty $cle -ErrorAction SilentlyContinue
    if ($p) {
        $p.PSObject.Properties | Where-Object { $_.Name -notlike 'PS*' } | ForEach-Object {
            $etats[$_.Name] = if ($_.Value[0] % 2 -eq 0) { 'active' } else { 'DESACTIVE' }
        }
    }
}
Tableau (Get-CimInstance Win32_StartupCommand | Select-Object Name,
    @{n='Etat'; e={ if ($etats.ContainsKey($_.Name)) { $etats[$_.Name] } else { 'active' } }},
    Location, Command)

# ------------------------------------------------------------------------------
# 10. PROGRAMMES QUI CONSOMMENT LE PLUS EN CE MOMENT
# ------------------------------------------------------------------------------
Section "10. PROGRAMMES LES PLUS GOURMANDS (photo a l'instant T)"
Ecrire "-- Top 15 en memoire RAM --"
Tableau (Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 15 Name,
    @{n='RAM(Mo)'; e={[math]::Round($_.WorkingSet64/1MB)}},
    @{n='CPU(s)';  e={[math]::Round($_.CPU)}})
Ecrire "-- Top 15 en temps processeur cumule depuis leur lancement --"
Tableau (Get-Process | Sort-Object CPU -Descending | Select-Object -First 15 Name,
    @{n='CPU(s)';  e={[math]::Round($_.CPU)}},
    @{n='RAM(Mo)'; e={[math]::Round($_.WorkingSet64/1MB)}})

# ------------------------------------------------------------------------------
# 11. SERVICES NON-WINDOWS QUI TOURNENT EN FOND
# ------------------------------------------------------------------------------
Section "11. SERVICES TIERS EN COURS D'EXECUTION"
# On exclut ceux dont le programme est dans C:\Windows (= services de Windows lui-meme)
Tableau (Get-CimInstance Win32_Service | Where-Object { $_.State -eq 'Running' -and $_.PathName -notmatch '\\Windows\\' } |
         Select-Object Name, DisplayName, StartMode)

# ------------------------------------------------------------------------------
# 12. LOGICIELS INSTALLES
# ------------------------------------------------------------------------------
Section "12. LOGICIELS INSTALLES"
# Windows liste les logiciels installes a 3 endroits du Registre (64 bits, 32 bits, utilisateur)
$cles = "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*"
$logiciels = Get-ItemProperty $cles | Where-Object { $_.DisplayName -and -not $_.SystemComponent } |
             Sort-Object DisplayName -Unique |
             Select-Object DisplayName, DisplayVersion, Publisher,
                 @{n='Mo'; e={ if ($_.EstimatedSize) { [math]::Round($_.EstimatedSize/1024) } }}, InstallDate
Ecrire "Nombre de logiciels : $(@($logiciels).Count)"
Tableau $logiciels

# ------------------------------------------------------------------------------
# 13. ESPACE DISQUE : OU EST PASSEE LA PLACE ?
# ------------------------------------------------------------------------------
Section "13. ESPACE DISQUE (ou est passee la place ?)"

# a) Dossiers connus pour gonfler avec le temps
$dossiers = [ordered]@{
    'Temp utilisateur (%TEMP%)'     = $env:TEMP
    'Temp Windows'                  = "C:\Windows\Temp"
    'Cache Windows Update'          = "C:\Windows\SoftwareDistribution\Download"
    'Corbeille (C:)'                = 'C:\$Recycle.Bin'
    'Installeurs AMD (C:\AMD)'      = "C:\AMD"
    'Cache shaders DirectX'         = "$env:LOCALAPPDATA\D3DSCache"
    'Cache AMD (shaders)'           = "$env:LOCALAPPDATA\AMD"
    'Telechargements'               = "$env:USERPROFILE\Downloads"
    'VirtualBox VMs'                = "$env:USERPROFILE\VirtualBox VMs"
}
foreach ($d in $dossiers.GetEnumerator()) {
    $t = TailleGo $d.Value
    if ($null -ne $t) { Ecrire ("{0,-32} {1,8} Go   ({2})" -f $d.Key, $t, $d.Value) }
}

# b) Un seul passage sur tout ton profil utilisateur (C:\Users\toi) pour tout mesurer
Write-Host "   (scan de ton dossier utilisateur : ca peut prendre quelques minutes, c'est normal...)" -ForegroundColor Yellow
$racine = $env:USERPROFILE.TrimEnd('\') + '\'
$tous   = Get-ChildItem -LiteralPath $env:USERPROFILE -Recurse -File -Force -ErrorAction SilentlyContinue

Ecrire ""
Ecrire "-- Les 15 plus gros dossiers dans $env:USERPROFILE --"
Tableau ($tous | Group-Object { ($_.FullName.Substring($racine.Length) -split '\\')[0] } |
         ForEach-Object { [pscustomobject]@{ Dossier = $_.Name; Go = [math]::Round((($_.Group | Measure-Object Length -Sum).Sum)/1GB, 2) } } |
         Sort-Object Go -Descending | Select-Object -First 15)

Ecrire "-- Les 15 plus gros dossiers dans AppData\Local (caches des applis) --"
$local = $env:LOCALAPPDATA.TrimEnd('\') + '\'
Tableau ($tous | Where-Object { $_.FullName.StartsWith($local) } |
         Group-Object { ($_.FullName.Substring($local.Length) -split '\\')[0] } |
         ForEach-Object { [pscustomobject]@{ Dossier = $_.Name; Go = [math]::Round((($_.Group | Measure-Object Length -Sum).Sum)/1GB, 2) } } |
         Sort-Object Go -Descending | Select-Object -First 15)

Ecrire "-- Les 20 plus gros fichiers (plus de 1 Go) dans ton profil --"
Tableau ($tous | Where-Object { $_.Length -gt 1GB } | Sort-Object Length -Descending | Select-Object -First 20 `
         @{n='Go'; e={[math]::Round($_.Length/1GB,1)}}, FullName)

# ------------------------------------------------------------------------------
# 14. RESEAU
# ------------------------------------------------------------------------------
Section "14. CARTES RESEAU ACTIVES"
Tableau (Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object Name, InterfaceDescription, LinkSpeed, MediaType)

# ------------------------------------------------------------------------------
# 15. STABILITE : erreurs des 7 derniers jours et mises a jour Windows
# ------------------------------------------------------------------------------
Section "15. STABILITE ET MISES A JOUR"
# Niveau 1 = critique, 2 = erreur, dans le journal "Systeme" de Windows
$ev = Get-WinEvent -FilterHashtable @{ LogName='System'; Level=1,2; StartTime=(Get-Date).AddDays(-7) } -ErrorAction SilentlyContinue
Ecrire "Erreurs critiques + erreurs dans le journal Systeme (7 derniers jours) : $(@($ev).Count)"
Ecrire "-- Qui genere ces erreurs (top 10) --"
Tableau ($ev | Group-Object ProviderName | Sort-Object Count -Descending | Select-Object -First 10 Count, Name)
Ecrire "-- 5 dernieres mises a jour Windows installees --"
Tableau (Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 5 HotFixID, Description, InstalledOn)

# ------------------------------------------------------------------------------
# FIN
# ------------------------------------------------------------------------------
Ecrire ""
Ecrire "=== FIN DU RAPPORT ==="
Write-Host ""
Write-Host "TERMINE ! Rapport cree ici : $Rapport" -ForegroundColor Green
Write-Host "Tu peux revenir sur Claude et lui dire que c'est fait." -ForegroundColor Green
