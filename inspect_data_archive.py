#!/usr/bin/env python3
import sys
import os
import plistlib
from pprint import pprint

# -------------------------------------------------
# Resolve input filename
# -------------------------------------------------
if len(sys.argv) > 1:
    filename = sys.argv[1]
else:
    filename = "Data.archive"

if not os.path.exists(filename):
    print(f"ERROR: File not found: {filename}")
    sys.exit(1)

# -------------------------------------------------
# Load plist
# -------------------------------------------------
print(f"Loading: {filename}\n")

with open(filename, "rb") as f:
    raw = f.read()

try:
    plist = plistlib.loads(raw)
except Exception as e:
    print("ERROR: Unable to decode plist\n")
    print(e)
    sys.exit(1)

print("=== BASIC INFO ===")
print(f"Type: {type(plist)}")
print(f"Keys: {list(plist.keys())}\n")

# -------------------------------------------------
# If it's NSKeyedArchiver-based, analyze $objects
# -------------------------------------------------
if "$objects" in plist:
    print("=== NSKeyedArchiver Structure Detected ===")
    objects = plist["$objects"]
    print(f"Total objects: {len(objects)}\n")

    # Preview first few objects
    print("=== First 10 Objects ===")
    for i, obj in enumerate(objects[:10]):
        print(f"[{i}] {repr(obj)}")
    print("")

    # Collect strings
    strings = [obj for obj in objects if isinstance(obj, str)]
    print(f"Total string objects: {len(strings)}")

    # Show strings containing slashes (likely file paths)
    probable_paths = [s for s in strings if "/" in s]

    # Limit output to avoid huge dumps
    print("\n=== Strings Containing '/' (likely paths) ===")
    for s in probable_paths[:50]:
        print(s)
    if len(probable_paths) > 50:
        print(f"... ({len(probable_paths)-50} more)\n")

else:
    print("No $objects array found — likely a normal plist.\n")
    print("=== Top-level Data Preview ===")
    for k in plist:
        print(f"KEY: {k}")
        pprint(plist[k])
        print("")
