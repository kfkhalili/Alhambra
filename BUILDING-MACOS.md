# Building Alhambra on macOS

Alhambra is originally a Windows / Visual Studio 2019 project. This fork adds the
small set of changes needed to build and run it on macOS with Apple Clang and
Homebrew Qt 5. Every change is portable — it still compiles under MSVC, so the
Windows build is unaffected.

Tested on Apple Silicon (arm64) with Apple Clang and Qt 5.15.

## Prerequisites

```sh
brew install qt@5 cmake
```

Qt 6 is not supported: the code targets Qt 5, and the original Windows-only
`Qt5::WinExtras` dependency was removed (not ported).

## Clone

```sh
git clone --recurse-submodules https://github.com/kfkhalili/Alhambra.git
cd Alhambra
```

The `dak` submodule points at this fork's companion repo
(`kfkhalili/dak`, branch `macos-port`). `QtAdditions` is unchanged from upstream.

## Build

```sh
cmake -B build -DCMAKE_PREFIX_PATH="$(brew --prefix qt@5)"
cmake --build build --target Alhambra -j
```

Build the `Alhambra` target specifically: the `tiling_tests` target and the
QtAdditions example apps rely on Windows-only facilities (`CppUnitTest.h`,
`windeployqt`) and are not part of the application.

## Run

The app loads its `tilings/` and `mosaics/` libraries relative to the working
directory, which the build copies next to the binary:

```sh
cd build/Alhambra && ./Alhambra
```

## Package as a double-clickable .app

```sh
./make-macos-app.sh
```

Produces a self-contained, ad-hoc-signed `Alhambra.app` — Qt frameworks bundled
via `macdeployqt`, with the tiling/mosaic data and an icon included. Drag it to
`/Applications`. Re-run the script after any rebuild to refresh the bundle.

## Build a distributable .dmg

```sh
./make-dmg.sh      # produces Alhambra-<version>-macos-arm64.dmg
```

The `.dmg` contains `Alhambra.app`, an `Applications` drop target, and a short
"How to open" note. The app is **ad-hoc signed, not notarized**, so the first
time a user opens a *downloaded* copy, Gatekeeper warns that Apple "cannot check
it for malicious software." They open it once via **right-click → Open** or
**System Settings → Privacy & Security → Open Anyway** (or
`xattr -dr com.apple.quarantine /Applications/Alhambra.app`), after which it
launches normally. Notarizing (a paid Apple Developer account) would remove the
warning entirely.

## What changed for macOS

Application repo (this repo):

- **CMake** — drop the Windows-only `Qt5::WinExtras` requirement and link, the
  `windeployqt` post-build step, and the `.rc` resource; guard the
  `WinMain`/`HINSTANCE` entry point so the standard `main()` is used.
- **`std::filesystem::path`** assumes a `wchar_t` value type on Windows; added
  `.wstring()` where paths feed into `std::wstring` / `QString::fromWCharArray`
  (`ask.cpp`, `main_window.cpp`, `tiling_window.cpp`, `known_tilings.cpp`,
  `known_mosaics_generator.cpp`).
- **`std::exception(const char*)`** (an MSVC extension) → `std::runtime_error`
  (`tiling_io.cpp`, `mosaic_io.cpp`).
- Fixed a `QToolButton` forward-declaration typo (`QTooButton`).
- **`Alhambra.cpp`** — when launched from a `.app` bundle (working directory
  `/`), switch to `Contents/Resources` so the data folders are found.

Engine library (`kfkhalili/dak`, branch `macos-port`): standard-C++ replacements
for MSVC secure-CRT functions (`mbstowcs_s`, `_snwprintf_s`, `_vsnwprintf`), an
invalid `typename`, a non-constant-expression `nan()`, pure-virtual destructor
bodies, and the `WinExtras` link. See that commit for the per-file detail.
