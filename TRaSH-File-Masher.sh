#!/bin/bash
# ==============================================================================
# SCRIPT: TRaSH File Masher
# VERSION: 1.2.2
# PURPOSE: Recursively scans multiple media directories (movies & shows), 
#          corrects TMDB ID brackets for Jellyfin, uses ffprobe to determine 
#          true resolution/HDR, and standardizes the filename.
# ==============================================================================

# --- Configuration ---
TARGET_DIRS=("/mnt/tank/media/movies" "/mnt/tank/media/shows") # <--- Verify your TrueNAS paths!
DRY_RUN=true                                                   # <--- Set to 'false' to actually rename the files

echo "========================================="
echo "       STARTING TRaSH FILE MASHER        "
echo "========================================="
if [ "$DRY_RUN" = true ]; then
    echo "⚠️  DRY RUN MODE ENABLED: No files will be changed."
else
    echo "🔥 LIVE MODE ENABLED: Files will be renamed."
fi
echo "========================================="

for TARGET_DIR in "${TARGET_DIRS[@]}"; do
    
    if [ ! -d "$TARGET_DIR" ]; then
        echo "[WARNING] Directory not found, skipping: $TARGET_DIR"
        continue
    fi

    echo "Scanning Directory: $TARGET_DIR"

    # Find all MKV and MP4 files recursively
    find "$TARGET_DIR" -type f \( -iname "*.mkv" -o -iname "*.mp4" \) | while read -r filepath; do
        
        dir=$(dirname "$filepath")
        filename=$(basename "$filepath")
        extension="${filename##*.}"
        base_name="${filename%.*}"

        # ==========================================================================
        # PHASE 1: THE CLEANUP
        # ==========================================================================
        clean_name=$(echo "$base_name" | perl -pe 's/[\{\[]tmdb(id)?-(\d+)[\}\]]/\[tmdbid-$2\]/ig')
        clean_name=$(echo "$clean_name" | perl -pe 's/(?i)\b(2160p|1080p|720p|480p|HDR|SDR|Remux)\b//g')
        clean_name=$(echo "$clean_name" | perl -pe 's/\s+-\s+-/\s-\s/g') 
        clean_name=$(echo "$clean_name" | perl -pe 's/^\s*-\s*//')       
        clean_name=$(echo "$clean_name" | perl -pe 's/\s*-\s*$//')       
        clean_name=$(echo "$clean_name" | perl -pe 's/\s+/ /g')          
        clean_name=$(echo "$clean_name" | perl -pe 's/\s+$//')           

        # ==========================================================================
        # PHASE 2: THE X-RAY
        # ==========================================================================
        width=$(./ffprobe -v error -select_streams v:0 -show_entries stream=width -of default=noprint_wrappers=1:nokey=1 "$filepath" | head -n 1 | tr -cd '0-9')
        height=$(./ffprobe -v error -select_streams v:0 -show_entries stream=height -of default=noprint_wrappers=1:nokey=1 "$filepath" | head -n 1 | tr -cd '0-9')
        transfer=$(./ffprobe -v error -select_streams v:0 -show_entries stream=color_transfer -of default=noprint_wrappers=1:nokey=1 "$filepath" | head -n 1 | tr -d '\r')

        if [ -z "$width" ] || [ -z "$height" ]; then
            echo "[ERROR] Could not probe: $filename"
            continue
        fi

        # ==========================================================================
        # PHASE 3: THE CALCULATION
        # ==========================================================================
        res="Unknown"
        
        # --- BUG FIX: Fully expanded if/elif block to prevent token errors ---
        if [ "$width" -ge 3200 ] || [ "$height" -ge 2100 ]; then 
            res="2160p"
        elif [ "$width" -ge 1900 ] || [ "$height" -ge 1000 ]; then 
            res="1080p"
        elif [ "$width" -ge 1200 ] || [ "$height" -ge 700 ]; then 
            res="720p"
        else 
            res="480p"
        fi

        hdr_tag=""
        if [[ "$transfer" == "smpte2084" ]] || [[ "$transfer" == "arib-std-b67" ]]; then
            hdr_tag=" HDR"
        fi

        # ==========================================================================
        # PHASE 4: THE RE-ASSEMBLY
        # ==========================================================================
        new_name="${clean_name} - ${res} Remux${hdr_tag}.${extension}"

        if [ "$filename" == "$new_name" ]; then continue; fi

        echo "📄 Original: $filename"
        echo "✨ Upgraded: $new_name"
        echo "-------------------------------------------------"

        if [ "$DRY_RUN" = false ]; then
            mv "$filepath" "$dir/$new_name"
        fi

    done
