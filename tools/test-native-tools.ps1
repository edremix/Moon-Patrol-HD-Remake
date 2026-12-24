param([Parameter(Mandatory=$true)][string]$PackageFolder)
$ErrorActionPreference='Stop'
$PackageFolder=(Resolve-Path -LiteralPath $PackageFolder).Path
$root=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$probe=Join-Path $root ('build/native-tool-tests-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $probe | Out-Null
function Invoke-Tool([string]$Program,[string[]]$Arguments,[string]$Data='') {
 $info=[Diagnostics.ProcessStartInfo]::new($Program)
 $info.UseShellExecute=$false;$info.CreateNoWindow=$true;$info.RedirectStandardOutput=$true;$info.RedirectStandardError=$true
 foreach($arg in $Arguments){$info.ArgumentList.Add($arg)}
 if($Data){$info.Environment['RECOMPLAUNCHER_DATA']=$Data;$info.Environment['RECOMPLAUNCHER']='1'}
 $process=[Diagnostics.Process]::Start($info)
 $output=$process.StandardOutput.ReadToEndAsync();$errorText=$process.StandardError.ReadToEndAsync()
 if(-not $process.WaitForExit(30000)){$process.Kill($true);throw 'Native tool guard timed out'}
 return @{Code=$process.ExitCode;Text=$output.GetAwaiter().GetResult()+$errorText.GetAwaiter().GetResult()}
}
$inventory=Get-Content (Join-Path $PackageFolder 'BUILD-INVENTORY.json') -Raw | ConvertFrom-Json
foreach($entry in $inventory.files){
 $file=Join-Path $PackageFolder $entry.name
 if((Get-Item $file).Length -ne $entry.bytes -or (Get-FileHash $file -Algorithm SHA256).Hash.ToLowerInvariant() -ne $entry.sha256){throw ('Inventory mismatch: '+$entry.name)}
}
foreach($name in @('Moon-Patrol.exe','ImportTools/RenderAudio.exe')) {
 $identity=[Diagnostics.FileVersionInfo]::GetVersionInfo((Join-Path $PackageFolder $name))
 if($identity.CompanyName -ne 'edremix' -or $identity.ProductName -ne 'Moon Patrol HD Remake' -or $identity.FileVersion -ne '1.3.0.0' -or -not $identity.FileDescription){throw ('Missing native identity: '+$name)}
}
$helper=Join-Path $probe 'RenderAudio.exe'
& (Join-Path $PSScriptRoot 'compile-managed.ps1') -Output $helper -Sources @((Join-Path $root 'installer/Import/RenderAudio.cs'))
if((Get-FileHash $helper).Hash -ne (Get-FileHash (Join-Path $PackageFolder 'ImportTools/RenderAudio.exe')).Hash){throw 'Renderer repeated-build hash mismatch'}
$scratch=Join-Path $probe 'scratch';New-Item -ItemType Directory $scratch | Out-Null
[IO.File]::WriteAllText((Join-Path $scratch 'mpatrol.zip'),'guard test; no original game data')
$core=Join-Path $probe 'fbneo_libretro.dll';[IO.File]::WriteAllText($core,'guard test; not executable code')
$result=Invoke-Tool $helper @($core,$scratch,(Join-Path $scratch 'mpatrol.zip'),'24','1200')
if($result.Code -ne 2 -or $result.Text -notmatch 'core checksum mismatch'){throw 'Changed core was not refused'}
$result=Invoke-Tool $helper @((Join-Path $probe 'other.dll'),$scratch,(Join-Path $scratch 'mpatrol.zip'),'24','1200')
if($result.Code -ne 2 -or $result.Text -notmatch 'Only the bundled'){throw 'Arbitrary library was not refused'}
$longScratch=$scratch.PadRight(225,'x')
$result=Invoke-Tool $helper @($core,$longScratch,(Join-Path $longScratch 'mpatrol.zip'),'24','1200')
if($result.Code -ne 2 -or $result.Text -notmatch 'path is too long'){throw 'Legacy core path guard failed'}
$changed=Join-Path $probe 'changed-package';New-Item -ItemType Directory $changed | Out-Null
foreach($name in @('Moon-Patrol.exe','ImportTools','Runtime')){Copy-Item (Join-Path $PackageFolder $name) $changed -Recurse}
[IO.File]::AppendAllText((Join-Path $changed 'ImportTools/decode-assets.cjs'),"`n// benign integrity-test modification`n")
$result=Invoke-Tool (Join-Path $changed 'Moon-Patrol.exe') @('--prepare') (Join-Path $probe 'data')
if($result.Code -ne 3 -or $result.Text -notmatch 'Package integrity check failed'){throw 'Changed importer was not refused before execution'}
'NATIVE TOOLS PASS: version identity, inventory, deterministic rebuild, core pin, arbitrary-library rejection, long-path guard and starter tamper rejection.'
