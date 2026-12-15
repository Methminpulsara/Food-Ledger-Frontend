param(
    [Parameter(Mandatory = $true)][string]$GradleVersion,
    [Parameter(Mandatory = $true)][string]$InstallRoot
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$archiveName = "gradle-$GradleVersion-bin.zip"
$archivePath = Join-Path $InstallRoot $archiveName
$distributionPath = Join-Path $InstallRoot "gradle-$GradleVersion"
$gradleBat = Join-Path $distributionPath 'bin\gradle.bat'
$downloadUrl = "https://services.gradle.org/distributions/$archiveName"
$expectedSha256 = '544c35d6bd849ae8a5ed0bcea39ba677dc40f49df7d1835561582da2009b961d'

New-Item -ItemType Directory -Path $InstallRoot -Force | Out-Null

if (-not (Test-Path $gradleBat)) {
    if (-not (Test-Path $archivePath)) {
        Write-Host "Downloading Gradle $GradleVersion..."
        Invoke-WebRequest -Uri $downloadUrl -OutFile $archivePath -UseBasicParsing
    }

    $actualSha256 = (Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actualSha256 -ne $expectedSha256) {
        Remove-Item -LiteralPath $archivePath -Force -ErrorAction SilentlyContinue
        throw 'The Gradle download failed its SHA-256 check. Please run the build again.'
    }

    Write-Host "Installing Gradle $GradleVersion..."
    Expand-Archive -LiteralPath $archivePath -DestinationPath $InstallRoot -Force
}

if (-not (Test-Path $gradleBat)) {
    throw "Gradle was not found at $gradleBat"
}
