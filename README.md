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
- **Performance:** Improved from ~1 FPS to **40+ FPS** on the live 3D title screen (LLVM `DolRecomp` emitter passes, `ModernGekko` runtime, and `RecompCore` memory/pipeline optimizations)
- **Goal:** Reach a stable 50–60 FPS and package a simple Windows `.exe` launcher for end users.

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
