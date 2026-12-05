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
& $NodeExe (Join-Path $PSScriptRoot 'check-rom-free.cjs')
if($LASTEXITCODE -ne 0){throw 'Source audit failed'}
$template=Join-Path $build 'portable-template.exe'
Copy-Item -LiteralPath $WindowsTemplate -Destination $template -Force
& (Join-Path $root 'game/tools/set-windows-icon.ps1') -Executable $template -Icon (Join-Path $root 'game/assets/icon.ico')
$preset=Join-Path $root 'game/export_presets.cfg'
$original=[IO.File]::ReadAllText($preset)
try {
 $configured=$original.Replace('custom_template/release=""','custom_template/release="'+$template.Replace('\','/')+'"')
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
$csc=Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
& $csc /nologo /target:exe /platform:x64 ('/out:'+(Join-Path $import 'RenderAudio.exe')) (Join-Path $root 'installer/Import/RenderAudio.cs')
if($LASTEXITCODE -ne 0){throw 'Audio renderer compilation failed'}
& $csc /nologo /target:winexe /platform:x64 /r:System.Web.Extensions.dll /r:System.Windows.Forms.dll ('/win32icon:'+(Join-Path $root 'game/assets/icon.ico')) ('/out:'+(Join-Path $stage 'Moon-Patrol.exe')) (Join-Path $root 'launcher/MoonPatrol.cs') (Join-Path $root 'launcher/AchievementChannel.cs')
if($LASTEXITCODE -ne 0){throw 'Portable entry point compilation failed'}
Copy-Item -LiteralPath (Join-Path $root 'recomplauncher.json') -Destination $stage
Copy-Item -LiteralPath (Join-Path $root 'README.md'),(Join-Path $root 'THIRD-PARTY-NOTICES.md') -Destination $docs
Copy-Item (Join-Path $root 'docs/*.md') -Destination $docs
Copy-Item -LiteralPath (Join-Path $root 'docs/achievements.template.json') -Destination $docs
Copy-Item -LiteralPath (Join-Path $root 'licenses') -Destination $docs -Recurse
$output=Join-Path $dist 'Moon-Patrol-HD-1.1.3-Windows-x64.zip'
Add-Type -AssemblyName System.IO.Compression.FileSystem
# Never include generated GameData, ROMs, recompdata, keys or player settings.
if(Test-Path -LiteralPath $output){Remove-Item -LiteralPath $output}
[IO.Compression.ZipFile]::CreateFromDirectory($stage,$output,[IO.Compression.CompressionLevel]::Optimal,$false)
& $NodeExe (Join-Path $PSScriptRoot 'check-portable.cjs') $output
if($LASTEXITCODE -ne 0){throw 'Portable payload audit failed'}
[IO.File]::WriteAllText((Join-Path $build 'latest-portable-stage.txt'),$stage,[Text.UTF8Encoding]::new($false))
Get-FileHash -LiteralPath $output -Algorithm SHA256
