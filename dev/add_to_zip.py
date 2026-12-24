"""Adds files and folders to a zip, programs still executable: add_to_zip.py ZIP PATH..."""

import sys
import zipfile
from pathlib import Path

archive_path, *paths = sys.argv[1:]
with zipfile.ZipFile(archive_path, "a", zipfile.ZIP_DEFLATED) as archive:
    for path in map(Path, paths):
        for file in [path] if path.is_file() else sorted(path.rglob("*")):
            archive.write(file, file.relative_to(path.parent))
