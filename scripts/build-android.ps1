param(
    [string]$AndroidSdk = "$env:USERPROFILE\AppData\Local\Android\Sdk",
    [string]$JavaHome = 'C:\Program Files\Android\Android Studio\jbr'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root
$engine = Join-Path $root '.tools/Godot_v4.5-stable_win64_console.exe'
$tools = Join-Path $AndroidSdk 'build-tools/36.0.0'
foreach ($path in @($engine,"$tools/apksigner.bat","$JavaHome/bin/keytool.exe",'.tools/templates/android_release.apk')) {
    if (!(Test-Path -LiteralPath $path)) { throw "Missing build dependency: $path. See docs/ANDROID.md." }
}
$env:JAVA_HOME = $JavaHome
$env:APPDATA = Join-Path $root '.tools/user'
$version = (Get-Content VERSION -Raw).Trim()
& "$PSScriptRoot/set-version.ps1" -Version $version -Check
New-Item -ItemType Directory -Force .tools/android,build | Out-Null
$settingsPath = Join-Path $root '.tools/editor_data/editor_settings-4.5.tres'
if (!(Test-Path $settingsPath)) {
    New-Item -ItemType Directory -Force (Split-Path $settingsPath -Parent) | Out-Null
    [IO.File]::WriteAllText($settingsPath,"[gd_resource type=`"EditorSettings`" format=3]`n`n[resource]`n")
}
$settings = [IO.File]::ReadAllText($settingsPath)
foreach ($entry in @(@('java_sdk_path',$JavaHome),@('android_sdk_path',$AndroidSdk))) {
    $name = 'export/android/'+$entry[0]
    $line = $name+'="'+$entry[1].Replace('\','/')+'"'
    if ($settings -match "(?m)^$name=") { $settings = [regex]::Replace($settings,"(?m)^$name=.*$",$line) }
    else { $settings += "`n$line`n" }
}
[IO.File]::WriteAllText($settingsPath,$settings)
$keyPath = Join-Path $root '.tools/android/earthnomad-release.keystore'
$secretPath = Join-Path $root '.tools/android/signing.json'
if ((Test-Path $keyPath) -ne (Test-Path $secretPath)) { throw 'Incomplete signing material. Restore the original key and password; do not replace an existing release key.' }
if (!(Test-Path $keyPath)) {
    $bytes = New-Object byte[] 36
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
    $secret = [Convert]::ToBase64String($bytes)
    $env:EARTHNOMAD_SIGNING_PASSWORD = $secret
    & "$JavaHome/bin/keytool.exe" -genkeypair -keystore $keyPath -alias earthnomad -keyalg RSA -keysize 3072 -validity 10000 -dname 'CN=EarthNomad, OU=Android Release, O=TRSteep, C=TR' -storepass:env EARTHNOMAD_SIGNING_PASSWORD -keypass:env EARTHNOMAD_SIGNING_PASSWORD
    if ($LASTEXITCODE -ne 0) { throw 'Cannot create signing key.' }
    [IO.File]::WriteAllText($secretPath,(@{password=$secret}|ConvertTo-Json))
    $env:EARTHNOMAD_SIGNING_PASSWORD = $null
}
try {
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = (Get-Content $secretPath -Raw | ConvertFrom-Json).password
    & $engine --headless --path . --script scripts/prepare_mobile_assets.gd
    if ($LASTEXITCODE -ne 0) { throw 'Mobile texture preparation failed.' }
    & $engine --headless --path . --editor --import --quit
    if ($LASTEXITCODE -ne 0) { throw 'Asset import failed.' }
    Get-ChildItem assets/mobile -Filter '*.jpg.import' -Recurse | ForEach-Object {
        $content = [IO.File]::ReadAllText($_.FullName).Replace('mipmaps/generate=false','mipmaps/generate=true')
        [IO.File]::WriteAllText($_.FullName,$content)
    }
    & $engine --headless --path . --editor --import --quit
    if ($LASTEXITCODE -ne 0) { throw 'Mipmap import failed.' }
    $apk = Join-Path $root "build/EarthNomad-$version-Android.apk"
    & $engine --headless --path . --export-release Android $apk
    if ($LASTEXITCODE -ne 0) { throw 'Android export failed.' }
    & "$tools/apksigner.bat" verify --verbose --print-certs $apk
    if ($LASTEXITCODE -ne 0) { throw 'APK signature verification failed.' }
    $hash = (Get-FileHash $apk -Algorithm SHA256).Hash.ToLowerInvariant()
    [IO.File]::WriteAllText("$apk.sha256","$hash  $([IO.Path]::GetFileName($apk))`n")
    Write-Output "Android release ready: $apk"
} finally {
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $null
    $env:EARTHNOMAD_SIGNING_PASSWORD = $null
}
