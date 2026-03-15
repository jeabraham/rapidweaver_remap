#!/bin/bash

PROJECT="/Volumes/REC_SSD/HBA Dropbox/John Abraham/Johns_Music/WNBB/WNBBWebPage/wnbb_relative.rwc"
IMG_ROOT="/Volumes/REC_SSD/HBA Dropbox/John Abraham/Johns_Music/WNBB"
MAP="/tmp/rw_pathmap.txt"

CMD_OUT="/tmp/rw_symlink_commands.sh"
LOG="/tmp/rw_symlink_gen.log"

echo "Generate Symlink Commands (NO ACTION PERFORMED)" > "$LOG"
echo "Project: $PROJECT" >> "$LOG"
echo "Image root: $IMG_ROOT" >> "$LOG"
echo "Map file: $MAP" >> "$LOG"
echo "Command output: $CMD_OUT" >> "$LOG"
echo "----------------------------------------" >> "$LOG"

{
    echo "#!/bin/bash"
    echo "# Generated symlink creation commands"
    echo "# Nothing has been executed yet."
    echo ""
} > "$CMD_OUT"

while IFS= read -r line; do

    # Only process missing/broken/unique entries
    echo "$line" | grep -Eq '"status": "(missing|broken|unique)"' || continue

    # Extract fields
    broken=$(printf "%s\n" "$line" \
        | grep -o '"broken": *"[^"]*"' \
        | sed 's/"broken": "//; s/"$//')

    rel=$(printf "%s\n" "$line" \
        | grep -o '"relative": *"[^"]*"' \
        | sed 's/"relative": "//; s/"$//')

    filename=$(basename "$broken")
    base="${filename%.*}"
    ext="${filename##*.}"

    echo "" >> "$LOG"
    echo "Broken/Stored: $broken" >> "$LOG"
    echo "Relative expected: $rel" >> "$LOG"

    # --- FIND MATCH ---

    # 1. Exact filename match anywhere under IMG_ROOT
    match=$(find "$IMG_ROOT" -type f -iname "$filename" | head -n 1)

    # 2. If none, try match ignoring whitespace differences
    if [ -z "$match" ]; then
        sanitized=$(echo "$filename" | tr -d ' ')
        match=$(find "$IMG_ROOT" -type f \
            -exec bash -c '
                for f; do
                    test "$(basename "$f" | tr -d " ")" = "'"$sanitized"'" && echo "$f"
                done
            ' bash {} + | head -n 1)
    fi

    # 3. If still none, try "*base*.$ext"
    if [ -z "$match" ]; then
        match=$(find "$IMG_ROOT" -type f -iname "*$base*.$ext" | head -n 1)
    fi

    if [ -z "$match" ]; then
        echo "NO MATCH FOUND for $filename" >> "$LOG"
        continue
    fi

    echo "MATCH FOUND: $match" >> "$LOG"

    # --- COMPUTE DESTINATION ---

    dest="$PROJECT/$rel"

    # Ensure directory exists
    dest_dir=$(dirname "$dest")
    echo "mkdir -p \"$dest_dir\"" >> "$CMD_OUT"

    echo "ln -sf \"$match\" \"$dest\"" >> "$CMD_OUT"
    echo "Would link: $dest -> $match" >> "$LOG"

done < "$MAP"

echo "" >> "$LOG"
echo "Symlink command generation finished." >> "$LOG"
echo "Commands written to: $CMD_OUT" >> "$LOG"
echo "Done."
