# Baut eine neue Test-APK für Freunde, jedes Mal mit höherer Version.
#
# Aufruf im Projektordner (PowerShell):
#   powershell -ExecutionPolicy Bypass -File tool\test_apk.ps1
#
# Was passiert:
#  1. Version in pubspec.yaml hochzählen (z. B. 1.0.1+2 -> 1.0.2+3) und
#     lib/version.dart anpassen (steht in den Einstellungen der App).
#  2. APKs bauen (je Prozessor-Typ eine kleine Datei).
#  3. Nach test-apk/ kopieren:
#       GetAddicted-<version>.apk        für fast alle Handys (64 Bit)
#       GetAddicted-<version>-32bit.apk  nur für sehr alte / einfache Handys
#
# Die höhere Build-Nummer sorgt dafür, dass sich die neue APK über eine
# ältere drüber installieren lässt (die Daten bleiben).

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$utf8 = New-Object System.Text.UTF8Encoding($false)

# 1. Version hochzählen
$pubspec = Join-Path $root 'pubspec.yaml'
$text = [IO.File]::ReadAllText($pubspec, $utf8)
$m = [regex]::Match($text, '(?m)^version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)[ \t]*\r?$')
if (-not $m.Success) { throw 'Zeile "version: x.y.z+n" in pubspec.yaml nicht gefunden' }
$name = '{0}.{1}.{2}' -f $m.Groups[1].Value, $m.Groups[2].Value, ([int]$m.Groups[3].Value + 1)
$build = [int]$m.Groups[4].Value + 1
$line = "version: $name+$build"
if ($m.Value.EndsWith("`r")) { $line += "`r" }
$text = $text.Remove($m.Index, $m.Length).Insert($m.Index, $line)
[IO.File]::WriteAllText($pubspec, $text, $utf8)

$versionFile = Join-Path $root 'lib\version.dart'
$v = [IO.File]::ReadAllText($versionFile, $utf8)
$v = [regex]::Replace($v, "const appVersion = '[^']*';", "const appVersion = '$name';")
[IO.File]::WriteAllText($versionFile, $v, $utf8)
Write-Host "Version $name (Build $build)"

# 2. Bauen
flutter build apk --release --split-per-abi
if ($LASTEXITCODE -ne 0) { throw 'Build fehlgeschlagen' }

# 3. Mit Versionsnummer ablegen
$out = Join-Path $root 'test-apk'
New-Item -ItemType Directory -Force $out | Out-Null
$apks = Join-Path $root 'build\app\outputs\flutter-apk'
Copy-Item (Join-Path $apks 'app-arm64-v8a-release.apk') (Join-Path $out "GetAddicted-$name.apk") -Force
Copy-Item (Join-Path $apks 'app-armeabi-v7a-release.apk') (Join-Path $out "GetAddicted-$name-32bit.apk") -Force
Write-Host "Fertig: test-apk\GetAddicted-$name.apk (und -32bit.apk für alte Handys)"