done

echo "Done Mashing Files!"#!/bin/bash
# ==============================================================================
# SCRIPT: TRaSH File Masher
# VERSION: 1.2.1
# PURPOSE: Recursively scans multiple media directories (movies & shows), 
#          corrects TMDB ID brackets for Jellyfin, uses ffprobe to determine 
#          true resolution/HDR, and standardizes the filename.
# ==============================================================================

# --- Configuration ---
TARGET_DIRS=("/mnt/tank/media/movies" "/mnt/tank/media/shows") # <--- Verify your TrueNAS paths!
DRY_RUN=true                                                   # <--- Set to 'false' to actually rename the files

echo "========================================="
echo "       STARTING TRaSH FILE MASHER        "
echo "========================================="
if [ "$DRY_RUN" = true ]; then
    echo "⚠️  DRY RUN MODE ENABLED: No files will be changed."
else
    echo "🔥 LIVE MODE ENABLED: Files will be renamed."
fi
echo "========================================="

for TARGET_DIR in "${TARGET_DIRS[@]}"; do
    
    if [ ! -d "$TARGET_DIR" ]; then
        echo "[WARNING] Directory not found, skipping: $TARGET_DIR"
        continue
    fi

    echo "Scanning Directory: $TARGET_DIR"

    # Find all MKV and MP4 files recursively
    find "$TARGET_DIR" -type f \( -iname "*.mkv" -o -iname "*.mp4" \) | while read -r filepath; do
        
        dir=$(dirname "$filepath")
        filename=$(basename "$filepath")
        extension="${filename##*.}"
        base_name="${filename%.*}"

        # ==========================================================================
        # PHASE 1: THE CLEANUP
        # ==========================================================================
        # 1. The Jellyfin Bracket Fixer: Forces {tmdb-123} to [tmdbid-123]
        clean_name=$(echo "$base_name" | perl -pe 's/[\{\[]tmdb(id)?-(\d+)[\}\]]/\[tmdbid-$2\]/ig')

        # 2. Destroy legacy quality tags
        clean_name=$(echo "$clean_name" | perl -pe 's/(?i)\b(2160p|1080p|720p|480p|HDR|SDR|Remux)\b//g')
        
        # 3. Format healing
        clean_name=$(echo "$clean_name" | perl -pe 's/\s+-\s+-/\s-\s/g') # Fix double hyphens
        clean_name=$(echo "$clean_name" | perl -pe 's/^\s*-\s*//')       # Remove leading hyphens
        clean_name=$(echo "$clean_name" | perl -pe 's/\s*-\s*$//')       # Remove trailing hyphens
        clean_name=$(echo "$clean_name" | perl -pe 's/\s+/ /g')          # Condense multiple spaces
        clean_name=$(echo "$clean_name" | perl -pe 's/\s+$//')           # Trim trailing space

        # ==========================================================================
        # PHASE 2: THE X-RAY
        # ==========================================================================
        width=$(./ffprobe -v error -select_streams v:0 -show_entries stream=width -of default=noprint_wrappers=1:nokey=1 "$filepath" | head -n 1 | tr -cd '0-9')
        height=$(./ffprobe -v error -select_streams v:0 -show_entries stream=height -of default=noprint_wrappers=1:nokey=1 "$filepath" | head -n 1 | tr -cd '0-9')
        transfer=$(./ffprobe -v error -select_streams v:0 -show_entries stream=color_transfer -of default=noprint_wrappers=1:nokey=1 "$filepath" | head -n 1 | tr -d '\r')

        if [ -z "$width" ] || [ -z "$height" ]; then
            echo "[ERROR] Could not probe: $filename"
            continue
        fi

        # ==========================================================================
        # PHASE 3: THE CALCULATION
        # ==========================================================================
        res="Unknown"
        if [ "$width" -ge 3200 ] || [ "$height" -ge 2100 ]; then res="2160p"
        elif [ "$width" -ge 1900 ] || [ "$height" -ge 1000 ]; then res="1080p"
        elif [ "$width" -ge 1200 ] || [ "$height" -ge 700 ]; then res="720p"
        else res="480p"
        fi

        hdr_tag=""
        if [[ "$transfer" == "smpte2084" ]] || [[ "$transfer" == "arib-std-b67" ]]; then
            hdr_tag=" HDR"
        fi

        # ==========================================================================
        # PHASE 4: THE RE-ASSEMBLY
        # ==========================================================================
        new_name="${clean_name} - ${res} Remux${hdr_tag}.${extension}"

        # --- BUG FIX: Added the missing semicolon before fi ---
        if [ "$filename" == "$new_name" ]; then continue; fi

        echo "📄 Original: $filename"
        echo "✨ Upgraded: $new_name"
        echo "-------------------------------------------------"

        if [ "$DRY_RUN" = false ]; then
            mv "$filepath" "$dir/$new_name"
        fi

    done
