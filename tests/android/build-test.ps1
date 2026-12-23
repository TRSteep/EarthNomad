param([string]$Sdk="$env:USERPROFILE\AppData\Local\Android\Sdk",[string]$Java='C:\Program Files\Android\Android Studio\jbr')
$ErrorActionPreference='Stop'
Set-Location (Join-Path $PSScriptRoot '../..')
$env:JAVA_HOME=$Java
$out=Join-Path (Get-Location) '.tools/android/gesture-test'
New-Item -ItemType Directory -Force "$out/classes","$out/dex" | Out-Null
$android=Join-Path $Sdk 'platforms/android-36/android.jar'
$build=Join-Path $Sdk 'build-tools/36.0.0'
& "$Java/bin/javac.exe" --release 8 -cp $android -d "$out/classes" tests/android/GestureTest.java
if ($LASTEXITCODE) { throw 'javac failed' }
& "$build/d8.bat" --lib $android --output "$out/dex" "$out/classes/org/earthnomad/gesturetest/GestureTest.class"
if ($LASTEXITCODE) { throw 'dex failed' }
& "$build/aapt.exe" package -f -M tests/android/AndroidManifest.xml -I $android -F "$out/test.apk"
if ($LASTEXITCODE) { throw 'aapt failed' }
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip=[IO.Compression.ZipFile]::Open("$out/test.apk",[IO.Compression.ZipArchiveMode]::Update)
try { [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,"$out/dex/classes.dex",'classes.dex') | Out-Null } finally { $zip.Dispose() }
# Use the local release key solely for this unpublished test helper.
$env:EARTHNOMAD_SIGNING_PASSWORD=(Get-Content .tools/android/signing.json -Raw|ConvertFrom-Json).password
try {
    & "$build/apksigner.bat" sign --ks .tools/android/earthnomad-release.keystore --ks-key-alias earthnomad --ks-pass env:EARTHNOMAD_SIGNING_PASSWORD "$out/test.apk"
    if ($LASTEXITCODE) { throw 'test signing failed' }
} finally { $env:EARTHNOMAD_SIGNING_PASSWORD=$null }
Write-Output "Gesture test APK: $out/test.apk"
