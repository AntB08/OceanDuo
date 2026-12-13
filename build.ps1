$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath $PSScriptRoot
try {
 $argsList = @('/nologo','/target:winexe','/optimize+','/platform:x64','/codepage:65001','/out:OceanDuo-Setup.exe','/r:System.Windows.Forms.dll','/r:System.Drawing.dll')
 $models = @('captain.glb','coral.glb','burger.glb','pigeon.glb','banana.glb','duck.glb')
 if (!(Test-Path -LiteralPath '.\OceanDuo\captain.glb') -or !(Test-Path -LiteralPath '.\OceanDuo\coral.glb')) {
   & python 'models.py'
   if ($LASTEXITCODE -ne 0) {throw 'Model generation failed'}
 }
 if ($models | Where-Object { !(Test-Path -LiteralPath (Join-Path '.\OceanDuo' $_)) }) {
   & python -B 'helpers.py'
   if ($LASTEXITCODE -ne 0) {throw 'Helper generation failed'}
 }
 $assets = @('cups.glb','drone.glb','cosmic.glb','arrival.wav','hover.wav')
 if ($assets | Where-Object { !(Test-Path -LiteralPath (Join-Path '.\OceanDuo' $_)) }) {
   & python -B 'factory.py'
   if ($LASTEXITCODE -ne 0) {throw 'Art generation failed'}
 }
 $models += $assets
 foreach($f in Get-ChildItem -LiteralPath '.\OceanDuo' -File | Where-Object { $_.Extension -eq '.gd' -or $models -contains $_.Name } | Sort-Object Name) {
   $argsList += ('/resource:OceanDuo\'+$f.Name+','+$f.Name)
 }
 & "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" @argsList 'setup.cs'
 if($LASTEXITCODE -ne 0){throw "Compilation failed"}
} finally { Pop-Location }
