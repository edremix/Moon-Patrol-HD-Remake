param([Parameter(Mandatory=$true)][string]$Godot)
$ErrorActionPreference='Stop'
$root=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$Godot=(Resolve-Path -LiteralPath $Godot).Path
$build=Join-Path $root 'build/achievement-tests'
New-Item -ItemType Directory -Force $build | Out-Null
$exe=Join-Path $build 'AchievementChannelTest.exe'
$csc=Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
& $csc /nologo /target:exe /r:System.Web.Extensions.dll ('/out:'+$exe) (Join-Path $root 'launcher/AchievementChannel.cs') (Join-Path $root 'tests/AchievementChannelTest.cs')
if($LASTEXITCODE -ne 0){throw 'Achievement channel compilation failed'}
& node (Join-Path $root 'tests/achievement-channel.cjs') $exe
if($LASTEXITCODE -ne 0){throw 'Achievement channel test failed'}
& $Godot --headless --path (Join-Path $root 'game') --script (Join-Path $root 'tests/achievement_events_test.gd')
if($LASTEXITCODE -ne 0){throw 'Achievement tracker test failed'}