done

echo "Done Mashing Files!"#!/bin/bash
# ==============================================================================
# SCRIPT: TRaSH File Masher
# VERSION: 1.2.0
# PURPOSE: Recursively scans multiple media directories (movies & shows), 
#          corrects TMDB ID brackets for Jellyfin, uses ffprobe to determine 
#          true resolution/HDR, and standardizes the filename.
# ==============================================================================

# --- Configuration ---
# Use an array to scan multiple root folders in one execution
TARGET_DIRS=("/mnt/tank/media/movies" "/mnt/tank/media/shows") # <--- Verify your TrueNAS paths!
DRY_RUN=true                                                   # <--- Set to 'false' to actually rename the files

echo "========================================="
echo "       STARTING TRaSH FILE MASHER        "
echo "========================================="
if [ "$DRY_RUN" = true ]; then
    echo "⚠️  DRY RUN MODE ENABLED: No files will be changed."
else
    echo "🔥 LIVE MODE ENABLED: Files will be renamed."
fi
echo "========================================="

for TARGET_DIR in "${TARGET_DIRS[@]}"; do
    
    if [ ! -d "$TARGET_DIR" ]; then
        echo "[WARNING] Directory not found, skipping: $TARGET_DIR"
        continue
    fi

    echo "Scanning Directory: $TARGET_DIR"

    # Find all MKV and MP4 files recursively
    find "$TARGET_DIR" -type f \( -iname "*.mkv" -o -iname "*.mp4" \) | while read -r filepath; do
        
        dir=$(dirname "$filepath")
        filename=$(basename "$filepath")
        extension="${filename##*.}"
        base_name="${filename%.*}"

        # ==========================================================================
        # PHASE 1: THE CLEANUP
        # ==========================================================================
        # 1. The Jellyfin Bracket Fixer: Forces {tmdb-123} to [tmdbid-123]
        clean_name=$(echo "$base_name" | perl -pe 's/[\{\[]tmdb(id)?-(\d+)[\}\]]/\[tmdbid-$2\]/ig')

        # 2. Destroy legacy quality tags
        clean_name=$(echo "$clean_name" | perl -pe 's/(?i)\b(2160p|1080p|720p|480p|HDR|SDR|Remux)\b//g')
        
        # 3. Format healing
        clean_name=$(echo "$clean_name" | perl -pe 's/\s+-\s+-/\s-\s/g') # Fix double hyphens
        clean_name=$(echo "$clean_name" | perl -pe 's/^\s*-\s*//')       # Remove leading hyphens
        clean_name=$(echo "$clean_name" | perl -pe 's/\s*-\s*$//')       # Remove trailing hyphens
        clean_name=$(echo "$clean_name" | perl -pe 's/\s+/ /g')          # Condense multiple spaces
        clean_name=$(echo "$clean_name" | perl -pe 's/\s+$//')           # Trim trailing space

        # ==========================================================================
        # PHASE 2: THE X-RAY
        # ==========================================================================
        width=$(./ffprobe -v error -select_streams v:0 -show_entries stream=width -of default=noprint_wrappers=1:nokey=1 "$filepath" | head -n 1 | tr -cd '0-9')
        height=$(./ffprobe -v error -select_streams v:0 -show_entries stream=height -of default=noprint_wrappers=1:nokey=1 "$filepath" | head -n 1 | tr -cd '0-9')
        transfer=$(./ffprobe -v error -select_streams v:0 -show_entries stream=color_transfer -of default=noprint_wrappers=1:nokey=1 "$filepath" | head -n 1 | tr -d '\r')

        if [ -z "$width" ] || [ -z "$height" ]; then
            echo "[ERROR] Could not probe: $filename"
            continue
        fi

        # ==========================================================================
        # PHASE 3: THE CALCULATION
        # ==========================================================================
        res="Unknown"
        if [ "$width" -ge 3200 ] || [ "$height" -ge 2100 ]; then res="2160p"
        elif [ "$width" -ge 1900 ] || [ "$height" -ge 1000 ]; then res="1080p"
        elif [ "$width" -ge 1200 ] || [ "$height" -ge 700 ]; then res="720p"
        else res="480p"
        fi

        hdr_tag=""
        if [[ "$transfer" == "smpte2084" ]] || [[ "$transfer" == "arib-std-b67" ]]; then
            hdr_tag=" HDR"
        fi

        # ==========================================================================
        # PHASE 4: THE RE-ASSEMBLY
        # ==========================================================================
        new_name="${clean_name} - ${res} Remux${hdr_tag}.${extension}"

        if [ "$filename" == "$new_name" ]; then continue fi

        echo "📄 Original: $filename"
        echo "✨ Upgraded: $new_name"
        echo "-------------------------------------------------"

        if [ "$DRY_RUN" = false ]; then
            mv "$filepath" "$dir/$new_name"
        fi

    done
