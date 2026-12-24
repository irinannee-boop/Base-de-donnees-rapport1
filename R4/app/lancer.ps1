# Lance l'application EVTMM en une commande (Windows PowerShell).
#
#   Premier lancement (cree la base a partir des scripts) :  .\lancer.ps1 -ChargerBase
#   Lancements suivants :                                    .\lancer.ps1
#
# Si Windows refuse d'executer le script :
#   powershell -ExecutionPolicy Bypass -File .\lancer.ps1 -ChargerBase
param(
    [switch]$ChargerBase,                     # (re)cree la base : EFFACE les donnees saisies
    [string]$MotDePasse,                      # mot de passe MySQL ; demande au clavier si absent
    [string]$Utilisateur = "root",
    [string]$HoteMySQL = "127.0.0.1",
    [int]$PortMySQL = 3306,
    [int]$Port = 5000,                        # port de l'application
    [string]$Scripts = "..\scripts",  # dossier des scripts SQL
    [switch]$SansNavigateur,
    [switch]$SansLancer
)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$base = "projet_devis_test"
# scripts qui construisent la base, dans l'ordre. Les autres se lancent a part et ne modifient rien :
# 05_requetes_metier.sql (requetes), 06_tests_integrite.sql (tests), 08_index_explain.sql (EXPLAIN)
$fichiers = @("01_creation_tables.sql", "02_contraintes_triggers.sql", "03_totaux_emission.sql",
              "04_donnees_fictives.sql", "07_roles_securite.sql", "09_fonctions_application.sql")

function Arret($texte) { Write-Host ""; Write-Host "PROBLEME : $texte" -ForegroundColor Red; exit 1 }

# 1. Python
if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
    Arret "Python est introuvable. Installez Python 3.10+ (cochez 'Add python.exe to PATH') puis relancez."
}

# 2. Client mysql (dans le PATH, sinon dans Program Files)
$mysql = (Get-Command mysql -ErrorAction SilentlyContinue).Source
if (-not $mysql) {
    $trouve = Get-ChildItem "C:\Program Files\MySQL\MySQL Server *\bin\mysql.exe" -ErrorAction SilentlyContinue |
              Sort-Object FullName -Descending | Select-Object -First 1
    if ($trouve) { $mysql = $trouve.FullName }
}
if (-not $mysql) { Arret "Le client mysql est introuvable. Installez MySQL Server 8 (ou ajoutez son dossier bin au PATH)." }
Write-Host "MySQL : $mysql"

# 3. Mot de passe MySQL
if (-not $PSBoundParameters.ContainsKey("MotDePasse")) {
    $s = Read-Host "Mot de passe MySQL de '$Utilisateur' (Entree si aucun)" -AsSecureString
    $MotDePasse = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($s))
}
$MotDePasse = "$MotDePasse".Trim()         # enleve un espace ou un retour a la ligne pris par le copier-coller
Write-Host "Mot de passe lu : $($MotDePasse.Length) caracteres"
$env:MYSQL_PWD = $MotDePasse

try {
    $connexion = @("-h", $HoteMySQL, "-P", "$PortMySQL", "-u", $Utilisateur, "--default-character-set=utf8mb4")

    # 4. Test de connexion
    $existe = & $mysql @connexion -N -e "SHOW DATABASES LIKE '$base'"
    if ($LASTEXITCODE -ne 0) { Arret "Connexion MySQL refusee. Serveur demarre ? Mot de passe correct ?" }

    # 5. Chargement de la base (si demande, ou si elle n'existe pas encore)
    if ($ChargerBase -or -not $existe) {
        $dossier = Resolve-Path $Scripts -ErrorAction SilentlyContinue
        if (-not $dossier) { Arret "Dossier des scripts introuvable : $Scripts" }
        Write-Host "Chargement de la base depuis $dossier ..."
        Push-Location $dossier
        try {
            foreach ($f in $fichiers) { if (-not (Test-Path $f)) { Arret "Script manquant : $f" } }
            # Le script 01 recree la base : en cas de coupure reseau, on reprend tout depuis le debut (3 essais).
            for ($essai = 1; $essai -le 3; $essai++) {
                $rate = $null
                foreach ($f in $fichiers) {
                    # Script sans DELIMITER : envoye en un seul paquet (beaucoup plus rapide vers un serveur en ligne)
                    $bloc = @()
                    # gros script sans DELIMITER (donnees) : envoye d'un seul bloc, plus robuste si le reseau coupe
                    if ($essai -lt 3 -and (Get-Item $f).Length -gt 30KB -and -not (Select-String -Path $f -Pattern '^\s*DELIMITER' -Quiet)) { $bloc = @("--delimiter=@@FIN@@") }
                    & $mysql @connexion @bloc -e "source $f"
                    if ($LASTEXITCODE -ne 0) { $rate = $f; break }
                    Write-Host "  $f : OK" -ForegroundColor Green
                }
                if (-not $rate) { break }
                if ($essai -lt 3) {
                    Write-Host "  Echec dans $rate : nouvel essai ($($essai + 1)/3) dans 5 secondes ..." -ForegroundColor Yellow
                    Start-Sleep -Seconds 5
                }
            }
            if ($rate) { Arret "Erreur dans $rate (voir le message ci-dessus)." }
        } finally { Pop-Location }
    } else {
        Write-Host "Base '$base' deja presente : pas de rechargement (ajoutez -ChargerBase pour repartir de zero)."
    }

    # 6. Dependances Python
    Write-Host "Installation des modules Python (Flask, PyMySQL, Waitress) ..."
    python -m pip install --quiet --disable-pip-version-check -r requirements.txt
    if ($LASTEXITCODE -ne 0) { Arret "Installation des modules impossible (connexion internet ?)." }

    if ($SansLancer) { Write-Host "Pret. (Application non lancee : option -SansLancer)"; exit 0 }

    # 7. Lancement
    $env:DB_HOST = $HoteMySQL; $env:DB_PORT = "$PortMySQL"; $env:DB_USER = $Utilisateur
    $env:DB_PASSWORD = $MotDePasse; $env:DB_NAME = $base; $env:PORT = "$Port"; $env:HOST = "127.0.0.1"
    if (-not $SansNavigateur) {
        Start-Job -ScriptBlock { param($p) Start-Sleep -Seconds 3; Start-Process "http://127.0.0.1:$p" } -ArgumentList $Port | Out-Null
    }
    python serveur.py
}
finally {
    Remove-Item Env:MYSQL_PWD, Env:DB_PASSWORD -ErrorAction SilentlyContinue
}
