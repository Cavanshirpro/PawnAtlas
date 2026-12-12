# PawnAtlas · roadmap

## Proposed delivery order

Use the linked checks to identify gaps first. If the current implementation already passes, record the evidence and skip the change. These proposals carry no release commitment.

1. Pin board state transitions with legal and illegal move fixtures. [Checks 1.1 and 1.2](ARCHITECTURE.md#L15-L27)
2. Preserve sibling branches during study navigation. [Checks 2.1 and 2.2](ARCHITECTURE.md#L29-L41)
3. Keep study usable through engine absence, restart and stale analysis. [Checks 3.1 and 3.2](ARCHITECTURE.md#L43-L55)

## Verification plan

Baseline `3e7fcf6bcf`. Read the [architecture preamble](ARCHITECTURE.md#system-boundary) and [agent rules](AGENTS.md). These proposed checks track evidence separately from feature delivery. Existing release plans and policies retain their priority.

Start with 1.1. Use its baseline for downstream comparisons. Within each group establish the normal case before the edge case. Record revision, environment, path, input and observed result beside each completed leaf. Keep partial work open and add child IDs without renumbering. Recheck parents after every change.

- [ ] 1.0 Board state — [contract](ARCHITECTURE.md#L15-L19)
  - [ ] 1.1 Replay a known move sequence and compare the expected board. [Evidence criteria](ARCHITECTURE.md#L21-L23)
  - [ ] 1.2 Submit an illegal move and verify the original position remains unchanged. [Evidence criteria](ARCHITECTURE.md#L25-L27)

- [ ] 2.0 Study variations — [contract](ARCHITECTURE.md#L29-L33)
  - [ ] 2.1 Create two continuations and navigate back through each branch. [Evidence criteria](ARCHITECTURE.md#L35-L37)
  - [ ] 2.2 Undo at the root and verify existing branches remain reachable. [Evidence criteria](ARCHITECTURE.md#L39-L41)

- [ ] 3.0 Engine boundary — [contract](ARCHITECTURE.md#L43-L47)
  - [ ] 3.1 Load the interface without Stockfish and open a study. [Evidence criteria](ARCHITECTURE.md#L49-L51)
  - [ ] 3.2 Stop the engine during analysis and check late output cannot update a new position. [Evidence criteria](ARCHITECTURE.md#L53-L55)
