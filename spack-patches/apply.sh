#!/bin/bash
#
# Apply the patches of spack-patches/<version>/ to a Spack checkout:
#
#   spack-patches/apply.sh <spack-prefix> <spack-version>
#
# Patches are applied in name order. A patch that is already applied is skipped,
# so the script can run again on an existing Spack.

set -Eeuo pipefail

prefix="${1:?usage: apply.sh <spack-prefix> <spack-version>}"
version="${2:?usage: apply.sh <spack-prefix> <spack-version>}"
patch_dir="$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/${version}"

[[ -d "${patch_dir}" ]] || exit 0

for p in "${patch_dir}"/*.patch; do
    [[ -f "${p}" ]] || continue
    if git -C "${prefix}" apply --reverse --check "${p}" 2>/dev/null; then
        echo "==> Spack patch already applied: $(basename -- "${p}")"
    else
        echo "==> Applying Spack patch: $(basename -- "${p}")"
        git -C "${prefix}" apply "${p}"
    fi
done
