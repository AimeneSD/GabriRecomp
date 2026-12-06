# GabriRecomp

Recompilation statique PC native de **One Piece: Unlimited Cruise 2** (Wii PAL — `RIUPAF`), basée sur la suite **ExpansionPak** (`DolRecomp` + `ModernGekko` + `RecompCore`).

> [!IMPORTANT]
> **Avis légal / Legal Notice :**  
> Ce dépôt **ne contient aucun fichier protégé par le droit d'auteur** (`main.dol`, ISO/WBFS/RVZ, assets du jeu ou DLL recompilées).  
> À terme, une Release publique fournira un launcher `.exe` autonome dans lequel l'utilisateur pointera vers son propre dump légal du jeu.

---

## État actuel du projet

- **Jeu cible :** *One Piece: Unlimited Cruise 2* (`RIUPAF`, Wii PAL)
- **Rendu :** Vulkan 3D fonctionnel (`fallback=0`, `smc_failed=0`)
- **Performances :** progression de ~1 FPS → **40+ FPS** sur l'écran titre 3D (optimisations LLVM `DolRecomp`, runtime `ModernGekko`, mémoire & pipeline `RecompCore`)
- **Objectif :** atteindre 50–60 FPS stables puis empaqueter un launcher Windows (`.exe`) simple pour les utilisateurs finaux.

---

## Structure du dépôt

Les modifications sont versionnées sous forme de patches propres appliqués par-dessus les dépôts upstream épinglés dans [`patches/UPSTREAM_VERSIONS.json`](patches/UPSTREAM_VERSIONS.json) :

| Fichier | Cible upstream | Portée actuelle |
|---|---|---|
| [`patches/dolrecomp.patch`](patches/dolrecomp.patch) | `ExpansionPak/DolRecomp` | 22 fichiers (émetteur LLVM, registres, FPR/PSQ, mémoire, chunking) |
| [`patches/moderngekko.patch`](patches/moderngekko.patch) | `ExpansionPak/ModernGekko` | 2 fichiers (`dolphin_runtime.cpp`, `game.cpp`) |
| [`patches/recompcore.patch`](patches/recompcore.patch) | `ExpansionPak/RecompCore` | 8 fichiers (`GXRuntime`, `StaticRecompCore`, `Memmap`, tables modules) |
| [`scripts/sync_patches.ps1`](scripts/sync_patches.ps1) | Workspace local | Ré-exporte les 3 patches depuis les clones locaux |
| [`scripts/apply_patches.ps1`](scripts/apply_patches.ps1) | Workspace local | Applique les 3 patches sur les clones upstream |

---

## Utilisation (développement)

### Mettre à jour les patches après une modification locale

Depuis la racine de `GabriRecomp` :

```powershell
pwsh -File .\scripts\sync_patches.ps1
```

### Réappliquer les patches sur un workspace neuf

```powershell
pwsh -File .\scripts\apply_patches.ps1 -CheckoutPinnedCommits
```
