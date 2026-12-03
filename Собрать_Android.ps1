$ErrorActionPreference = "Stop"
$Project = Split-Path -Parent $MyInvocation.MyCommand.Path
$Godot = "C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
$JavaHome = "C:\AndroidTools\jdk-17"
$AndroidSdk = "C:\AndroidTools\Sdk"

if (!(Test-Path $Godot)) { throw "Godot editor was not found: $Godot" }
if (!(Test-Path (Join-Path $JavaHome "bin\java.exe"))) { throw "OpenJDK 17 missing. See ANDROID_BUILD_README.txt." }
if (!(Test-Path (Join-Path $AndroidSdk "platform-tools\adb.exe"))) { throw "Android SDK platform-tools missing. See ANDROID_BUILD_README.txt." }
if (!(Test-Path (Join-Path $AndroidSdk "build-tools"))) { throw "Android SDK build-tools missing. See ANDROID_BUILD_README.txt." }

$env:JAVA_HOME = $JavaHome
$env:ANDROID_HOME = $AndroidSdk
$env:ANDROID_SDK_ROOT = $AndroidSdk
$Output = Join-Path $Project "build\CapybaraMines.apk"
& $Godot --headless --path $Project --export-debug "Android" $Output
if ($LASTEXITCODE -ne 0) { throw "Android export failed with exit code $LASTEXITCODE" }
if (!(Test-Path $Output)) { throw "Godot returned without producing an APK." }
Get-Item $Output | Format-List FullName,Length,LastWriteTime
