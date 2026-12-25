#!/usr/bin/env python3
"""Portable executable lookup for Flutter: which NAME and which -a NAME."""
import os
from pathlib import Path
import sys


def lookup(name, all_matches=False):
    if not name:
        return []
    candidates = [name] if '/' in name else [os.path.join(folder or '.', name) for folder in os.environ.get('PATH', '').split(os.pathsep)]
    found = []
    for candidate in candidates:
        path = os.path.abspath(candidate)
        if Path(path).is_file() and os.access(path, os.X_OK) and path not in found:
            found.append(path)
            if not all_matches:
                break
    return found


if __name__ == '__main__':
    args = sys.argv[1:]
    all_matches = bool(args and args[0] == '-a')
    if all_matches:
        args = args[1:]
    if not args or any(arg.startswith('-') for arg in args):
        sys.exit(1)
    success = True
    for arg in args:
        matches = lookup(arg, all_matches)
        if matches:
            print('\n'.join(matches))
        else:
            success = False
    sys.exit(0 if success else 1)
