param([Parameter(Mandatory=$true)][string]$Work)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$root=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$Work=[IO.Path]::GetFullPath($Work)
New-Item -ItemType Directory -Force $Work | Out-Null
function Download-Checked([string]$Url,[string]$Name,[string]$Sha256){
 $file=Join-Path $Work $Name
 Invoke-WebRequest -Uri $Url -OutFile $file -TimeoutSec 1200
 if((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant() -ne $Sha256){throw "Checksum mismatch: $Name"}
 return $file
}
$engine=Download-Checked 'https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable/Godot_v4.5.1-stable_win64.exe.zip' 'godot.zip' 'defccc78669e644861b4247626b01ae362cd9f23975edf19c8bfd2eb1f6a1783'
$templates=Download-Checked 'https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable/Godot_v4.5.1-stable_export_templates.tpz' 'templates.zip' '1998af37f1387684e2c211cdb483daf492fc64dc6b12096bddcdca25b6910c86'
# Reuse the exact already-published import dependencies. Never run this installer.
# Read its managed payload.zip resource and extract only the two build inputs.
$bootstrap=Download-Checked 'https://github.com/edremix/Moon-Patrol-HD-Remake/releases/download/v1.1.0-rom-import/Moon-Patrol-HD-1.1.0-ROM-Import-Setup.exe' 'import-tools-bootstrap.exe' '396a9d218bc83f7e30130d458c92589f85968154e0ab4834466f2b1746cf26ec'
Expand-Archive -LiteralPath $engine -DestinationPath (Join-Path $Work 'godot') -Force
New-Item -ItemType File -Force (Join-Path $Work 'godot/_sc_') | Out-Null
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip=[IO.Compression.ZipFile]::OpenRead($templates)
try {
 $entry=$zip.GetEntry('templates/windows_release_x86_64.exe')
 if(-not $entry){throw 'Official Windows export template missing'}
 [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,(Join-Path $Work 'windows-template.exe'),$true)
} finally {$zip.Dispose()}
$assembly=[Reflection.Assembly]::LoadFile($bootstrap)
$stream=$assembly.GetManifestResourceStream('payload.zip')
if(-not $stream){throw 'Public bootstrap payload is missing'}
$payload=[IO.Compression.ZipArchive]::new($stream,[IO.Compression.ZipArchiveMode]::Read)
try {
 foreach($name in @('node.exe','fbneo_libretro.dll')){
  $entry=$payload.GetEntry('ImportTools/'+$name)
  if(-not $entry){throw "Missing public build dependency: $name"}
  [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,(Join-Path $Work $name),$true)
 }
} finally {$payload.Dispose();$stream.Dispose()}
$expected=@{'node.exe'='6b9088f99e93cc50ec7f2e7a2f0b6380e0ec4288a4f558453e8a28785ed14bb0';'fbneo_libretro.dll'='1ec650d32344973db577b9559a66d51ddf98f47bb4b4621b66c8629d9bac091f'}
foreach($name in $expected.Keys){if((Get-FileHash -LiteralPath (Join-Path $Work $name)).Hash.ToLowerInvariant() -ne $expected[$name]){throw "Dependency checksum mismatch: $name"}}
$env:APPDATA=Join-Path $Work 'build-profile'
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
& (Join-Path $PSScriptRoot 'test-achievements.ps1') -Godot (Join-Path $Work 'godot/Godot_v4.5.1-stable_win64_console.exe')
if($LASTEXITCODE -ne 0){throw 'Achievement validation failed'}
$zipMarker=Join-Path $root 'build/latest-portable-zip.txt'
$stageMarker=Join-Path $root 'build/latest-portable-stage.txt'
Remove-Item -LiteralPath $zipMarker,$stageMarker -Force -ErrorAction SilentlyContinue
& (Join-Path $PSScriptRoot 'build-portable.ps1') -Godot (Join-Path $Work 'godot/Godot_v4.5.1-stable_win64_console.exe') -WindowsTemplate (Join-Path $Work 'windows-template.exe') -NodeExe (Join-Path $Work 'node.exe') -FbneoDll (Join-Path $Work 'fbneo_libretro.dll')
if($LASTEXITCODE -ne 0){throw 'Portable build failed'}
& (Join-Path $Work 'godot/Godot_v4.5.1-stable_win64_console.exe') --headless --path (Join-Path $root 'game') --script (Join-Path $root 'tests/controller_test.gd')
if($LASTEXITCODE -ne 0){throw 'Controller validation failed'}
$root=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$stage=[IO.File]::ReadAllText((Join-Path $root 'build/latest-portable-stage.txt'))
& (Join-Path $PSScriptRoot 'test-native-tools.ps1') -PackageFolder $stage
if($LASTEXITCODE -ne 0){throw 'Native tool security validation failed'}
$info=[Diagnostics.ProcessStartInfo]::new((Join-Path $stage 'Runtime/Moon-Patrol-Game.exe'))
$info.UseShellExecute=$false;$info.CreateNoWindow=$true;$info.RedirectStandardOutput=$true;$info.RedirectStandardError=$true
foreach($arg in @('--headless','--quit-after','3','--','--audit-assets')){$info.ArgumentList.Add($arg)}
$process=[Diagnostics.Process]::Start($info)
$stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
if(-not $process.WaitForExit(60000)){$process.Kill($true);throw 'Runtime audit timed out'}
$output=$stdout.GetAwaiter().GetResult()+$stderr.GetAwaiter().GetResult()
Write-Output $output
if($process.ExitCode -ne 0 -or $output -match 'SCRIPT ERROR|BUNDLED_ASSET .+ = true' -or ([regex]::Matches($output,'BUNDLED_ASSET .+ = false')).Count -ne 7){throw 'Embedded runtime audit failed'}
if(-not (Test-Path -LiteralPath $zipMarker -PathType Leaf)){throw 'Build did not write the portable ZIP marker'}
$artifact=[IO.Path]::GetFullPath([IO.File]::ReadAllText($zipMarker))
$artifactFile=[IO.Path]::GetFileName($artifact)
$distPath=[IO.Path]::GetFullPath((Join-Path $root 'dist'))
if([IO.Path]::GetDirectoryName($artifact) -ne $distPath -or $artifactFile -notmatch '^Moon-Patrol-HD-[0-9]+\.[0-9]+\.[0-9]+-Windows-x64\.zip$' -or -not (Test-Path -LiteralPath $artifact -PathType Leaf)){throw 'Invalid or missing portable ZIP'}
$digest=(Get-FileHash -LiteralPath $artifact -Algorithm SHA256).Hash.ToLowerInvariant()
$checksum=Join-Path $distPath 'SHA256SUMS.txt'
[IO.File]::WriteAllText($checksum,($digest+'  '+$artifactFile+[Environment]::NewLine),[Text.UTF8Encoding]::new($false))
if(-not (Test-Path -LiteralPath $checksum -PathType Leaf)){throw 'Missing SHA256SUMS.txt'}
if($env:GITHUB_OUTPUT){
  "artifact_name=$([IO.Path]::GetFileNameWithoutExtension($artifactFile))" | Out-File -FilePath $env:GITHUB_OUTPUT -Encoding utf8 -Append
  "artifact_path=dist/$artifactFile" | Out-File -FilePath $env:GITHUB_OUTPUT -Encoding utf8 -Append
}
