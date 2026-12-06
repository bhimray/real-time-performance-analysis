param([Parameter(Mandatory)][string]$ProjectRoot)

$configFolder = Join-Path $ProjectRoot 'config'
$computerName = ([string]$env:COMPUTERNAME).Trim().ToLowerInvariant()
$configFile = Join-Path $configFolder "local.$computerName.json"
$account = ([string]$env:USERNAME).Trim().ToLowerInvariant()
$accountFile = Join-Path $configFolder "local.account.$account.json"
if (!(Test-Path -LiteralPath $configFile -PathType Leaf) -and $account -and
    (Test-Path -LiteralPath $accountFile -PathType Leaf)) {
    $configFile = $accountFile
}
$profiles = Get-ChildItem -LiteralPath $configFolder -Filter 'local.*.json' -File |
    Where-Object { $_.Name -ne 'local.example.json' }
if (!$profiles) {
    $configFile = Join-Path $configFolder 'local.json'
}
if (!(Test-Path -LiteralPath $configFile -PathType Leaf)) {
    throw "Local settings for $computerName are missing. Expected $configFile."
}

$config = Get-Content -LiteralPath $configFile -Raw | ConvertFrom-Json
if (!$config.acados_root) { throw "Set acados_root in $configFile." }
if (!$config.cmake_executable) {
    $bundledCmake = 'dependencies/cmake/cmake-3.31.8-windows-x86_64/bin/cmake.exe'
    $config | Add-Member -NotePropertyName cmake_executable -NotePropertyValue $bundledCmake -Force
}
foreach ($name in @('acados_root', 'cmake_executable')) {
    if ($config.$name -notmatch '^(?:[a-z]:[/\\]|[/\\]{2})') {
        $config.$name = Join-Path $ProjectRoot $config.$name
    }
}
$config
