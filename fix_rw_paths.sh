#!/bin/bash

if [ $# -lt 1 ]; then
    echo "Usage: $0 <RapidWeaverProject.rwc>"
    exit 1
fi

PROJECT="$1"
MAP="/tmp/rw_pathmap.txt"

if [ ! -f "$MAP" ]; then
    echo "ERROR: Path map ($MAP) not found. Run the dry run first."
    exit 1
fi

if [ ! -d "$PROJECT" ]; then
    echo "ERROR: Project ($PROJECT) not found."
    exit 1
fi

# Make a timestamped backup
BACKUP="${PROJECT}_backup_$(date +%Y%m%d_%H%M%S)"
echo "Creating backup: $BACKUP"
cp -R "$PROJECT" "$BACKUP"

echo ""
echo "=============================="
echo " Applying Fixes to Project"
echo "=============================="
echo ""

# Parse the MAP file
while read -r line; do
    # Skip non-unique entries
    echo "$line" | grep -q '"status": "unique"' || continue

    broken=$(echo "$line"   | sed -n 's/.*"broken": "\([^"]*\)".*/\1/p')
    relative=$(echo "$line" | sed -n 's/.*"relative": "\([^"]*\)".*/\1/p')

    if [ -z "$broken" ] || [ -z "$relative" ]; then
        continue
    fi

    # Escape for sed
    escaped_broken=$(printf '%s\n' "$broken" | sed 's:[./&]:\\&:g')
    escaped_relative=$(printf '%s\n' "$relative" | sed 's:[/&]:\\&:g')

    echo "Fixing:"
    echo "  broken:   $broken"
    echo "  relative: $relative"

    # Replace in ALL project files
    grep -RIl "$broken" "$PROJECT" | while read -r file; do
        echo "    → updating $file"
        sed -i '' "s/$escaped_broken/$escaped_relative/g" "$file"
    done

done < "$MAP"

echo ""
echo "DONE."
echo "Your project has been updated!"
echo "Backup stored at:"
echo "  $BACKUP"
