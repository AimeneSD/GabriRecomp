param(
  [switch]$SkipRuntimeBuild,
  [switch]$Standalone,
  [int]$Jobs = 12
)

$ErrorActionPreference = "Stop"

$RootDir = "C:\Users\ansem\Documents\recompProjects"
$MsysBin = "C:\msys64\ucrt64\bin"
$RuntimeBuildDir = Join-Path $RootDir "ModernGekko-Template\lib\ModernGekko\build"
$RunnerExe = Join-Path $RuntimeBuildDir "moderngekko-run.exe"
$ModuleDll = "C:\mg4\RIUPAF\gRIUPAF_recomp.dll"
$LauncherDir = Join-Path $RootDir "launcher"
$LauncherCpp = Join-Path $LauncherDir "onepiece_launcher.cpp"
$IconPng = Join-Path $RootDir "icon.png"
$IcoFile = Join-Path $LauncherDir "onepiece.ico"
$RcFile = Join-Path $LauncherDir "onepiece.rc"
$ResObj = Join-Path $LauncherDir "onepiece_rc.o"
$OutExe = Join-Path $RootDir "OnePieceUC2.exe"

$env:PATH = "$MsysBin;" + $env:PATH

if (-not (Test-Path $LauncherDir)) {
  New-Item -ItemType Directory -Path $LauncherDir -Force | Out-Null
}
if (-not (Test-Path $LauncherCpp)) {
  throw "Source du lanceur introuvable : $LauncherCpp"
}

if (-not $SkipRuntimeBuild) {
  Write-Host "[1/3] Compilation de moderngekko-run.exe (--target moderngekko-run, -j $Jobs)..."
  & cmake --build $RuntimeBuildDir --target moderngekko-run -j $Jobs
  if ($LASTEXITCODE -ne 0) {
    throw "Echec de cmake --build --target moderngekko-run (code $LASTEXITCODE)."
  }
} else {
  Write-Host "[1/3] Compilation du runtime ignoree (-SkipRuntimeBuild)."
}

$LinkInputs = @($LauncherCpp)

