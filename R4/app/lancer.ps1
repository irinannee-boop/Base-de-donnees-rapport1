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
    [string]$Scripts = "..\script_corriges",  # dossier des scripts SQL
    [switch]$SansNavigateur,
    [switch]$SansLancer
)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$base = "projet_devis_test"
$fichiers = @("01_script_r4.sql", "02_script_R4.sql", "03_script_R4.sql", "04_script_R4.sql",
              "05_audit.sql", "06_controle_reglement.sql", "07_protection_numero.sql")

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
            foreach ($f in $fichiers) {
                if (-not (Test-Path $f)) { Arret "Script manquant : $f" }
                & $mysql @connexion -e "source $f"
                if ($LASTEXITCODE -ne 0) { Arret "Erreur dans $f (voir le message ci-dessus)." }
                Write-Host "  $f : OK" -ForegroundColor Green
            }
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
