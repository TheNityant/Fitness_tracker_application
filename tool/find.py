#!/usr/bin/env python3
"""Permission-normalization fallback for the two find calls in pinned Flutter bootstrap."""
import os
from pathlib import Path
import stat
import sys


def normalize(args):
    if len(args) < 2:
        raise ValueError('Expected Flutter SDK permission-normalization arguments')
    root = Path(args[0])
    directories = args[1:] == ['-type', 'd', '-exec', 'chmod', '755', '{}', ';']
    executable = args[1:] == ['-type', 'f', '-perm', '/u+x', '-exec', 'chmod', 'a+x,a+r', '{}', ';']
    if not directories and not executable:
        raise ValueError('Unsupported find invocation; install native findutils for other uses')
    if not root.is_dir():
        raise ValueError('SDK directory does not exist')
    for current, folders, files in os.walk(root, followlinks=False):
        if directories:
            os.chmod(current, 0o755)
        else:
            for name in files:
                path = Path(current) / name
                if path.is_symlink():
                    continue
                mode = path.stat().st_mode
                if stat.S_ISREG(mode) and mode & stat.S_IXUSR:
                    os.chmod(path, stat.S_IMODE(mode) | 0o555)


if __name__ == '__main__':
    try:
        normalize(sys.argv[1:])
    except Exception as error:
        print('Flutter permission normalization failed: ' + str(error), file=sys.stderr)
        sys.exit(1)
