# Script PowerShell pour générer des clés JWT sécurisées pour Mercure

Write-Host "Génération des clés JWT pour Mercure..." -ForegroundColor Cyan
Write-Host ""

function Generate-Key {
    $bytes = New-Object byte[] 48
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($bytes)
    $base64 = [Convert]::ToBase64String($bytes)
    return $base64 -replace '[=+/]', '' | Select-Object -First 1 | ForEach-Object { $_.Substring(0, [Math]::Min(64, $_.Length)) }
}

$publisherKey = Generate-Key
$subscriberKey = Generate-Key

Write-Host "Clés générées avec succès!" -ForegroundColor Green
Write-Host ""
Write-Host "Copie ces valeurs dans ton fichier .env:" -ForegroundColor Yellow
Write-Host ""
Write-Host "MERCURE_PUBLISHER_JWT_KEY=$publisherKey"
Write-Host "MERCURE_SUBSCRIBER_JWT_KEY=$subscriberKey"
Write-Host ""
Write-Host "IMPORTANT: Garde ces clés secrètes et ne les commit jamais dans Git!" -ForegroundColor Red
Write-Host ""

$response = Read-Host "Voulez-vous créer/mettre à jour le fichier .env automatiquement? (y/n)"
if ($response -eq 'y' -or $response -eq 'Y') {
    if (Test-Path .env) {
        Write-Host "Mise à jour du fichier .env existant..." -ForegroundColor Yellow
        $content = Get-Content .env
        $content = $content -replace 'MERCURE_PUBLISHER_JWT_KEY=.*', "MERCURE_PUBLISHER_JWT_KEY=$publisherKey"
        $content = $content -replace 'MERCURE_SUBSCRIBER_JWT_KEY=.*', "MERCURE_SUBSCRIBER_JWT_KEY=$subscriberKey"
        $content | Set-Content .env
    } else {
        Write-Host "Création du fichier .env..." -ForegroundColor Yellow
        Copy-Item .env.example .env
        $content = Get-Content .env
        $content = $content -replace 'MERCURE_PUBLISHER_JWT_KEY=.*', "MERCURE_PUBLISHER_JWT_KEY=$publisherKey"
        $content = $content -replace 'MERCURE_SUBSCRIBER_JWT_KEY=.*', "MERCURE_SUBSCRIBER_JWT_KEY=$subscriberKey"
        $content | Set-Content .env
    }
    Write-Host "Fichier .env mis à jour!" -ForegroundColor Green
}
