
#!/bin/bash

# Author: Safi-Ullah Safeer
# Description: Real-Time File Backup System

SOURCE_DIR="$HOME/source"
DEST_DIR="$HOME/backup"
LOG_FILE="$HOME/backup.log"

# Create destination if it doesn't exist
mkdir -p "$DEST_DIR"

echo "=================================="
echo " Real-Time Backup System Started"
echo "=================================="

# Monitor source directory recursively
inotifywait -m -r \
    -e close_write,moved_to \
    --format '%w%f' \
    "$SOURCE_DIR" |
while IFS= read -r FILE
do
    # Skip if file no longer exists or isn't a regular file
    [ -f "$FILE" ] || continue

    # Calculate relative file path
    RELATIVE_PATH="${FILE#"$SOURCE_DIR"/}"

    # Destination path
    BACKUP_FILE="$DEST_DIR/$RELATIVE_PATH"

    # Create required subdirectories
    mkdir -p "$(dirname "$BACKUP_FILE")"

    # Check file size in bytes
    FILE_SIZE=$(stat -c%s "$FILE")

    # Convert bytes to MB
    SIZE_MB=$(awk "BEGIN {printf \"%.2f\", $FILE_SIZE/1024/1024}")

    echo "[$(date)] Change detected: $FILE"
    echo "File Size: ${SIZE_MB} MB"

    # Backup only if file is greater than 15 MB
    if [ "$FILE_SIZE" -gt 15728640 ]; then

        # Copy to temporary file first
        TEMP_FILE="${BACKUP_FILE}.tmp"

        if cp -p -- "$FILE" "$TEMP_FILE"; then
            mv -f -- "$TEMP_FILE" "$BACKUP_FILE"

            echo "SUCCESS: Backup completed: $BACKUP_FILE"
            echo "[$(date)] SUCCESS: $FILE (${SIZE_MB} MB)" >> "$LOG_FILE"
        else
            rm -f -- "$TEMP_FILE"
            echo "ERROR: Backup failed: $FILE"
            echo "[$(date)] ERROR: $FILE" >> "$LOG_FILE"
        fi

    else
        echo "SKIPPED: File is smaller than or equal to 15 MB"
        echo "[$(date)] SKIPPED: $FILE (${SIZE_MB} MB)" >> "$LOG_FILE"
    fi

    echo "----------------------------------"

done

