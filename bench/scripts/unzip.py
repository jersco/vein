#!/usr/bin/env python3
"""unzip.py FILE.zip DIR, keeping what may be run, for a machine without unzip."""
import os, sys, zipfile
with zipfile.ZipFile(sys.argv[1]) as z:
    for i in z.infolist():
        path = z.extract(i, sys.argv[2])
        mode = i.external_attr >> 16
        if mode & 0o111:
            os.chmod(path, mode & 0o777)
