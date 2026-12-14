#!/usr/bin/env bash
# Build Spot's upstream Python wheel and add a stable archive to website/.
# Needs a C++20 compiler and make; the wheel serves the Python that builds it.
# CI uses two build jobs;
# locally: BUILD_JOBS=10 ./build_py.sh (PYTHON selects another interpreter,
# PY_SUFFIX is appended to the archive name, e.g. PY_SUFFIX=_py313)
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
python_bin="${PYTHON:-python3}"
version="$(sed -n 's/^export SPOTVER=\([^ #]*\).*/\1/p' "$root/build_spot.sh")"
archive="$root/spot-$version.tar.gz"
pyver="$("$python_bin" -c 'import sys; print("%d%d" % sys.version_info[:2])')"
work="$root/spot-python-py$pyver"
mkdir -p "$work" "$root/website"

if [[ ! -s "$archive" ]]; then
    curl --fail --location --retry 2 --connect-timeout 15 --max-time 120 \
        --output "$archive.part" "https://www.lre.epita.fr/dload/spot/spot-$version.tar.gz"
    mv "$archive.part" "$archive"
fi
"$python_bin" -m venv --clear "$work/env"
python_bin="$work/env/bin/python"
export PATH="$work/env/bin:$PATH"
"$python_bin" -m pip install setuptools wheel 'patchelf>=0.19.1; sys_platform == "linux"'

# The static build modifies its source tree; use a fresh extraction here.
rm -rf "$work/source" "$work/wheels"
mkdir -p "$work/source" "$work/wheels"
tar -xzf "$archive" --strip-components=1 -C "$work/source"
export enable_max_accsets=64
# Release binaries: suppress debug generation and strip debug data at link time.
export enable_debug=no
export CFLAGS="${CFLAGS:-} -g0"
export CXXFLAGS="${CXXFLAGS:-} -g0"
export LDFLAGS="${LDFLAGS:-} -Wl,-S"
export PYTHON_CPU_COUNT="${BUILD_JOBS:-2}"
"$python_bin" -m pip wheel --no-deps --no-build-isolation \
    --wheel-dir "$work/wheels" "$work/source"

case "$(uname -s)" in
    Linux) target=linux ;;
    Darwin) target=osx ;;
    *) echo 'Only Linux and macOS builds are supported' >&2; exit 1 ;;
esac

if [[ "$target" == linux ]]; then
    # Upstream leaves the build folder as RUNPATH of the bundled libraries, so
    # once installed libspot cannot find libbddx (RUNPATH is not inherited by
    # dependencies). Point them at their own folder instead.
    for whl in "$work/wheels"/*.whl; do
        rm -rf "$work/unpacked"
        "$python_bin" -m wheel unpack --dest "$work/unpacked" "$whl"
        for lib in "$work"/unpacked/*/*.data/data/lib/*.so*; do
            patchelf --set-rpath '$ORIGIN' "$lib"
        done
        rm "$whl"
        "$python_bin" -m wheel pack --dest-dir "$work/wheels" "$work"/unpacked/*
    done
    rm -rf "$work/unpacked"
fi
tar -czf "$root/website/spot_python_$target${PY_SUFFIX:-}.tar.gz" -C "$work/wheels" .
