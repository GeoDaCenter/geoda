#!/usr/bin/env bash
# Build the release configuration on macOS or Ubuntu. CI uses the same entry point.
set -euo pipefail
cd "$(dirname "$0")/.."
build="$PWD/build/auto"
mkdir -p "$build"
install=1
case "${1:-}" in
  --skip-install) install=0; shift ;;
esac
args=(-G Ninja -DCMAKE_BUILD_TYPE=Release -DGEODA_USE_CLAPACK_EXTERNAL=ON -DGEODA_BUILD_TESTS=ON)

case "$(uname -s)" in
  Darwin)
    if ((install)); then
      # Avoid upgrading unrelated local packages on incremental builds.
      brew_root="$(brew --prefix)"
      packages=(wxwidgets boost eigen)
      if [[ "$(uname -m)" != x86_64 ]]; then packages+=(gdal); fi
      for package in "${packages[@]}"; do
        [[ -d "$brew_root/opt/$package" ]] || brew install --quiet "$package"
      done
      command -v ninja >/dev/null || brew install --quiet ninja
      command -v cmake >/dev/null || brew install --quiet cmake
    fi
    if [[ "$(uname -m)" == x86_64 ]]; then
      # Intel Homebrew has no GDAL bottle. Keep GDAL and PROJ in one prefix.
      prefix="$build/gdal"
      if ((install)) && [[ ! -x "$prefix/bin/gdal-config" ]]; then
        export MAMBA_ROOT_PREFIX="$build/micromamba-root"
        (
          cd "$build"
          curl -fsSL --retry 5 -o micromamba.tar.bz2 \
            https://conda.anaconda.org/conda-forge/osx-64/micromamba-2.10.0-0.tar.bz2
          echo '17b20c4271d65c030a5c86788f5ca86eb575187209f626edabdb8c6a875c6838  micromamba.tar.bz2' | shasum -a 256 -c -
          tar -xjf micromamba.tar.bz2 bin/micromamba
          bin/micromamba create -y -q -p "$prefix" --override-channels -c conda-forge libgdal-core-devel
        )
      fi
      args+=("-DGDAL_INCLUDE_DIR=$prefix/include" "-DGDAL_LIBRARY=$prefix/lib/libgdal.dylib")
    else
      prefix="$(brew --prefix proj)"
    fi
    resources="$build/bin/GeoDa.app/Contents/Resources"
    ;;
  Linux)
    # shellcheck source=/dev/null
    source /etc/os-release
    case "${VERSION_CODENAME:-}" in
      jammy) webkit=(libwebkit2gtk-4.0-dev) ;;
      noble) webkit=(libwebkit2gtk-4.1-dev libwxgtk3.2-dev libwxgtk-webview3.2-dev) ;;
      *) echo "Automatic setup supports Ubuntu 22.04 and 24.04. Use CMake directly on other distributions." >&2; exit 1 ;;
    esac
    if ((install)); then
      apt=(apt-get)
      if ((EUID)); then apt=(sudo apt-get); fi
      "${apt[@]}" update
      "${apt[@]}" install -y --no-install-recommends ca-certificates curl bzip2 \
        build-essential cmake ninja-build pkg-config python3 libgtk-3-dev \
        libgl1-mesa-dev libglu1-mesa-dev libgdal-dev libboost-all-dev \
        libeigen3-dev libcurl4-openssl-dev proj-data zlib1g-dev "${webkit[@]}"
    fi
    if [[ "$VERSION_CODENAME" == jammy ]]; then
      wx="$build/wx"
      if ((install)); then bash BuildTools/ubuntu/create_deps.sh "$wx"; fi
      args+=("-DwxWidgets_CONFIG_EXECUTABLE=$wx/bin/wx-config" "-DwxWidgets_ROOT_DIR=$wx")
    fi
    prefix=/usr
    resources="$build/bin"
    ;;
  *) echo "Use BuildTools/windows/build.ps1 on Windows." >&2; exit 1 ;;
esac

cmake -S . -B "$build" "${args[@]}" "-DGEODA_PROJ_DATA_DIR=$prefix/share/proj" "$@"
cmake --build "$build"
ctest --test-dir "$build" -R '^geoda_linalg$' --output-on-failure --no-tests=error
python3 BuildTools/verify_proj_db.py "$resources/proj/proj.db"
if [[ -x "$prefix/bin/projinfo" ]]; then
  PROJ_DATA="$resources/proj" PROJ_LIB="$resources/proj" "$prefix/bin/projinfo" EPSG:4326 >/dev/null
fi
