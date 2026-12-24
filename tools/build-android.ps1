param(
 [Parameter(Mandatory=$true)][string]$Godot,
 [Parameter(Mandatory=$true)][string]$AndroidTemplate,
 [Parameter(Mandatory=$true)][string]$JavaSdk,
 [Parameter(Mandatory=$true)][string]$AndroidSdk,
 [Parameter(Mandatory=$true)][string]$Keystore,
 [Parameter(Mandatory=$true)][string]$KeyAlias
)
# Configure Java/Android SDK paths in Godot first. Never commit signing secrets.
# Set MOON_ANDROID_KEY_PASSWORD for this process before invoking the script.
$ErrorActionPreference='Stop'
if(-not $env:MOON_ANDROID_KEY_PASSWORD){throw 'Set MOON_ANDROID_KEY_PASSWORD before building'}
$root=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$Godot=(Resolve-Path -LiteralPath $Godot).Path
$AndroidTemplate=(Resolve-Path -LiteralPath $AndroidTemplate).Path
$JavaSdk=(Resolve-Path -LiteralPath $JavaSdk).Path
$AndroidSdk=(Resolve-Path -LiteralPath $AndroidSdk).Path
$Keystore=(Resolve-Path -LiteralPath $Keystore).Path.Replace('\','/')
New-Item -ItemType Directory -Force (Join-Path $root 'dist') | Out-Null
& node (Join-Path $PSScriptRoot 'check-rom-free.cjs')
if($LASTEXITCODE -ne 0){throw 'Source audit failed'}
# Add a small SAF Activity to a copy of the official Godot 4.5.1 template.
# No Gradle download, broad storage permission, or binary plugin is required.
$bridge=Join-Path $root 'build/AndroidBridge'
$classes=Join-Path $bridge 'classes'
$dex=Join-Path $bridge 'dex'
New-Item -ItemType Directory -Force $bridge,$classes,$dex | Out-Null
$androidJar=Join-Path $AndroidSdk 'platforms/android-35/android.jar'
$javac=Join-Path $JavaSdk 'bin/javac.exe'
$java=Join-Path $JavaSdk 'bin/java.exe'
& $javac -source 8 -target 8 -classpath $androidJar -d $classes (Join-Path $root 'android/compile-stubs/com/godot/game/GodotApp.java') (Join-Path $root 'android/src/com/godot/game/ImportAp.java') (Join-Path $root 'android/src/com/recomplauncher/savedoor/RecompSaveDoor.java')
if($LASTEXITCODE -ne 0){throw 'Android document bridge compilation failed'}
& $java -cp (Join-Path $AndroidSdk 'build-tools/35.0.0/lib/d8.jar') com.android.tools.r8.D8 --release --min-api 24 --lib $androidJar --classpath $classes --output $dex (Join-Path $classes 'com/godot/game/ImportAp.class') (Join-Path $classes 'com/recomplauncher/savedoor/RecompSaveDoor.class')
if($LASTEXITCODE -ne 0){throw 'Android document bridge dex conversion failed'}
$customTemplate=Join-Path $bridge 'android-release-saf.apk'
Copy-Item -LiteralPath $AndroidTemplate -Destination $customTemplate -Force
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive=[IO.Compression.ZipFile]::Open($customTemplate,[IO.Compression.ZipArchiveMode]::Update)
try {
 if($archive.GetEntry('classes2.dex')){throw 'Expected the unmodified Godot 4.5.1 release template'}
 $entry=$archive.GetEntry('AndroidManifest.xml')
 $memory=[IO.MemoryStream]::new()
 $stream=$entry.Open()
 try {$stream.CopyTo($memory)} finally {$stream.Dispose()}
 $manifest=$memory.ToArray()
 $memory.Dispose()
 $replacements=0
 foreach($encoding in @([Text.Encoding]::UTF8,[Text.Encoding]::Unicode)){
  $old=$encoding.GetBytes('com.godot.game.GodotApp')
  $new=$encoding.GetBytes('com.godot.game.ImportAp')
  if($old.Length -ne $new.Length){throw 'Activity string lengths differ'}
  for($i=0;$i -le $manifest.Length-$old.Length;$i++){
   $matches=$true
   for($j=0;$j -lt $old.Length;$j++){if($manifest[$i+$j] -ne $old[$j]){$matches=$false;break}}
   if($matches){[Array]::Copy($new,0,$manifest,$i,$new.Length);$replacements++;$i+=$old.Length-1}
  }
 }
 if($replacements -ne 1){throw 'Unexpected Godot template activity layout'}
 $manifestFile=Join-Path $bridge 'AndroidManifest.xml'
 [IO.File]::WriteAllBytes($manifestFile,$manifest)
 & node (Join-Path $PSScriptRoot 'patch-android-save-door.cjs') $manifestFile
 if($LASTEXITCODE -ne 0){throw 'Save door manifest registration failed'}
 $manifest=[IO.File]::ReadAllBytes($manifestFile)
 $entry.Delete()
 $entry=$archive.CreateEntry('AndroidManifest.xml')
 $stream=$entry.Open()
 try {$stream.Write($manifest,0,$manifest.Length)} finally {$stream.Dispose()}
 [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,(Join-Path $dex 'classes.dex'),'classes2.dex') | Out-Null
} finally {$archive.Dispose()}
$AndroidTemplate=$customTemplate.Replace('\','/')
$presetPath=Join-Path $root 'game/export_presets.cfg'
$original=[IO.File]::ReadAllText($presetPath)
$configured=$original
$androidStart=$original.IndexOf('[preset.1.options]')
$head=$original.Substring(0,$androidStart)
$tail=$original.Substring($androidStart)
function Encode-GodotString([string]$value){return $value.Replace('\','\\').Replace('"','\"').Replace("`n",'\n').Replace("`r",'\r')}
$tail=$tail.Replace('custom_template/release=""','custom_template/release="'+(Encode-GodotString $AndroidTemplate)+'"')
$tail=$tail.Replace('keystore/release=""','keystore/release="'+(Encode-GodotString $Keystore)+'"')
$tail=$tail.Replace('keystore/release_user=""','keystore/release_user="'+(Encode-GodotString $KeyAlias)+'"')
$tail=$tail.Replace('keystore/release_password=""','keystore/release_password="'+(Encode-GodotString $env:MOON_ANDROID_KEY_PASSWORD)+'"')
try {
 [IO.File]::WriteAllText($presetPath,$head+$tail,[Text.UTF8Encoding]::new($false))
 & $Godot --headless --path (Join-Path $root 'game') --editor --import --quit
 if($LASTEXITCODE -ne 0){throw 'Godot import failed'}
 & $Godot --headless --path (Join-Path $root 'game') --export-release 'Android ROM Import'
 if($LASTEXITCODE -ne 0){throw 'Android export failed'}
} finally {[IO.File]::WriteAllText($presetPath,$original,[Text.UTF8Encoding]::new($false))}
# Godot's non-Gradle exporter rewrites every provider authority to .fileprovider.
# Repair only our provider after export, then align and re-sign the actual final bytes.
$apk=Join-Path $root 'dist/Moon-Patrol-HD-1.4.0-Android-ROM-Import.apk'
$archive=[IO.Compression.ZipFile]::Open($apk,[IO.Compression.ZipArchiveMode]::Update)
try {
 $entry=$archive.GetEntry('AndroidManifest.xml')
 $stream=$entry.Open();$memory=[IO.MemoryStream]::new()
 try {$stream.CopyTo($memory)} finally {$stream.Dispose()}
 [IO.File]::WriteAllBytes($manifestFile,$memory.ToArray());$memory.Dispose()
 & node (Join-Path $PSScriptRoot 'patch-android-save-door.cjs') $manifestFile --repair
 if($LASTEXITCODE -ne 0){throw 'Final provider authority repair failed'}
 $entry.Delete()
 [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,$manifestFile,'AndroidManifest.xml') | Out-Null
} finally {$archive.Dispose()}
$aligned=Join-Path $bridge 'aligned.apk'
& (Join-Path $AndroidSdk 'build-tools/35.0.0/zipalign.exe') -f -p 4 $apk $aligned
if($LASTEXITCODE -ne 0){throw 'Final APK alignment failed'}
Copy-Item -LiteralPath $aligned -Destination $apk -Force
& $java -jar (Join-Path $AndroidSdk 'build-tools/35.0.0/lib/apksigner.jar') sign --ks $Keystore --ks-key-alias $KeyAlias --ks-pass env:MOON_ANDROID_KEY_PASSWORD $apk
if($LASTEXITCODE -ne 0){throw 'Final APK signing failed'}
& $java -jar (Join-Path $AndroidSdk 'build-tools/35.0.0/lib/apksigner.jar') verify $apk
if($LASTEXITCODE -ne 0){throw 'Final APK signature verification failed'}
& node (Join-Path $PSScriptRoot 'check-android-apk.cjs') $apk
if($LASTEXITCODE -ne 0){throw 'Final Android payload audit failed'}
Get-FileHash -LiteralPath (Join-Path $root 'dist/Moon-Patrol-HD-1.4.0-Android-ROM-Import.apk') -Algorithm SHA256