done

echo "Done Mashing Files!"#!/bin/bash
# ==============================================================================
# SCRIPT: The Metadata Standardizer (quality-fixer.sh)
# VERSION: 1.1.0
# PURPOSE: Recursively scans a media directory, corrects TMDB ID brackets for 
#          Jellyfin, uses ffprobe to determine true resolution/HDR, strips 
#          legacy quality tags, and standardizes the filename.
# ==============================================================================

# --- Configuration ---
TARGET_DIR="/mnt/tank/media/movies"  # <--- Change this to your actual TrueNAS path!
DRY_RUN=false                         # <--- Set to 'false' to actually rename the files

echo "========================================="
echo "   STARTING METADATA STANDARDIZATION     "
echo "========================================="
if [ "$DRY_RUN" = true ]; then
    echo "⚠️  DRY RUN MODE ENABLED: No files will be changed."
else
    echo "🔥 LIVE MODE ENABLED: Files will be renamed."
fi
echo "========================================="

# Find all MKV and MP4 files recursively
find "$TARGET_DIR" -type f \( -iname "*.mkv" -o -iname "*.mp4" \) | while read -r filepath; do
    
    dir=$(dirname "$filepath")
    filename=$(basename "$filepath")
    extension="${filename##*.}"
    base_name="${filename%.*}"

    # ==========================================================================
    # PHASE 1: THE CLEANUP (Removing legacy tags & fixing brackets)
    # ==========================================================================
    
    # --- NEW FEATURE: The Jellyfin Bracket Fixer ---
    # This hunts for {tmdb-123}, {tmdbid-123}, or [tmdb-123] and forces it to [tmdbid-123]
    clean_name=$(echo "$base_name" | perl -pe 's/[\{\[]tmdb(id)?-(\d+)[\}\]]/\[tmdbid-$2\]/ig')

    # We use Perl regex to hunt down and destroy any old quality tags, 
    # regardless of where they are hiding in the filename.
    clean_name=$(echo "$clean_name" | perl -pe 's/(?i)\b(2160p|1080p|720p|480p|HDR|SDR|Remux)\b//g')
    
    # Fix any formatting damage caused by ripping out words from the middle
    clean_name=$(echo "$clean_name" | perl -pe 's/\s+-\s+-/\s-\s/g') # Fix double hyphens
    clean_name=$(echo "$clean_name" | perl -pe 's/^\s*-\s*//')       # Remove leading hyphens
    clean_name=$(echo "$clean_name" | perl -pe 's/\s*-\s*$//')       # Remove trailing hyphens
    clean_name=$(echo "$clean_name" | perl -pe 's/\s+/ /g')          # Condense multiple spaces
    clean_name=$(echo "$clean_name" | perl -pe 's/\s+$//')           # Trim trailing space

    # ==========================================================================
    # PHASE 2: THE X-RAY (Probing the video file)
    # ==========================================================================
    # Extract width/height and strip out absolutely everything that isn't a number (0-9)
    width=$(./ffprobe -v error -select_streams v:0 -show_entries stream=width -of default=noprint_wrappers=1:nokey=1 "$filepath" | head -n 1 | tr -cd '0-9')
    height=$(./ffprobe -v error -select_streams v:0 -show_entries stream=height -of default=noprint_wrappers=1:nokey=1 "$filepath" | head -n 1 | tr -cd '0-9')
    
    # Extract color transfer and strip out invisible Windows carriage returns (\r)
    transfer=$(./ffprobe -v error -select_streams v:0 -show_entries stream=color_transfer -of default=noprint_wrappers=1:nokey=1 "$filepath" | head -n 1 | tr -d '\r')

    # Safety check: If ffprobe failed to read the file, skip it!
    if [ -z "$width" ] || [ -z "$height" ]; then
        echo "[ERROR] Could not probe: $filename"
        continue
    fi

    # ==========================================================================
    # PHASE 3: THE CALCULATION
    # ==========================================================================
    res="Unknown"
    
    # We use thresholds because movies are often cropped (e.g., 3840x1600 instead of 2160)
    if [ "$width" -ge 3200 ] || [ "$height" -ge 2100 ]; then
        res="2160p"
    elif [ "$width" -ge 1900 ] || [ "$height" -ge 1000 ]; then
        res="1080p"
    elif [ "$width" -ge 1200 ] || [ "$height" -ge 700 ]; then
        res="720p"
    else
        res="480p"
    fi

    hdr_tag=""
    # smpte2084 = HDR10 / Dolby Vision. arib-std-b67 = HLG (Hybrid Log-Gamma)
    if [[ "$transfer" == "smpte2084" ]] || [[ "$transfer" == "arib-std-b67" ]]; then
        hdr_tag=" HDR"
    fi

    # ==========================================================================
    # PHASE 4: THE RE-ASSEMBLY
    # ==========================================================================
    new_name="${clean_name} - ${res} Remux${hdr_tag}.${extension}"

    # If the file is already named perfectly, skip it
    if [ "$filename" == "$new_name" ]; then
        continue
    fi

    # Output the planned change
    echo "📄 Original: $filename"
    echo "✨ Upgraded: $new_name"
    echo "-------------------------------------------------"

    # Execute the rename if Dry Run is off
    if [ "$DRY_RUN" = false ]; then
        mv "$filepath" "$dir/$new_name"
    fi

done

echo "Done!"
