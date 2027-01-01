"""Merge options into RustDesk2.toml and keep everything else.

Usage: rustdesk-merge-options <options.json> <RustDesk2.toml>
An empty value removes the option, which is how RustDesk stores a default.
"""
import json
import os
import sys
import tempfile
import tomllib

import tomli_w

with open(sys.argv[1], encoding="utf-8") as f:
    wanted = json.load(f)
path = sys.argv[2]

try:
    with open(path, "rb") as f:
        data = tomllib.load(f)
except FileNotFoundError:
    data = {}

before = json.dumps(data, sort_keys=True, default=str)
options = data.setdefault("options", {})
for name, value in wanted.items():
    if value:
        options[name] = value
    else:
        options.pop(name, None)

if not options.get("key"):
    print("rustdesk: no server key set, enter it in Settings, Network", file=sys.stderr)

if json.dumps(data, sort_keys=True, default=str) != before:
    directory = os.path.dirname(path)
    os.makedirs(directory, mode=0o700, exist_ok=True)
    # mkstemp creates the file with mode 0600, as RustDesk does.
    fd, tmp = tempfile.mkstemp(dir=directory, prefix=".RustDesk2.")
    with os.fdopen(fd, "wb") as f:
        tomli_w.dump(data, f)
    os.replace(tmp, path)
