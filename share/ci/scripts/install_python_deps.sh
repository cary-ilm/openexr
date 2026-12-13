#!/usr/bin/env bash
# SPDX-License-Identifier: BSD-3-Clause
# Copyright Contributors to the OpenEXR Project.

# Install what's needed to build and test the Python bindings (pybind11,
# numpy, pytest) into a virtual environment, from the hash-pinned
# share/ci/requirements/python.txt, and export the settings the build
# and the "Validate install" step need via $GITHUB_ENV:
#
#   Python3_EXECUTABLE   the venv's interpreter, for cmake's find_package
#   pybind11_DIR         where cmake finds pybind11's config
#   PYTHON_PLATLIB       where the module is installed, relative to the
#                        install prefix, as in src/wrappers/python/CMakeLists.txt
#   PYTHON_EXT_SUFFIX    the module's filename extension, e.g.
#                        .cpython-313-x86_64-linux-gnu.so
#
# The last two are substituted into the install manifests.

set -ex

PYTHON=$(command -v python3 || command -v python)

VENV="$RUNNER_TEMP/python-venv"
"$PYTHON" -m venv "$VENV"

if [[ "$RUNNER_OS" == "Windows" ]]; then
    VENV_PYTHON="$VENV/Scripts/python.exe"
else
    VENV_PYTHON="$VENV/bin/python"
fi

"$VENV_PYTHON" -m pip install --require-hashes \
    -r share/ci/requirements/python.txt

# cmake wants a native path (with forward slashes) on Windows.
native_path() {
    if [[ "$RUNNER_OS" == "Windows" ]]; then
        cygpath -m "$1"
    else
        echo "$1"
    fi
}

{
    echo "Python3_EXECUTABLE=$(native_path "$VENV_PYTHON")"
    echo "pybind11_DIR=$(native_path "$("$VENV_PYTHON" -m pybind11 --cmakedir)")"

    # The same computation as PYTHON_INSTALL_DIR in
    # src/wrappers/python/CMakeLists.txt. The manifests use forward slashes.
    echo "PYTHON_PLATLIB=$("$VENV_PYTHON" -Esc \
        "import sysconfig, os; print(os.path.relpath(sysconfig.get_path('platlib'), sysconfig.get_path('data')).replace(os.sep, '/'))")"
    echo "PYTHON_EXT_SUFFIX=$("$VENV_PYTHON" -Esc \
        "import sysconfig; print(sysconfig.get_config_var('EXT_SUFFIX'))")"
} >> "$GITHUB_ENV"
