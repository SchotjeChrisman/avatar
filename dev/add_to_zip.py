"""Adds a program to a zip, still executable: add_to_zip.py ZIP PROGRAM"""

import sys
import zipfile
from pathlib import Path

EXECUTABLE_FILE = 0o100755
archive_path, program = sys.argv[1], Path(sys.argv[2])
entry = zipfile.ZipInfo(program.name)
entry.create_system = 3  # Unix, or the permissions are ignored.
entry.external_attr = EXECUTABLE_FILE << 16
entry.compress_type = zipfile.ZIP_DEFLATED
with zipfile.ZipFile(archive_path, "a") as archive:
    archive.writestr(entry, program.read_bytes())
