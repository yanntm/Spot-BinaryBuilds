# Spot-BinaryBuilds
Provides up to date Spot artifacts for [ITS-tools](https://github.com/lip6/ITSTools) builds

Builds using GitHub actions and [custom releases](https://spot.lrde.epita.fr/install.html) from the main source repo of [Spot](https://spot.lrde.epita.fr/) at LRDE.

Build is currently aligned with the Spot 2.16 release (2026-09-03), which carries the knowledge integration (`--given-*`, `auto-small`, `auto-si`) we used a dev snapshot for; `tools/` holds spotutil, our own static tool over the Spot API (see `tools/README.md`).


## Python bindings (Linux x64)

The Linux build also packages Spot's Python bindings as a wheel inside a tarball. A wheel only imports on the CPython version that built it:

- Latest Python (currently 3.15): [spot_python_linux.tar.gz](https://yanntm.github.io/Spot-BinaryBuilds/spot_python_linux.tar.gz), from the `gh-pages` branch. This link stays stable across Python upgrades.
- Python 3.13 (legacy, may be discontinued): [spot_python_linux_py313.tar.gz](https://github.com/yanntm/Spot-BinaryBuilds/raw/py313/spot_python_linux_py313.tar.gz), from the `py313` branch.

Install with `tar -xzf <archive> && pip install spot-*.whl` (a venv works). The wheels are built on GitHub's `ubuntu-latest` runner and need a glibc and libstdc++ at least as recent as that runner's: Ubuntu 24.04 or Debian 13 work, Debian 12 does not.
