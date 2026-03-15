#!/bin/bash

PROJECT="/Volumes/REC_SSD/HBA Dropbox/John Abraham/Johns_Music/WNBB/WNBBWebPage/wnbb_relative.rwc"
SEARCH_ROOT="/Volumes/REC_SSD/HBA Dropbox/John Abraham/Johns_Music/WNBB"

LOG="/tmp/rw_dryrun.log"
MAP="/tmp/rw_pathmap.txt"

echo "RapidWeaver Path Repair Dry Run" > "$LOG"
echo "Project: $PROJECT" >> "$LOG"
echo "Search root: $SEARCH_ROOT" >> "$LOG"
echo "Date: $(date)" >> "$LOG"
echo "----------------------------------------" >> "$LOG"

# 1. Extract image references from project
grep -RhoEi '/[^"]+\.(jpg|jpeg|png|gif|tif|tiff|bmp|webp)' "$PROJECT" \
| sort -fu \
> /tmp/image_paths.txt

echo "" >> "$LOG"
echo "Found $(wc -l < /tmp/image_paths.txt) referenced image paths" >> "$LOG"
echo "----------------------------------------" >> "$LOG"

rm -f "$MAP"

while IFS= read -r broken; do
    filename=$(basename "$broken")

    # ---------------------------------------
    # Build alternate filename by replacing ALL dashes with spaces
    # (only in the basename, NOT the extension)
    # ---------------------------------------
    alt_filename=""

    case "$filename" in
        *.jpg|*.jpeg|*.png|*.gif|*.tif|*.tiff|*.bmp|*.webp)
            base="${filename%.*}"   # strip extension
            ext="${filename##*.}"   # extract extension
            alt_base="${base//-/ }" # replace all '-' with spaces
            alt_filename="${alt_base}.${ext}"
            ;;
    esac

    echo "" >> "$LOG"
    echo "=== Checking: $broken" >> "$LOG"
    echo "Primary filename: $filename" >> "$LOG"
    echo "Alternate filename: $alt_filename" >> "$LOG"

    # ---------------------------------------
    # Search #1: exact filename
    # ---------------------------------------
    IFS=$'\n' read -rd '' -a match_array < <(
        find "$SEARCH_ROOT" -type f -iname "$filename" 2>/dev/null
    )

    # ---------------------------------------
    # Search #2: alternate filename (spaces instead of dashes)
    # ---------------------------------------
    if [ ${#match_array[@]} -eq 0 ] && [ -n "$alt_filename" ]; then
        IFS=$'\n' read -rd '' -a match_array < <(
            find "$SEARCH_ROOT" -type f -iname "$alt_filename" 2>/dev/null
        )
    fi

    count=${#match_array[@]}

    # ---------------------------------------
    # Case: no matches
    # ---------------------------------------
    if [ "$count" -eq 0 ]; then
        echo "NO MATCH FOUND" >> "$LOG"
        echo "{ \"broken\": \"$broken\", \"status\": \"missing\" }" >> "$MAP"
        continue
    fi

    echo "Matches found: $count" >> "$LOG"
    for m in "${match_array[@]}"; do
        echo "  -> $m" >> "$LOG"
    done

    # ---------------------------------------
    # Case: exactly one match (great!)
    # ---------------------------------------
    if [ "$count" -eq 1 ]; then
        match="${match_array[0]}"

        # Compute relative path using Python
        projdir=$(dirname "$PROJECT")
        rel=$(python3 - <<PY
import os
print(os.path.relpath("$match", "$projdir"))
PY
        )

        echo "PROPOSED RELATIVE PATH: $rel" >> "$LOG"
        echo "{ \"broken\": \"$broken\", \"relative\": \"$rel\", \"status\": \"unique\" }" >> "$MAP"

    # ---------------------------------------
    # Case: duplicates — manual review required
    # ---------------------------------------
    else
        echo "DUPLICATES: human review required" >> "$LOG"
        echo "{ \"broken\": \"$broken\", \"options\": [" >> "$MAP"
        for m in "${match_array[@]}"; do
            echo "    \"$m\"," >> "$MAP"
        done
        echo "], \"status\": \"duplicate\" }" >> "$MAP"
    fi

done < /tmp/image_paths.txt

echo "" >> "$LOG"
echo "Dry run complete." >> "$LOG"
echo "Log written to: $LOG" >> "$LOG"
echo "Map written to: $MAP" >> "$LOG"

echo "Dry run complete."
echo "Log: $LOG"
echo "Map: $MAP"
