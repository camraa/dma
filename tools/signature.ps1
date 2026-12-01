# Signature des mises a jour de Camra's Tool (ECDSA P-256, cle privee sur le PC de l'editeur uniquement).
#
#   tools\signature.ps1 -NouvelleCle         une seule fois : cree la cle privee et ecrit la cle publique dans src\update_key.h
#   tools\signature.ps1 -Ver 1.4.3           signe version.json de la Release v1.4.3 et y ajoute version.json.sig (outil gh)
#   tools\signature.ps1 -Fichier dist\version.json   signe un fichier local (-> version.json.sig a cote)
#   tools\signature.ps1 -VecteurTest f.txt   (CI) cle jetable : ecrit cle publique, signature et message pour les tests
#
# Une fois src\update_key.h rempli, l'application et le lanceur refusent toute mise a jour dont version.json
# n'est pas signe par cette cle. Garde une copie de secours de la cle privee : sans elle, plus de mise a jour.
# (fichier en ASCII : Windows PowerShell 5.1 lit les scripts sans BOM en ANSI)
param(
    [switch]$NouvelleCle,
    [string]$Ver,
    [string]$Fichier,
    [string]$VecteurTest,
    [string]$Cle = (Join-Path $env:APPDATA 'CamrasTool-publication\cle_privee_maj.txt'),
    [string]$Depot = 'camraa/dma'
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Core
$root = Split-Path $PSScriptRoot -Parent
$keyHeader = Join-Path $root 'src\update_key.h'

function New-SigningKey {
    $p = New-Object Security.Cryptography.CngKeyCreationParameters
    $p.ExportPolicy = [Security.Cryptography.CngExportPolicies]::AllowPlaintextExport
    return [Security.Cryptography.CngKey]::Create([Security.Cryptography.CngAlgorithm]::ECDsaP256, $null, $p)
}
function Get-PublicHex($key) {
    # EccPublicBlob = en-tete (8 octets) + X (32) + Y (32)
    $b = $key.Export([Security.Cryptography.CngKeyBlobFormat]::EccPublicBlob)
    return (($b[8..71] | ForEach-Object { $_.ToString('x2') }) -join '')
}
function Get-SignatureHex($key, [byte[]]$data) {
    $ec = New-Object Security.Cryptography.ECDsaCng($key)
    $ec.HashAlgorithm = [Security.Cryptography.CngAlgorithm]::Sha256
    $s = $ec.SignData($data)                       # r puis s, 64 octets (format lu par BCryptVerifySignature)
    if (-not $ec.VerifyData($data, $s)) { throw 'Signature incoherente' }
    return (($s | ForEach-Object { $_.ToString('x2') }) -join '')
}
function Get-PrivateKey {
    if (-not (Test-Path $Cle)) { throw "Cle privee introuvable : $Cle (remets ta copie de secours, ou -Cle CHEMIN)" }
    $b = [Convert]::FromBase64String((Get-Content $Cle -Raw).Trim())
    $key = [Security.Cryptography.CngKey]::Import($b, [Security.Cryptography.CngKeyBlobFormat]::EccPrivateBlob)
    $h = Get-Content $keyHeader -Raw
    if ($h -notmatch 'UPDATE_PUBKEY "([0-9a-f]{128})"') { throw 'src\update_key.h ne contient pas de cle publique : lance d''abord -NouvelleCle' }
    if ($Matches[1] -ne (Get-PublicHex $key)) { throw 'La cle privee ne correspond pas a la cle publique de src\update_key.h' }
    return $key
}
function Write-Signature([string]$path, $key) {
    $sig = Get-SignatureHex $key ([IO.File]::ReadAllBytes($path))
    [IO.File]::WriteAllText("$path.sig", $sig + "`n", (New-Object Text.UTF8Encoding $false))
    return "$path.sig"
}

if ($VecteurTest) {
    $key = New-SigningKey
    $msg = '{"tag_name": "v1.2.3", "notes_fr": "Essai accents : e a u", "assets": []}' + "`n"
    $bytes = [Text.Encoding]::UTF8.GetBytes($msg)
    $out = (Get-PublicHex $key) + "`n" + (Get-SignatureHex $key $bytes) + "`n" + $msg
    [IO.File]::WriteAllText($VecteurTest, $out, (New-Object Text.UTF8Encoding $false))
    Write-Output "Vecteur de test ecrit : $VecteurTest"
    exit 0
}

if ($NouvelleCle) {
    if (Test-Path $Cle) { throw "Une cle existe deja : $Cle. Ne la remplace pas : les clients n'accepteraient plus tes mises a jour." }
    $key = New-SigningKey
    New-Item -ItemType Directory -Force (Split-Path $Cle) | Out-Null
    [IO.File]::WriteAllText($Cle, [Convert]::ToBase64String($key.Export([Security.Cryptography.CngKeyBlobFormat]::EccPrivateBlob)) + "`n")
    $pub = Get-PublicHex $key
    $h = [IO.File]::ReadAllText($keyHeader)
    $h = [regex]::Replace($h, '#define UPDATE_PUBKEY "[0-9a-f]*"', "#define UPDATE_PUBKEY `"$pub`"")
    [IO.File]::WriteAllText($keyHeader, $h, (New-Object Text.UTF8Encoding $false))
    Write-Output "[OK] Cle privee creee : $Cle"
    Write-Output '     -> fais-en une copie de secours (cle USB, gestionnaire de mots de passe).'
    Write-Output "[OK] Cle publique ecrite dans src\update_key.h : $pub"
    Write-Output 'Ensuite : commit de src\update_key.h, puis nouvelle version (tag vX.Y.Z), puis tools\signature.ps1 -Ver X.Y.Z'
    exit 0
}

if ($Fichier) {
    $key = Get-PrivateKey
    Write-Output ("[OK] " + (Write-Signature (Resolve-Path $Fichier).Path $key))
    exit 0
}

if ($Ver) {
    $key = Get-PrivateKey
    $tmp = Join-Path $env:TEMP "camras-signature-$Ver"
    New-Item -ItemType Directory -Force $tmp | Out-Null
    gh release download "v$Ver" --repo $Depot --pattern version.json --dir $tmp --clobber
    if ($LASTEXITCODE -ne 0) { throw "version.json de v$Ver introuvable (Release publiee ? gh connecte ?)" }
    $sig = Write-Signature (Join-Path $tmp 'version.json') $key
    gh release upload "v$Ver" $sig --repo $Depot --clobber
    if ($LASTEXITCODE -ne 0) { throw 'Envoi de version.json.sig impossible' }
    Write-Output "[OK] v$Ver signee : les applications et lanceurs la proposent maintenant."
    exit 0
}

Write-Output 'Usage : -NouvelleCle | -Ver X.Y.Z | -Fichier CHEMIN | -VecteurTest CHEMIN'
exit 1
