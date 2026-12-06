<#
.SYNOPSIS
    Re-exports local modifications from DolRecomp, ModernGekko, and RecompCore
    into GabriRecomp/patches/ and updates commit pins if needed.
#>
[CmdletBinding()]
param(
    [string]$WorkspaceRoot = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$patchesDir = Join-Path $repoRoot "patches"
New-Item -ItemType Directory -Force -Path $patchesDir | Out-Null

$dolRecompDir = Join-Path $WorkspaceRoot "DolRecomp"
$modernGekkoDir = Join-Path $WorkspaceRoot "ModernGekko-Template\lib\ModernGekko"
$recompCoreDir = Join-Path $modernGekkoDir "vendor\dolphin"

$exports = @(
    @{ Name = "DolRecomp";   Dir = $dolRecompDir;   Out = (Join-Path $patchesDir "dolrecomp.patch");   Paths = @() },
    @{ Name = "ModernGekko"; Dir = $modernGekkoDir; Out = (Join-Path $patchesDir "moderngekko.patch"); Paths = @("src") },
    @{ Name = "RecompCore";  Dir = $recompCoreDir;  Out = (Join-Path $patchesDir "recompcore.patch");  Paths = @("GXRuntime", "Source", "module-template") }
)

foreach ($item in $exports) {
    if (-not (Test-Path $item.Dir)) {
        throw "Directory not found for $($item.Name): $($item.Dir)"
    }
    $args = @("-C", $item.Dir, "diff", "--binary", "--output=$($item.Out)")
    if ($item.Paths.Count -gt 0) {
        $args += "--"
        $args += $item.Paths
    }
    & git @args
    if ($LASTEXITCODE -ne 0) {
        throw "git diff failed for $($item.Name)"
    }
    Write-Host "Exported $($item.Name) -> $($item.Out)"
}

Write-Host "`nGabriRecomp git status:"
& git -C $repoRoot status -sb
