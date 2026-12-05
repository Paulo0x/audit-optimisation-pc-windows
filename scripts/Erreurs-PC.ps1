<#
 ===============================================================================
  Erreurs-PC.ps1  -  Liste les erreurs Windows DEPUIS LE DERNIER DEMARRAGE
 ===============================================================================
  Lecture seule : ce script ne modifie rien.
  Il lit le journal "Systeme" de Windows (l'Observateur d'evenements)
  et ecrit le detail de chaque erreur dans un fichier texte a cote du script.

  Lancement (terminal administrateur, depuis ce dossier) :
     powershell -ExecutionPolicy Bypass -File .\Erreurs-PC.ps1
 ===============================================================================
#>

# Le fichier de sortie, avec la date et l'heure dans le nom
$Sortie = Join-Path $PSScriptRoot ("Erreurs-PC_" + (Get-Date -Format "yyyy-MM-dd_HH-mm") + ".txt")

# Heure du dernier demarrage de Windows (on ne veut QUE les erreurs apres)
$Demarrage = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime

# Get-WinEvent lit un journal d'evenements.
#   LogName   = 'System'  -> le journal Systeme
#   Level     = 1,2       -> 1 = Critique, 2 = Erreur (on ignore les simples avertissements)
#   StartTime = $Demarrage -> seulement depuis le dernier demarrage
$Erreurs = Get-WinEvent -FilterHashtable @{ LogName='System'; Level=1,2; StartTime=$Demarrage } -ErrorAction SilentlyContinue

# En-tete du rapport
"ERREURS SYSTEME DEPUIS LE DEMARRAGE DU $($Demarrage.ToString('dd/MM/yyyy HH:mm'))" | Out-File $Sortie -Encoding UTF8
"Nombre d'erreurs : $(@($Erreurs).Count)" | Out-File $Sortie -Append -Encoding UTF8
"" | Out-File $Sortie -Append -Encoding UTF8

# Pour chaque erreur : l'heure, la source (ProviderName), le numero (Id) et le message complet
foreach ($e in $Erreurs) {
    ("-" * 80)                                                  | Out-File $Sortie -Append -Encoding UTF8
    "Heure   : $($e.TimeCreated.ToString('dd/MM/yyyy HH:mm:ss'))" | Out-File $Sortie -Append -Encoding UTF8
    "Source  : $($e.ProviderName)"                              | Out-File $Sortie -Append -Encoding UTF8
    "ID      : $($e.Id)"                                        | Out-File $Sortie -Append -Encoding UTF8
    "Message : $($e.Message)"                                   | Out-File $Sortie -Append -Encoding UTF8
}

Write-Host "Termine ! Detail des erreurs ici : $Sortie" -ForegroundColor Green
