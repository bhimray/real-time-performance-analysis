$ErrorActionPreference = 'Stop'
$stagingRoot = $PSScriptRoot
$projectRoot = 'C:\Users\zxw240006\Documents\bxr240009\real-time-performance-analysis-R2024b'
$resolvedProjectRoot = [System.IO.Path]::GetFullPath($projectRoot)
if ($resolvedProjectRoot -ne $projectRoot) { throw 'Unexpected project path.' }
$relativeModel = 'models\harnesses\nmpc_controller_updated_R2024b.slx'
$activeModel = Join-Path $projectRoot $relativeModel
$baselineModel = Join-Path $stagingRoot 'before\nmpc_controller_updated_R2024b.slx'
$instrumentedModel = Join-Path $stagingRoot $relativeModel
if ((Get-FileHash -LiteralPath $activeModel).Hash -ne (Get-FileHash -LiteralPath $baselineModel).Hash) {
    throw 'Active model changed after the inventory. Refusing to overwrite newer changes.'
}
$backupRoot = Join-Path $projectRoot ('.logging-backups\' + (Get-Date -Format 'yyyyMMdd_HHmmss_fff'))
New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null
Copy-Item -LiteralPath $activeModel -Destination (Join-Path $backupRoot 'nmpc_controller_updated_R2024b.slx')
$packageRoot = Join-Path $projectRoot 'instrumentation\signal_logging'
New-Item -ItemType Directory -Path $packageRoot -Force | Out-Null
foreach ($sourceFile in Get-ChildItem -LiteralPath $stagingRoot -Recurse -File) {
    if ($sourceFile.FullName -match '[\\/](__pycache__|slprj)[\\/]' -or $sourceFile.Extension -in @('.pyc','.slxc','.autosave')) { continue }
    $relativeFile = $sourceFile.FullName.Substring($stagingRoot.Length + 1)
    $destinationFile = Join-Path $packageRoot $relativeFile
    New-Item -ItemType Directory -Path (Split-Path -Parent $destinationFile) -Force | Out-Null
    Copy-Item -LiteralPath $sourceFile.FullName -Destination $destinationFile -Force
}
Copy-Item -LiteralPath $instrumentedModel -Destination $activeModel -Force
if ((Get-FileHash -LiteralPath $activeModel).Hash -ne (Get-FileHash -LiteralPath $instrumentedModel).Hash) {
    throw 'Installed model hash mismatch.'
}
Write-Output "Installed model: $activeModel"
Write-Output "Catalogs and validation: $packageRoot"
Write-Output "Backup: $backupRoot"
