# PawnAtlas

PawnAtlas is an offline chess desktop app built with C++20, Qt 6, QML, and Qt Quick Controls Material. Play against a UCI engine, study custom positions, and replay full variations. The interface supports English and Turkish.

## Install

Download the [latest release](https://github.com/Cavanshirpro/PawnAtlas/releases/latest). On Ubuntu 24.04, use the `.deb` for AMD64 or ARM64.

```sh
sudo apt install ./pawnatlas-v0.1.0-ubuntu-24.04-amd64.deb
pawnatlas
```

The package recommends the system Stockfish package. PawnAtlas also detects a Stockfish executable on your `PATH` or lets you add an executable from the engine selector.

## Build from source

Install a C++20 compiler, CMake 3.21 or later, and Qt 6.4 or later with Core, Quick, Quick Controls, Quick Dialogs, Linguist Tools, and the Qt Test module for tests. Install Qt SVG runtime support for the YoungLionAssets icons and DejaVu fonts for the interface. On Ubuntu 24.04 the [platform workflow](.github/workflows/platform-build.yml) lists the development and QML runtime packages.

```sh
./scripts/install-stockfish.sh
cmake -S . -B build
cmake --build build --parallel
ctest --test-dir build --output-on-failure
./build/pawnatlas
```

The optional Stockfish installer downloads the official Stockfish 19 release on Linux x86-64 or ARM64, verifies its SHA-256 digest, and installs it under `engines/`. The engine is a separate process and is not bundled into PawnAtlas packages. Tests that use the real engine require this local installation.

## Play and analyze

- **Play** lets you choose a color and set the engine's Elo, if supported. To add another engine, select **Add** and choose its UCI executable.
- **Analyze → Set up board** lets you place pieces and choose the side to move, castling rights, and an optional en passant square.
- **Live analysis** is enabled by default in Analyze. It automatically searches the new position after a move or board setup, waits briefly for changes to settle, and does not repeat a finished search for an unchanged position. Turn it off to use manual analysis. The search time and live preference are saved locally; analysis pauses outside the study board. During a search, candidate lines update approximately every 180 ms as new engine data arrives. If the engine ignores its search deadline, PawnAtlas requests stop and can retain valid partial analysis.
- **Analyze both sides** searches the current position from each side where legal. Each candidate has matching green, blue or yellow corner boxes on its origin and destination squares. Only one side appears at a time, with its markers in the top-left corner. Auto follows the actual turn; White and Black override it until Auto is selected again. Destination percentages use the reference helper's bounded centipawn logistic score mapping, not calibrated win probabilities. Engine WDL win chances remain available separately in candidate details.
- Select a candidate to see a likely reply and plans for both sides. **Watch variation** replays the full line. Use the move strip, arrows, or scenario slider to browse individual moves.
- **Set Elo → Start match** lets you assign each side its own Elo and play out a match from the board or a selected move. Candidate searches run at full engine strength.
- Switch languages from the language menu. The preference is saved locally.

## Release workflow

The GitHub Actions setup is based on the [YoungLion GitHub Release Template](https://github.com/YoungLionOrganization/github-release-template). Update `releases/release.json`, the asset allowlist when needed, and the versioned English release notes. Keep the project version in `CMakeLists.txt` in sync.

1. Push the release commit to `main` and wait for **CI** on that exact commit.
2. Dispatch **Build Release Artifacts** on `main` and record its successful run ID.
3. Dispatch **Publish Release** with that run ID in `validate` mode.
4. Dispatch again in `publish` mode as an authorized publisher. The workflow verifies the branch head, asset names, sizes, and SHA-256 digests before making the release public.

## License

PawnAtlas is licensed under the [GNU General Public License, version 3 only](LICENSE). Bundled third-party material retains its original notices.

| Dependency | License |
| --- | --- |
| [Cburnett chess pieces](https://github.com/lichess-org/lila/tree/master/public/piece/cburnett) | [GPLv2+](third_party/cburnett/NOTICE) |
| [YoungLionAssets](https://github.com/YoungLionOrganization/YoungLionAssets) (vendored UI SVG icons) | [MIT](third_party/younglion-assets/LICENSE) |
| [Disservin chess-library](https://github.com/Disservin/chess-library/tree/e6ef6b7a54a38534864f4cdafe8354162cd3e23e) | [MIT](third_party/chess-library/LICENSE) |
| [YoungLion release template](https://github.com/YoungLionOrganization/github-release-template/tree/a2448d010beacaa142c06232bbb5f6a1a6ffb8a3) | [MIT](third_party/younglion-release-template/LICENSE) |
| [Stockfish 19](https://github.com/official-stockfish/Stockfish/releases/tag/sf_19) | GPLv3, installed separately |
| [Qt 6 open-source licensing](https://www.qt.io/development/qt-framework/qt-licensing) | Provided by the system or installed separately |