if (Test-Path $IconPng) {
  Write-Host "[2/3] Generation de l'icone Windows depuis icon.png..."
  $pngBytes = [System.IO.File]::ReadAllBytes($IconPng)
  if ($pngBytes.Length -lt 24 -or
      $pngBytes[0] -ne 0x89 -or $pngBytes[1] -ne 0x50 -or
      $pngBytes[2] -ne 0x4E -or $pngBytes[3] -ne 0x47) {
    throw "icon.png n'est pas un fichier PNG valide : $IconPng"
  }

  [uint32]$width = ([uint32]$pngBytes[16] -shl 24) -bor ([uint32]$pngBytes[17] -shl 16) -bor ([uint32]$pngBytes[18] -shl 8) -bor [uint32]$pngBytes[19]
  [uint32]$height = ([uint32]$pngBytes[20] -shl 24) -bor ([uint32]$pngBytes[21] -shl 16) -bor ([uint32]$pngBytes[22] -shl 8) -bor [uint32]$pngBytes[23]
  [byte]$icoW = if ($width -ge 256) { 0 } else { [byte]$width }
  [byte]$icoH = if ($height -ge 256) { 0 } else { [byte]$height }

  $ms = New-Object System.IO.MemoryStream
  $bw = New-Object System.IO.BinaryWriter($ms)
  # ICONDIR (6 bytes)
  $bw.Write([uint16]0)
  $bw.Write([uint16]1)
  $bw.Write([uint16]1)
  # ICONDIRENTRY (16 bytes)
  $bw.Write($icoW)
  $bw.Write($icoH)
  $bw.Write([byte]0)
  $bw.Write([byte]0)
  $bw.Write([uint16]1)
  $bw.Write([uint16]32)
  $bw.Write([uint32]$pngBytes.Length)
  $bw.Write([uint32]22)
  # Raw PNG payload
  $bw.Write($pngBytes)
  $bw.Flush()
  [System.IO.File]::WriteAllBytes($IcoFile, $ms.ToArray())
  $bw.Dispose()
  $ms.Dispose()

  [System.IO.File]::WriteAllText($RcFile, "1 ICON `"onepiece.ico`"`r`n", [System.Text.Encoding]::ASCII)
  & windres.exe --include-dir $LauncherDir -i $RcFile -o $ResObj
  if ($LASTEXITCODE -ne 0) {
    throw "Echec de windres.exe (code $LASTEXITCODE)."
  }
  $LinkInputs += $ResObj
} else {
  Write-Host "[2/3] icon.png absent, compilation sans icone personnalisee."
}

Write-Host "[3/3] Compilation de $OutExe..."
$GxxArgs = @(
  "-O2",
  "-municode",
  "-mwindows",
  "-static",
  "-static-libgcc",
  "-static-libstdc++"
) + $LinkInputs + @(
  "-o", $OutExe,
  "-luser32"
)

& g++.exe @GxxArgs
if ($LASTEXITCODE -ne 0) {
  throw "Echec de g++.exe (code $LASTEXITCODE)."
}

if ($Standalone) {
  $DistDir = Join-Path $RootDir "dist\OnePieceUC2"
  Write-Host "[Standalone] Creation du package autonome dans $DistDir..."
  if (-not (Test-Path $DistDir)) {
    New-Item -ItemType Directory -Path $DistDir -Force | Out-Null
  }

  Copy-Item -Path $OutExe -Destination (Join-Path $DistDir "OnePieceUC2.exe") -Force
  if (-not (Test-Path $RunnerExe)) {
    throw "moderngekko-run.exe introuvable : $RunnerExe"
  }
  Copy-Item -Path $RunnerExe -Destination (Join-Path $DistDir "moderngekko-run.exe") -Force

  if (-not (Test-Path $ModuleDll)) {
    throw "gRIUPAF_recomp.dll introuvable : $ModuleDll"
  }
  Copy-Item -Path $ModuleDll -Destination (Join-Path $DistDir "gRIUPAF_recomp.dll") -Force

  $Visited = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
  $Queue = New-Object 'System.Collections.Generic.Queue[string]'
  $Queue.Enqueue((Join-Path $DistDir "OnePieceUC2.exe"))
  $Queue.Enqueue((Join-Path $DistDir "moderngekko-run.exe"))
  $Queue.Enqueue((Join-Path $DistDir "gRIUPAF_recomp.dll"))

  $CopiedDlls = 0
  while ($Queue.Count -gt 0) {
    $Current = $Queue.Dequeue()
    if (-not (Test-Path $Current)) { continue }
    $Imports = & objdump.exe -p $Current 2>$null | Select-String "DLL Name:\s+(\S+)"
    foreach ($Match in $Imports) {
      $DllName = $Match.Matches[0].Groups[1].Value
      if ($Visited.Contains($DllName)) { continue }
      $Visited.Add($DllName) | Out-Null

      $MsysDll = Join-Path $MsysBin $DllName
      if (Test-Path $MsysDll) {
        $DestDll = Join-Path $DistDir $DllName
        Copy-Item -Path $MsysDll -Destination $DestDll -Force
        $Queue.Enqueue($DestDll)
        $CopiedDlls++
      }
    }
  }
  Write-Host "[Standalone] $CopiedDlls DLL(s) MSYS2/UCRT64 copiee(s) dans $DistDir."
  Write-Host "[Standalone] Copie ou place aussi le dossier OnePieceCruise2 dans $DistDir si tu deplaces ce dossier sur un autre PC."
}

$OutInfo = Get-Item $OutExe
$OutSizeKB = [math]::Round($OutInfo.Length / 1024.0, 1)
Write-Host ""
Write-Host "Build termine avec succes !"
Write-Host "  Executable : $($OutInfo.FullName)"
Write-Host "  Taille     : $($OutInfo.Length) octets ($OutSizeKB Ko)"
Write-Host "  Double-clique sur OnePieceUC2.exe pour lancer le jeu (F1 = menu overlay)."
