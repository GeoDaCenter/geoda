#!/usr/bin/env python3
"""Fail if a bundled proj.db predates the PROJ database layout metadata.

PROJ 6.2 added DATABASE.LAYOUT.VERSION.MAJOR/.MINOR to proj.db, and PROJ 9
throws when they are missing (proj.db from PROJ <= 6.1, such as the old
BuildTools/CommonDistFiles/proj copy). GeoDa sets PROJ_LIB to the proj/
directory beside the executable (Contents/Resources/proj on macOS), so a
stale database there breaks every CRS/reprojection call at run time.

Usage: verify_proj_db.py PATH_TO_PROJ_DB
"""

import sqlite3
import sys


def main(path):
    try:
        con = sqlite3.connect('file:%s?mode=ro' % path, uri=True)
        metadata = dict(con.execute('SELECT key, value FROM metadata'))
    except sqlite3.Error as exc:
        print('%s: cannot read PROJ metadata: %s' % (path, exc))
        return 1

    major = metadata.get('DATABASE.LAYOUT.VERSION.MAJOR')
    minor = metadata.get('DATABASE.LAYOUT.VERSION.MINOR')
    if major is None or minor is None:
        print('%s: metadata has no DATABASE.LAYOUT.VERSION.MAJOR/.MINOR; '
              'this is a PROJ <= 6.1 database, incompatible with PROJ 9' % path)
        return 1

    print('%s: PROJ database layout %s.%s (%d metadata rows)' %
          (path, major, minor, len(metadata)))
    return 0


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit('usage: verify_proj_db.py PATH_TO_PROJ_DB')
    sys.exit(main(sys.argv[1]))
