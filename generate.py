"""Write the self-contained spack.yaml of an environment assembled from a project
and a platform.

    spack -D <env-dir> python generate.py <output.yaml>

<env-dir> holds the project's spack.yaml and, in gysela/, the files of
platforms/<site>/<arch>/spack/, as install.sh puts them. Only the scopes of
the environment are merged (its spack.yaml and what it includes), with Spack's
own rules: Spack's defaults and the site and user scopes of the machine running
this are left out, so that each machine keeps its own.
"""

import sys

import spack.config
import spack.environment as ev
import spack.schema
import spack.util.spack_yaml as syaml

env = ev.active_environment()
if env is None:
    sys.exit("usage: spack -D <env-dir> python generate.py <output.yaml>")

# The environment and its includes, from the lowest precedence to the highest
scopes = [s.name for s in spack.config.CONFIG.scopes.values() if s.name.startswith("env:")]

merged = syaml.syaml_dict()
for section in spack.config.SECTION_SCHEMAS:
    if section == "include":
        continue  # what was included is merged in
    data = None
    for scope in scopes:
        part = spack.config.CONFIG.get_config(section, scope=scope)
        if part:
            data = part if data is None else spack.schema.merge_yaml(data, part)
    if data:
        merged[section] = data

# What only an environment has (not a configuration section)
manifest = env.manifest.yaml_content["spack"]
for key in ("specs",):
    if key in manifest:
        merged[key] = manifest[key]

with open(sys.argv[1], "w", encoding="utf-8") as f:
    syaml.dump_config({"spack": merged}, stream=f, default_flow_style=False)
