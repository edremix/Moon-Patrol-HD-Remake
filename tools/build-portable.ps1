param(
 [Parameter(Mandatory=$true)][string]$Godot,
 [Parameter(Mandatory=$true)][string]$WindowsTemplate,
 [Parameter(Mandatory=$true)][string]$NodeExe,
 [Parameter(Mandatory=$true)][string]$FbneoDll
)
$ErrorActionPreference='Stop'
$root=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
foreach($name in @('Godot','WindowsTemplate','NodeExe','FbneoDll')){Set-Variable -Name $name -Value (Resolve-Path -LiteralPath (Get-Variable -Name $name -ValueOnly)).Path}
$build=Join-Path $root 'build'
$dist=Join-Path $root 'dist'
New-Item -ItemType Directory -Force $build,$dist | Out-Null
$zipMarker=Join-Path $build 'latest-portable-zip.txt'
$stageMarker=Join-Path $build 'latest-portable-stage.txt'
Remove-Item -LiteralPath $zipMarker,$stageMarker -Force -ErrorAction SilentlyContinue
$versionMatches=[regex]::Matches([IO.File]::ReadAllText((Join-Path $root 'game/project.godot')), '(?m)^config/version="([0-9]+\.[0-9]+\.[0-9]+)"[ \t\r]*$')
if($versionMatches.Count -ne 1){throw 'Expected exactly one valid config/version in game/project.godot'}
$version=$versionMatches[0].Groups[1].Value
& $NodeExe (Join-Path $PSScriptRoot 'check-rom-free.cjs')
if($LASTEXITCODE -ne 0){throw 'Source audit failed'}
$template=Join-Path $build 'portable-template.exe'
Copy-Item -LiteralPath $WindowsTemplate -Destination $template -Force
# Keep the Godot export template's PE resources intact: modifying its icon before
# the embedded PCK is appended can make the Windows game fail during startup.
$preset=Join-Path $root 'game/export_presets.cfg'
$original=[IO.File]::ReadAllText($preset)
try {
 $templatePath=$template.Replace('\','/')
 $configured=$original.Replace('custom_template/debug=""','custom_template/debug="'+$templatePath+'"').Replace('custom_template/release=""','custom_template/release="'+$templatePath+'"')
 [IO.File]::WriteAllText($preset,$configured,[Text.UTF8Encoding]::new($false))
 & $Godot --headless --path (Join-Path $root 'game') --editor --import --quit
 if($LASTEXITCODE -ne 0){throw 'Godot import failed'}
 & $Godot --headless --path (Join-Path $root 'game') --export-release 'Windows ROM Import'
 if($LASTEXITCODE -ne 0){throw 'Godot export failed'}
} finally {[IO.File]::WriteAllText($preset,$original,[Text.UTF8Encoding]::new($false))}
$stage=Join-Path $build ('portable-stage-'+[Guid]::NewGuid().ToString('N'))
$runtime=Join-Path $stage 'Runtime'
$import=Join-Path $stage 'ImportTools'
$docs=Join-Path $stage 'Docs'
New-Item -ItemType Directory -Force $stage,$runtime,$import,$docs | Out-Null
Copy-Item -LiteralPath (Join-Path $root 'build/Moon-Patrol.exe') -Destination (Join-Path $runtime 'Moon-Patrol-Game.exe')
Copy-Item -LiteralPath $NodeExe -Destination (Join-Path $import 'node.exe')
Copy-Item -LiteralPath $FbneoDll -Destination (Join-Path $import 'fbneo_libretro.dll')
Copy-Item (Join-Path $root 'installer/Import/*.cjs'),(Join-Path $root 'installer/Import/*LICENSE.txt'),(Join-Path $root 'installer/rom-manifest.txt') -Destination $import
& (Join-Path $PSScriptRoot 'compile-managed.ps1') -Output (Join-Path $import 'RenderAudio.exe') -Sources @((Join-Path $root 'installer/Import/RenderAudio.cs'))
if($LASTEXITCODE -ne 0){throw 'Audio renderer compilation failed'}
# Compile the complete executable/importer inventory into the starter itself.
$inventory=@(Get-ChildItem -LiteralPath $import,$runtime -File | Sort-Object FullName | ForEach-Object {
 $name=$_.FullName.Substring($stage.Length+1).Replace('\','/')
 [ordered]@{name=$name;bytes=$_.Length;sha256=(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()}
})
$integrity=Join-Path $build 'BundledIntegrity.cs'
$checks=@($inventory | ForEach-Object {'Check(root,"'+$_.name+'","'+$_.sha256+'");'}) -join "
"
$code=@'
using System;using System.IO;using System.Security.Cryptography;
static class BundledIntegrity {
 static void Check(string root,string relative,string expected) {
  string file=Path.Combine(root,relative.Replace('/',Path.DirectorySeparatorChar));
  using(var input=File.OpenRead(file))using(var sha=SHA256.Create()) {
   string actual=BitConverter.ToString(sha.ComputeHash(input)).Replace("-","").ToLowerInvariant();
   if(actual!=expected)throw new IOException("Package integrity check failed: "+relative+". Restore the original download.");
  }
 }
 public static void Verify(string root) { CHECKS }
}
'@
[IO.File]::WriteAllText($integrity,$code.Replace('CHECKS',$checks),[Text.UTF8Encoding]::new($false))
& (Join-Path $PSScriptRoot 'compile-managed.ps1') -Output (Join-Path $stage 'Moon-Patrol.exe') -Target winexe -Sources @((Join-Path $root 'launcher/MoonPatrol.cs'),(Join-Path $root 'launcher/LauncherForm.cs'),(Join-Path $root 'launcher/AchievementChannel.cs'),$integrity)
if($LASTEXITCODE -ne 0){throw 'Portable entry point compilation failed'}
$inventory+=@([ordered]@{name='Moon-Patrol.exe';bytes=(Get-Item (Join-Path $stage 'Moon-Patrol.exe')).Length;sha256=(Get-FileHash -LiteralPath (Join-Path $stage 'Moon-Patrol.exe') -Algorithm SHA256).Hash.ToLowerInvariant()})
[IO.File]::WriteAllText((Join-Path $stage 'BUILD-INVENTORY.json'),(ConvertTo-Json -InputObject ([ordered]@{format=1;version=$version;files=$inventory}) -Depth 5),[Text.UTF8Encoding]::new($false))
Copy-Item -LiteralPath (Join-Path $root 'recomplauncher.json') -Destination $stage
Copy-Item -LiteralPath (Join-Path $root 'README.md'),(Join-Path $root 'THIRD-PARTY-NOTICES.md') -Destination $docs
Copy-Item -LiteralPath (Join-Path $root 'LICENSE'),(Join-Path $root 'LICENSE-SCOPE.md') -Destination $docs
Copy-Item (Join-Path $root 'docs/*.md') -Destination $docs
Copy-Item -LiteralPath (Join-Path $root 'docs/achievements.template.json') -Destination $docs
Copy-Item -LiteralPath (Join-Path $root 'licenses') -Destination $docs -Recurse
$art=Join-Path $docs 'launcher-art'
New-Item -ItemType Directory -Force $art | Out-Null
Copy-Item -LiteralPath (Join-Path $root 'launcher/assets/moon-patrol-launcher-background.jpg'),(Join-Path $root 'launcher/assets/moon-patrol-hd-remake-logo.png') -Destination $art
$output=Join-Path $dist ('Moon-Patrol-HD-'+$version+'-Windows-x64.zip')
Add-Type -AssemblyName System.IO.Compression.FileSystem
# Never include generated GameData, ROMs, recompdata, keys or player settings.
if(Test-Path -LiteralPath $output){Remove-Item -LiteralPath $output}
[IO.Compression.ZipFile]::CreateFromDirectory($stage,$output,[IO.Compression.CompressionLevel]::Optimal,$false)
& $NodeExe (Join-Path $PSScriptRoot 'check-portable.cjs') $output
if($LASTEXITCODE -ne 0){throw 'Portable payload audit failed'}
[IO.File]::WriteAllText($stageMarker,$stage,[Text.UTF8Encoding]::new($false))
[IO.File]::WriteAllText($zipMarker,$output,[Text.UTF8Encoding]::new($false))
Get-FileHash -LiteralPath $output -Algorithm SHA256
