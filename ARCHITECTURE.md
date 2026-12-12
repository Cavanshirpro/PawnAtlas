# PawnAtlas · architecture

Inspected [3e7fcf6bcf](https://github.com/Cavanshirpro/PawnAtlas/commit/3e7fcf6bcf1badf9ca7e9c67df751793af2880d42c0cdbad224ed79ca28f14d2) on main. Read [agent rules](AGENTS.md) before editing. Use the IDs in the [roadmap](ROADMAP.md#verification-plan) to select the relevant section.

## System boundary

Qt Quick displays a study managed by the C++ studio. Position logic handles board state. A UCI adapter connects a separate engine process. Offline study must remain usable without that process.

**Local references** — [tests/test_ui.cpp](tests/test_ui.cpp).

**Verification entry point** — Run the position, studio, UCI and UI tests with CTest. Check the engine-free case separately from a real Stockfish run.

Each section identifies the implementation or distribution surface and the behavior to preserve. The two checks are acceptance criteria. They do not certify the baseline.

## 1. Board state

[src/position.cpp](src/position.cpp) · [tests/test_position.cpp](tests/test_position.cpp)

The position model determines legal state independently of the QML rendering.

### 1.1 Baseline

Replay a known move sequence and compare the expected board.

### 1.2 Boundary case

Submit an illegal move and verify the original position remains unchanged.

## 2. Study variations

[src/studio.cpp](src/studio.cpp) · [tests/test_studio.cpp](tests/test_studio.cpp)

Each alternative continuation must retain its parent position and sibling history.

### 2.1 Baseline

Create two continuations and navigate back through each branch.

### 2.2 Boundary case

Undo at the root and verify existing branches remain reachable.

## 3. Engine boundary

[src/uci.cpp](src/uci.cpp) · [tests/test_uci.cpp](tests/test_uci.cpp) · [tests/test_ui.cpp](tests/test_ui.cpp)

QML startup and board interaction must remain independent of engine readiness.

### 3.1 Baseline

Load the interface without Stockfish and open a study.

### 3.2 Boundary case

Stop the engine during analysis and check late output cannot update a new position.
