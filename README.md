# GabriRecomp

Native PC static recompilation of **One Piece: Unlimited Cruise 2** (Wii PAL — `RIUPAF`), built on the **ExpansionPak** toolchain (`DolRecomp` + `ModernGekko` + `RecompCore`).

> [!IMPORTANT]
> **Legal Notice:**  
> This repository **does not contain any copyrighted game files** (`main.dol`, ISO/WBFS/RVZ images, game assets, or recompiled game DLLs).  
> Future public releases will provide a standalone Windows `.exe` launcher where users point to their own legal dump of the game.

---

## Current Status

- **Target game:** *One Piece: Unlimited Cruise 2* (`RIUPAF`, Wii PAL)
- **Rendering:** Working 3D Vulkan backend (`fallback=0`, `smc_failed=0`)
- **Performance:** ~100 FPS on the heavy 3D scene and 143.9 FPS elsewhere with `--fps 144` (Pass #20); 60 FPS is the default in the launcher
- **Launcher:** `OnePieceUC2.exe` (see [`OnePieceUC2/`](OnePieceUC2/)) - double-click to play, build with `OnePieceUC2/build_onepiece_exe.ps1` (`-SkipRuntimeBuild`, `-Standalone`)
- **In-game overlay (F1):** language, display mode (windowed/fullscreen/borderless), audio, controllers (SDL3: Switch Pro / Joy-Con), `Redemarrer le jeu` button
- **Known issues:** `Load State` may report an error in some cases; controller/keyboard fix after the overlay profile bug is untested in-game
- **Goal:** Stable 120-144 FPS at 1.0x speed

---

## Repository Structure

Local modifications are tracked as clean patches applied on top of the upstream commits pinned in [`patches/UPSTREAM_VERSIONS.json`](patches/UPSTREAM_VERSIONS.json):

| File | Upstream target | Scope |
|---|---|---|
| [`patches/dolrecomp.patch`](patches/dolrecomp.patch) | `ExpansionPak/DolRecomp` | 22 files (LLVM emitter, register state, FPR/PSQ, memory service, chunking) |
| [`patches/moderngekko.patch`](patches/moderngekko.patch) | `ExpansionPak/ModernGekko` | 2 files (`dolphin_runtime.cpp`, `game.cpp`) |
| [`patches/recompcore.patch`](patches/recompcore.patch) | `ExpansionPak/RecompCore` | 8 files (`GXRuntime`, `StaticRecompCore`, `Memmap`, module export tables) |
| [`scripts/sync_patches.ps1`](scripts/sync_patches.ps1) | Local workspace | Re-exports all 3 patches from local upstream clones |
| [`scripts/apply_patches.ps1`](scripts/apply_patches.ps1) | Local workspace | Applies all 3 patches onto upstream clones |

| [`OnePieceUC2/`](OnePieceUC2/) | Local workspace | Launcher source, build script, handoff doc, `patches/DolRecomp.patch` + `patches/ModernGekko.patch` (Pass #20 + F1 overlay) |

---

## Development Usage

### Update patches after local changes

From the root of `GabriRecomp`:

```powershell
pwsh -File .\scripts\sync_patches.ps1
```

### Apply patches to a fresh workspace

```powershell
pwsh -File .\scripts\apply_patches.ps1 -CheckoutPinnedCommits
```
