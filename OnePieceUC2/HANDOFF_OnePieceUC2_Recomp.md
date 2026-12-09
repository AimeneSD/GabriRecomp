# HANDOFF — Recompilation statique de One Piece: Unlimited Cruise 2 (Wii PAL, `RIUPAF`)

> Mis à jour le **2026-12-08** après la **Passe #20**.
> **Lis les sections 2 et 6 avant d'agir** pour éviter de casser le module ou le shim.

---

## 0. Préférences utilisateur & outils disponibles
- **Répondre en français**, concis, avec liens cliquables `file:///C:/...` (slashs avant).
- **L'agent lance lui-même** builds, recompilations, benchmarks Vulkan et diagnostics GDB (ne jamais demander à l'utilisateur de lancer des commandes de diagnostic).
- **Outils disponibles** :
  - `ghidra-mcp` (instance disponible pour analyse statique de `main.dol`).
  - `gdb.exe` (`C:\msys64\ucrt64\bin\gdb.exe`), `llvm-objdump` / `llvm-mc` (`C:\llvm20\ucrt64\bin\`).
  - Screenshot intégré dans `moderngekko-run` (`SaveAutomationScreenshot` dans `dolphin_runtime.cpp`).

---

## 1. Objectif, matériel et critères de succès
- **Jeu** : *One Piece: Unlimited Cruise 2* — Wii PAL, Title ID `RIUPAF`, `C:\Users\ansem\Documents\recompProjects\OnePieceCruise2\sys\main.dol` (~6,26 Mo, 1 317 896 instructions PPC dans `text[1]`, 19 068 chunks LLVM).
- **Machine utilisateur** : AMD Ryzen 5 3600 (6 cœurs / 12 threads, 2 CCX × 16 Mo L3), 16 Go RAM, NVIDIA RTX 4060, Windows.
- **Objectif** : Dépasser le plafond Wii 60 Hz et viser **120–144 FPS** (`6,94 ms/frame`) à vitesse de jeu normale (`1.0×`), **100 % stable** (zéro crash, `fallback=0`, `smc_failed=0`).
- **Nettoyage final (uniquement après validation finale par l'utilisateur)** : retirer le hook temporaire `MODERNGEKKO_ABORT_ON_OVERSIZED` dans `ModernGekko-Template\lib\ModernGekko\vendor\dolphin\Source\Core\Core\HW\Memmap.cpp` (lignes ~632–639), puis rebuilder `--target moderngekko-run`.

---

## 2. Règles CRITIQUES de build et déploiement

### Répertoires
| Chemin | Rôle |
|---|---|
| `C:\Users\ansem\Documents\recompProjects\DolRecomp` | Compilateur PPC → LLVM 20.1.8 (`src\backend\llvm\*`, `src\app\pipeline.c`, build dans `build-llvm\dolrecomp.exe`). |
| `C:\Users\ansem\Documents\recompProjects\ModernGekko-Template` | Runtime C++ (Dolphin Vulkan/Cubeb + `StaticRecompCore`, exe `lib\ModernGekko\build\moderngekko-run.exe`). |
| `C:\Users\ansem\Documents\recompProjects\OnePieceCruise2` | Jeu extrait (`sys\main.dol`, `files\*`). |
| `C:\mg4\RIUPAF\` | **Module actif** (chunks 1024 insns, `x86-64-v3`, `--native-abi unrestricted` par défaut) : `dolrecomp-output\generated\chunks\chunk_*.o` (19 068 fichiers), `module-build\` (Ninja), **`gRIUPAF_recomp.dll` déployée** (`169 223 637 o`), sauvegardes `backup_pass10` .. `backup_pass19`. |
| `C:\mg3\RIUPAF\...` | **ARCHIVE INTACTE — NE JAMAIS TOUCHER.** |
| `C:\Users\ansem\.gemini\antigravity\brain\f2221ed4-6b79-4ad0-8248-b51fd1951efc\scratch\` | `run_bench_144.py`, `profile_pass18.py`, user-dir Dolphin de bench `mg-144\` (`InternalResolution = 3`, `LogRenderTimeToFile = True`). |

### Interdits absolus
- **NE JAMAIS toucher** `C:\mg3\...`.
- **NE JAMAIS écraser** `ModernGekko-Template\lib\ModernGekko\build\dolrecomp.exe` (shim C de **40 865 o**). Le `dolrecomp.exe` LLVM va **uniquement** dans `...\build\dolrecomp-llvm\dolrecomp.exe`.
- **NE JAMAIS builder `moderngekko-port`**. Builder **uniquement** `--target moderngekko-run`.
- **NE JAMAIS passer `--native-abi off`** lors d'une recompilation partielle sur `C:\mg4\RIUPAF` : le module actif utilise la politique par défaut (`--native-abi unrestricted`, `0`) où les fonctions pures passent leurs registres en ABI natif (`sret` + registres). Passer `--native-abi off` casse les appels entre chunks (`SIGSEGV`).
- **Limite stricte ≤ 300 lignes** par fichier dans `DolRecomp\src\backend\llvm\*` (`ctest #3 source_policy`). Lignes actuelles : `emitter.h` = **300**, `memory.cpp` = **299**, `control_flow.cpp` = **299**, `memory_fallback.cpp` = **298**, `psq.cpp` = **288**, `sdk_inline.cpp` = **264**, `psq_load.cpp` = **249**, `psq_static.cpp` = **238**, `register_state.cpp` = **184**, `passes.cpp` = **72**.
- **`ctest` attendu : 34/35**. Seul `#23 llvm_ir` échoue (préexistant Win64 `nativeCaller->arg_size() == 7`). `#3 source_policy` et `#27 llvm_semantics` doivent toujours passer.
- **Chunk pathologique — NE JAMAIS supprimer ni recompiler `chunk_12087_text1_8036D18C.o`** (`06/12/2026 15:22:15`, `6 928 146 o`, diverge > 23 min en `-O2`). Toujours l'exclure explicitement de toute recompilation.
- **Zéro `vzeroupper` dans les helpers `CallingConv::PreserveAll`** (`dol_*`) : déjà corrigé via `-vzeroupper` dans `llvm_backend.cpp` (`|preserve-all=no-vzeroupper-v1`), toujours recontrôler par `llvm-objdump` si on touche aux helpers `PreserveAll`.
- **Toujours déployer** après un link Ninja : `cmd /c copy /Y C:\mg4\RIUPAF\module-build\gRIUPAF_recomp.dll C:\mg4\RIUPAF\gRIUPAF_recomp.dll` et vérifier `Length` / `LastWriteTime` identiques.

### `PATH` selon l'outil (PowerShell)
- `moderngekko-run.exe` : `$env:PATH = "C:\msys64\ucrt64\bin;" + $env:PATH`
- `DolRecomp` / `ctest` / `dolrecomp.exe` / `ninja` / `llvm-objdump` : `$env:PATH = "C:\llvm20\ucrt64\bin;C:\llvm20\runtime-dlls;C:\msys64\ucrt64\bin;" + $env:PATH`

### Variables d'environnement et commande pour recompilation ciblée de chunks (`dolrecomp.exe`)
```powershell
$env:DOLRECOMP_LLVM_CHUNK_INSTRUCTIONS = "1024"
$env:DOLRECOMP_LLVM_CPU = "x86-64-v3"
$env:DOLRECOMP_LLVM_SEMANTICS = "fast"
$env:DOLRECOMP_LLVM_OPT_LEVEL = "2"
$env:DOLRECOMP_LLVM_FAST_ITERATION = "1"
$env:DOLRECOMP_LLVM_EMIT_THINLTO = "0"
$env:DOLRECOMP_LLVM_FASTMEM = "1"
$env:DOLRECOMP_LLVM_SKIP_EXISTING = "1"
$env:DOLRECOMP_LLVM_INDIRECT_CALL = "1"
$env:DOLRECOMP_LLVM_INLINE_OS_DISABLE = "0x8027F5BC"
$env:DOLRECOMP_LLVM_INLINE_OS_RESTORE = "0x8027F5E4"
$env:DOLRECOMP_LLVM_INLINE_LC_WAIT = "0x8027AE1C"
$env:DOLRECOMP_LLVM_INLINE_OS_CUR_THREAD = "0x80282514"
$env:DOLRECOMP_LLVM_INLINE_OS_GET_TIME = "0x80283824"
$env:DOLRECOMP_LLVM_INLINE_OS_GET_TICK = "0x8028383C"
$env:DOLRECOMP_LLVM_NO_SLP = "0"

& C:\Users\ansem\Documents\recompProjects\ModernGekko-Template\lib\ModernGekko\build\dolrecomp-llvm\dolrecomp.exe `
  --backend llvm --cpu broadway --targets host --semantics fast --runtime recompcore --gamecube -j12 `
  C:\mg4\RIUPAF\dolrecomp-output\generated\main.dol C:\mg4\RIUPAF\dolrecomp-output
```

---

## 3. Architecture & Optimisations en place (Passes #10 → #20)

1. **Support natif `--fps <hz>` (30–360 Hz), `FastDiscSpeed` & Dual Core (`MAIN_CPU_THREAD`)** :
   - `runtime.hpp`, `moderngekko_run.cpp`, `dolphin_runtime.cpp` (`MAIN_VI_OVERCLOCK_ENABLE = true`, `MAIN_VI_OVERCLOCK = target_fps / 60.0` si `--fps > 60.5`, `Config::SetBase(Config::MAIN_FAST_DISC_SPEED, true)`, et `Config::SetBase(Config::MAIN_CPU_THREAD, true)` par défaut — opt-out `MODERNGEKKO_SINGLE_CORE=1` — car Dolphin PC met `CPUThread = false` en l'absence de `Dolphin.ini`).
   - Patch RAM `RIUPAF` dans `StaticRecompCore_Run.cpp` (opt-out `MODERNGEKKO_DISABLE_FPS_PATCH=1`) : scale par `1 / vi_oc` les 3 constantes `sdata2` (`r2 = 0x806A0EA0`) exclusives au delta-time (`0x8069A14C`, `0x8069A150`, `0x8069A154` ; ne PAS scaler `0x8069A15C`).
   - *Audio / Affinité* : avec `Cubeb`, éviter `DSPThread = True` + `MODERNGEKKO_CACHE_AFFINITY = 1` ensemble sur Ryzen 5 3600 (contention sur les 3 cœurs physiques CCX0). Avec `DSPThread = False` (défaut Dolphin), `Cubeb` tourne à ~97–99 FPS sur la scène 3D lourde et 143,9 FPS ensuite.
2. **Pass #10–#15 (42,3 → 64,2 FPS)** : `CHUNK_INSTRUCTIONS=1024`, fix `-vzeroupper` `PreserveAll`, gather-pipe fast-path, `dol_ext_write` zéro-`vmov`, `fctiw/fres/frsqrte` inline, appels directs Pass #11C.
3. **Pass #16 (70,1 FPS)** : `fastmem` zéro-branche pile/SDA (`r1`/`r2`/`r13` + imm), `g_dol_fastmem_valid`, fix `provenMemoryPointer`, caches dispatch 64K + `DBATUpdated()`.
4. **Pass #17 (76,0–77,0 FPS)** : inlining env-gaté (`OSDisableInterrupts`, `OSRestoreInterrupts`, `LCQueueWait`, `OSGetCurrentThread`), fast-path boucle `StaticRecompCore::Run()`.
5. **Pass #18 (84,9–87,2 FPS, dispatches `232,5 M → 61,3 M`)** : dispatch direct `bctrl`/`blrl` via `dolrecomp_bctrl_call` + `tryEmitIndirectCall`.
6. **Pass #19 (85,6–87,8 FPS, skip dragonne)** : skip `startlogo` (`0x8011F53C` / `0x8011F610` → scène `16`, opt-out `MODERNGEKKO_SKIP_STRAP=0`), cache 64K dans `dolrecomp_bctrl_call`, inlining `OSGetTime`/`OSGetTick`.
7. **Pass #20 (101,4–102,6 FPS scène 3D lourde / 143,9 FPS ensuite, DLL `-41 %`)** :
   - `MAIN_FAST_DISC_SPEED = true` dans `dolphin_runtime.cpp`.
   - `control_flow.cpp` : sortie directe après `ppc_fallback_instruction` en `fastmem_` (`returnFromBody(); return;`, supprime la clique CFG `fallback_resume` -> 200+ `region_leaders`), et `tryEmitIndirectCall` placé avant le switch `continuations_`.
   - `register_state.cpp` : `scanContinuations()` ignore les appels externes (`targets[0] == DOLIR_NO_BLOCK`) en `fastmem_`.
   - `memory_fallback.cpp` : `emitFastmemValid()` déballant `base + imm16` (`-32768..32768`) pour que `EarlyCSE`/`GVN` factorise les checks `g_dol_fastmem_valid` sur un même pointeur de base (`cmpb` 210 → 51 dans `803EA570`, 48 → 15 dans `803AEE84`).
   - `psq_static.cpp` / `psq_load.cpp` / `psq.cpp` : suppression du check d'alignement `type == 0` en `fastmem_`.
   - `passes.cpp` : env-gate `DOLRECOMP_LLVM_NO_SLP=1` (A/B test confirmant que **`NO_SLP=0` est supérieur** : `-37 %` à `-68 %` de spills `%rsp` sur les gros chunks 3D).
   - **7 389 chunks `≥ 8 Ko`** (+ 4 chunks 3D chauds) recompilés avec `NO_SLP=0` (hors `chunk_12087_text1_8036D18C.o`).

---

## 4. État actuel mesuré (Passe #20, `C:\mg4\RIUPAF\gRIUPAF_recomp.dll`)

| Étape | FPS scène 3D lourde (bench) | Temps / frame | Dispatches `native` / cycles | Taille DLL | Stabilité |
|---|---:|---:|---:|---:|---|
| Pass #10 | 42,3 FPS | 23,6 ms | — | 370,9 Mo | `fallback=0` |
| Pass #14 | 58,3 FPS | 17,1 ms | — | — | `fallback=0` |
| Pass #15 | 64,2 FPS | 15,57 ms | 373,7 M | 348,8 Mo | `fallback=0` |
| Pass #16 | 70,1 FPS | 14,27 ms | 330,7 M | 289,9 Mo | `fallback=0` |
| Pass #17 | 76,0 – 77,0 FPS | 12,99 – 13,15 ms | 232,5 M | 290,4 Mo | `fallback=0` |
| Pass #18 | 84,9 – 87,2 FPS | 11,47 – 11,78 ms | 61,3 M | 286,7 Mo | `fallback=0` |
| Pass #19 | 85,6 – 87,8 FPS | 11,39 – 11,68 ms | 57,4 M (23,68 G) | 286,6 Mo | `fallback=0`, `smc_failed=0` |
| **Pass #20** | **101,4 – 102,6 FPS** | **9,74 – 9,86 ms** | **59,6 M (27,62 G, 75 s)** | **169,2 Mo** | **`fallback=0`, `smc_failed=0`** |

- **Bench 75 s (`run_bench_144.py`)** : `B0..B2` = **101,4–102,6 FPS**, `B3..B9` = **143,9 FPS** (`6,95 ms`), **8 085 frames** au total (contre 6 964 en Pass #19).
- **Bench live `--audio Cubeb` (`DSPThread=False`, 45 s)** :
  - `Aff=1` : `B1..B4` = **97,3–98,9 FPS** (`10,11–10,27 ms`), `B5..B9` = **143,9 FPS** (`4 530 frames`).
  - `Aff=0` : `B1..B4` = **92,6–100,5 FPS**, `B5..B9` = **143,9 FPS** (`4 357 frames`).
- **Vérification commande par défaut sans `--user-dir` (`Cubeb`, `Aff=1`, titre fenêtre)** : **96,8–99,0 FPS** (`t=12,5..27,5 s` écran titre 3D) puis **143,9 FPS** (`t=32,5..35,0 s`), `fallback=0`, `smc_failed=0` (contre `64,9–66,2 FPS` avant activation de `MAIN_CPU_THREAD = true`).
- **Profilage GDB Pass #20 pendant la scène 3D (`t = 8..18,5 s`, 8 samples)** :
  - `func_803AEE84_budget`, `func_803EA570_budget`, `func_803F39EC_budget` ont disparu des samples.
  - Nouveaux hotspots CPU thread :
    - Chunks `< 8 Ko` encore non recompilés (`06/12/2026`, avant Passes #17–#20) : `func_802A30EC_budget` (`chunk_8085`, `4 780 o`), `func_802A3D3C_budget` (`chunk_8103`, `4 804 o`), `func_802A5E50_budget` (`chunk_8180`, `2 932 o`).
    - Gros chunks recompilés : `func_803E87B0_budget` (`chunk_14785`, `113 706 o`), `func_803F7520_budget` (`chunk_15088`, `50 351 o`), `func_802BB0C4_budget` (`chunk_8487`, `14 082 o`).
    - Runtime dispatch : `StaticRecompCore::Run()` / `fast_dispatch` (2/8 samples).

---

## 5. Pistes suivantes prévues (Passe #21 — atteindre 120–144 FPS sur la scène 3D)

1. **Recompiler les ~11 678 chunks `< 8 Ko` restants** (datés `06/12/2026`, notamment les 4 605 chunks `4–8 Ko` et les hotspots `802A30EC`, `802A3D3C`, `802A5E50`, toujours hors `chunk_12087_text1_8036D18C.o`). Devrait être très rapide (~1–2 min en `-j12`) et propager les optimisations #17–#20 + réduire encore la DLL.
2. **Analyser `func_803E87B0_budget` et `func_803F7520_budget`** (`llvm-objdump` + `main.dol`) pour voir si les spills `%rsp`, `dol_ext_write` (FIFO GPU `0xCC008000`), ou les appels directs/inlining peuvent encore être optimisés.
3. **Réduire `StaticRecompCore::Run()` / `fast_dispatch`** (2/8 samples GDB) : vérifier les 59,6 M dispatches restants via `STATICRECOMP_DISPATCH_SAMPLES=1` (quelles adresses causent le plus de retours au dispatcher — probablement `blr` après `bl` ou tail-calls `bctr`).
4. **Tuning gameplay haut FPS** (si besoin en vrai jeu au-delà de 60 FPS) : vérifier `0x80103DF8` (`li r3, 16; blr`, 162 appelants ms entiers) et `0x8009D2C8` (switcher 30/60 FPS gameplay).

---

## 6. Commande de lancement actuelle (Passe #20)
```powershell
$env:PATH = "C:\msys64\ucrt64\bin;" + $env:PATH
$env:MODERNGEKKO_CACHE_AFFINITY = "1"
C:\Users\ansem\Documents\recompProjects\ModernGekko-Template\lib\ModernGekko\build\moderngekko-run.exe `
  --graphics Vulkan `
  --fps 144 `
  --game C:\Users\ansem\Documents\recompProjects\OnePieceCruise2 `
  --module C:\mg4\RIUPAF\gRIUPAF_recomp.dll
```
*(Garder `DSPThread = False` — défaut Dolphin — dans `Dolphin.ini` si `MODERNGEKKO_CACHE_AFFINITY = 1` ; utiliser `--fps 90` ou `--fps 100` pour un son fluide sur les scènes 3D lourdes ; `$env:MODERNGEKKO_SKIP_STRAP = "0"` pour réafficher la dragonne.)*
