#!/usr/bin/env python3
"""Small extraction-only unzip fallback for Flutter's -o -q ARCHIVE -d DEST call."""
import os
from pathlib import Path
import stat
import sys
import zipfile


def extract(args):
    archive = None
    destination = Path('.')
    i = 0
    while i < len(args):
        arg = args[i]
        if arg == '-d':
            i += 1
            destination = Path(args[i])
        elif arg.startswith('-'):
            if not arg[1:] or any(c not in 'oq' for c in arg[1:]):
                raise ValueError('Unsupported unzip option: ' + arg)
        elif archive is None:
            archive = arg
        else:
            raise ValueError('Expected one ZIP archive')
        i += 1
    if archive is None:
        raise ValueError('Expected ZIP archive')
    root = destination.resolve()
    root.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(archive) as bundle:
        for entry in bundle.infolist():
            target = (root / entry.filename).resolve()
            if not target.is_relative_to(root):
                raise ValueError('ZIP entry escapes destination')
            mode = entry.external_attr >> 16
            if stat.S_ISLNK(mode):
                raise ValueError('Symbolic ZIP entries are unsupported')
            bundle.extract(entry, root)
            if mode & 0o777:
                os.chmod(target, mode & 0o777)


if __name__ == '__main__':
    try:
        extract(sys.argv[1:])
    except Exception as error:
        print('ZIP extraction failed: ' + str(error), file=sys.stderr)
        sys.exit(1)
