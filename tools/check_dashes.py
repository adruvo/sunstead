"""Fails when an em dash or en dash appears in a text file of the repository.

Usage: python tools/check_dashes.py
"""

import os
import sys

FORBIDDEN = ("\u2014", "\u2013")
SKIP_DIRS = {".git", ".godot", "addons", "out", "build", "reports", "__pycache__"}
TEXT_EXTENSIONS = {".gd", ".md", ".csv", ".cfg", ".tscn", ".tres", ".yml", ".py", ".cmd", ".sh",
                   ".txt", ".json", ".gdshader", ".godot", ".vdf"}


def main():
    found = []
    for root, dirs, files in os.walk("."):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        for name in files:
            if os.path.splitext(name)[1] not in TEXT_EXTENSIONS:
                continue
            path = os.path.join(root, name)
            with open(path, encoding="utf-8", errors="replace") as handle:
                for number, line in enumerate(handle, 1):
                    if any(dash in line for dash in FORBIDDEN):
                        found.append("%s:%d" % (path, number))
    for item in found:
        print("dash found:", item)
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
