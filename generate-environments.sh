#!/bin/bash
#
# Generate the self-contained spack.yaml of every project on every platform
# and architecture:
#
#   ./generate-environments.sh <output-dir>
#
# Spack (spack-version.txt) must be loaded. For each projects/<project> and
# platforms/<site>/<arch>/spack, the environment is assembled as install.sh does
# (the project's spack.yaml, the platform files in gysela/), then generate.py
# writes it as one file without include: <output-dir>/<project>-<site>-<arch>.yaml.
# <output-dir>/SHA256SUMS lists their checksums.

set -euo pipefail

root="$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")"
out="${1:?usage: generate-environments.sh <output-dir>}"
command -v spack >/dev/null || { echo "error: load Spack first" >&2; exit 1; }

version="$(tr -d '[:space:]' < "${root}/version.txt")"
spack_version="$(tr -d '[:space:]' < "${root}/spack-version.txt")"
naming="$(tr -d '[:space:]' < "${root}/environment-name.txt")"
commit="$(git -C "${root}" rev-parse HEAD 2>/dev/null || echo unknown)"

mkdir -p "${out}"
out="$(readlink -f -- "${out}")"
work="$(mktemp -d)"
trap 'rm -rf -- "${work}"' EXIT

count=0
for conf in "${root}"/platforms/*/*/spack/packages.yaml; do
    conf_dir="$(dirname -- "${conf}")"
    arch="$(basename -- "$(dirname -- "${conf_dir}")")"
    site="$(basename -- "$(dirname -- "$(dirname -- "${conf_dir}")")")"
    for project_yaml in "${root}"/projects/*/spack.yaml; do
        project="$(basename -- "$(dirname -- "${project_yaml}")")"
        name="${project}-${site}-${arch}"
        env_name="${naming//\{project\}/${project}}"
        env_name="${env_name//\{arch\}/${arch}}"
        env_name="${env_name//\{version\}/${version}}"

        # Assembled as install.sh does
        mkdir -p "${work}/${name}/gysela"
        cp "${project_yaml}" "${work}/${name}/spack.yaml"
        cp -R "${conf_dir}"/. "${work}/${name}/gysela/"

        spack -D "${work}/${name}" python "${root}/generate.py" "${work}/${name}.yaml"
        {
            echo "# Spack environment of ${project} on ${site}/${arch}, spack-stack ${version}"
            echo "# (commit ${commit}), for Spack ${spack_version}. Generated from"
            echo "# projects/${project}/spack.yaml and platforms/${site}/${arch}/spack/: do not edit."
            echo "#"
            echo "#   spack env create ${env_name} ${name}.yaml"
            cat "${work}/${name}.yaml"
        } > "${out}/${name}.yaml"
        echo "==> ${name}.yaml"
        count=$((count + 1))
    done
done

(cd "${out}" && sha256sum -- *.yaml > SHA256SUMS)
echo "==> ${count} environments in ${out}"
