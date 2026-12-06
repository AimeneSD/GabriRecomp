<#
.SYNOPSIS
    Applies GabriRecomp patches (DolRecomp, ModernGekko, RecompCore) to a local workspace.
#>
[CmdletBinding()]
param(
    [string]$WorkspaceRoot = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)),
    [switch]$CheckoutPinnedCommits
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$patchesDir = Join-Path $repoRoot "patches"
$versionsPath = Join-Path $patchesDir "UPSTREAM_VERSIONS.json"
$versions = Get-Content -Raw -Path $versionsPath | ConvertFrom-Json

$targets = @(
    @{
        Name   = "DolRecomp"
        Dir    = (Join-Path $WorkspaceRoot "DolRecomp")
        Patch  = (Join-Path $patchesDir "dolrecomp.patch")
        Commit = $versions.upstreams.DolRecomp.commit
    },
    @{
        Name   = "ModernGekko"
        Dir    = (Join-Path $WorkspaceRoot "ModernGekko-Template\lib\ModernGekko")
        Patch  = (Join-Path $patchesDir "moderngekko.patch")
        Commit = $versions.upstreams.ModernGekko.commit
    },
    @{
        Name   = "RecompCore"
        Dir    = (Join-Path $WorkspaceRoot "ModernGekko-Template\lib\ModernGekko\vendor\dolphin")
        Patch  = (Join-Path $patchesDir "recompcore.patch")
        Commit = $versions.upstreams.RecompCore.commit
    }
)

foreach ($t in $targets) {
    if (-not (Test-Path $t.Dir)) {
        throw "Target repo not found for $($t.Name): $($t.Dir)"
    }
    if (-not (Test-Path $t.Patch)) {
        throw "Patch file not found: $($t.Patch)"
    }

    if ($CheckoutPinnedCommits) {
        Write-Host "Checking out pinned commit $($t.Commit) in $($t.Name)..."
        & git -C $t.Dir checkout $t.Commit
        if ($LASTEXITCODE -ne 0) {
            throw "git checkout failed for $($t.Name)"
        }
    }

    & git -C $t.Dir apply --check $t.Patch 2>$null
    if ($LASTEXITCODE -eq 0) {
        & git -C $t.Dir apply $t.Patch
        if ($LASTEXITCODE -ne 0) {
            throw "git apply failed for $($t.Name)"
        }
        Write-Host "Applied $($t.Patch) -> $($t.Name)"
    } else {
        Write-Warning "Patch $($t.Patch) did not apply cleanly to $($t.Name) (maybe already applied or different base commit)."
    }
}
