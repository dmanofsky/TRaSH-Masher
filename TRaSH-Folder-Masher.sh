#!/bin/bash
# ==============================================================================
# SCRIPT: TRaSH Folder Masher
# VERSION: 1.1.2
# PURPOSE: Depth-first scan of movies and shows. Standardizes TMDB brackets 
#          to [tmdbid-1234] and zero-pads TV season folders (e.g., Season 01).
# ==============================================================================

# --- Configuration ---
TARGET_DIRS=("/mnt/tank/media/movies" "/mnt/tank/media/shows") # <--- Verify your TrueNAS paths!
DRY_RUN=true                                                   # <--- Set to 'false' to actually rename the folders

echo "========================================="
echo "       STARTING TRaSH FOLDER MASHER      "
echo "========================================="
if [ "$DRY_RUN" = true ]; then
    echo "⚠️  DRY RUN MODE ENABLED: No directories will be changed."
else
    echo "🔥 LIVE MODE ENABLED: Directories will be renamed."
fi
echo "========================================="

for TARGET_DIR in "${TARGET_DIRS[@]}"; do
    
    if [ ! -d "$TARGET_DIR" ]; then
        echo "[WARNING] Directory not found, skipping: $TARGET_DIR"
        continue
    fi

    echo "Scanning Directory: $TARGET_DIR"

    # We MUST use -depth to process child folders BEFORE parent folders.
    find "$TARGET_DIR" -depth -type d | while read -r dirpath; do
        
        parent_dir=$(dirname "$dirpath")
        dirname=$(basename "$dirpath")
        
        # ==========================================================================
        # THE CLEANUP
        # ==========================================================================
        clean_dirname=$(echo "$dirname" | perl -pe 's/[\{\[]tmdb(id)?-(\d+)[\}\]]/\[tmdbid-$2\]/ig')
        clean_dirname=$(echo "$clean_dirname" | perl -pe 's/^Season\s+(\d)$/Season 0$1/ig')
        
        if [ "$dirname" == "$clean_dirname" ]; then continue; fi

        echo "📁 Original: $dirname"
        echo "✨ Upgraded: $clean_dirname"
        echo "-------------------------------------------------"

        if [ "$DRY_RUN" = false ]; then
            mv "$dirpath" "$parent_dir/$clean_dirname"
        fi

    done
done

echo "Done Mashing Folders!"#!/bin/bash
# ==============================================================================
# SCRIPT: TRaSH Folder Masher
# VERSION: 1.1.1
# PURPOSE: Depth-first scan of movies and shows. Standardizes TMDB brackets 
#          to [tmdbid-1234] and zero-pads TV season folders (e.g., Season 01).
# ==============================================================================

# --- Configuration ---
TARGET_DIRS=("/mnt/tank/media/movies" "/mnt/tank/media/shows") # <--- Verify your TrueNAS paths!
DRY_RUN=true                                                   # <--- Set to 'false' to actually rename the folders

echo "========================================="
echo "       STARTING TRaSH FOLDER MASHER      "
echo "========================================="
if [ "$DRY_RUN" = true ]; then
    echo "⚠️  DRY RUN MODE ENABLED: No directories will be changed."
else
    echo "🔥 LIVE MODE ENABLED: Directories will be renamed."
fi
echo "========================================="

for TARGET_DIR in "${TARGET_DIRS[@]}"; do
    
    if [ ! -d "$TARGET_DIR" ]; then
        echo "[WARNING] Directory not found, skipping: $TARGET_DIR"
        continue
    fi

    echo "Scanning Directory: $TARGET_DIR"

    # We MUST use -depth to process child folders BEFORE parent folders.
    find "$TARGET_DIR" -depth -type d | while read -r dirpath; do
        
        parent_dir=$(dirname "$dirpath")
        dirname=$(basename "$dirpath")
        
        # ==========================================================================
        # THE CLEANUP
        # ==========================================================================
        # 1. The Jellyfin Bracket Fixer
        clean_dirname=$(echo "$dirname" | perl -pe 's/[\{\[]tmdb(id)?-(\d+)[\}\]]/\[tmdbid-$2\]/ig')
        
        # 2. The Season Zero-Padder
        clean_dirname=$(echo "$clean_dirname" | perl -pe 's/^Season\s+(\d)$/Season 0$1/ig')
        
        # --- BUG FIX: Added the missing semicolon before fi ---
        if [ "$dirname" == "$clean_dirname" ]; then continue; fi

        echo "📁 Original: $dirname"
        echo "✨ Upgraded: $clean_dirname"
        echo "-------------------------------------------------"

        if [ "$DRY_RUN" = false ]; then
            mv "$dirpath" "$parent_dir/$clean_dirname"
        fi

    done
done

echo "Done Mashing Folders!"#!/bin/bash
# ==============================================================================
# SCRIPT: TRaSH Folder Masher
# VERSION: 1.1.0
# PURPOSE: Depth-first scan of movies and shows. Standardizes TMDB brackets 
#          to [tmdbid-1234] and zero-pads TV season folders (e.g., Season 01).
# ==============================================================================

# --- Configuration ---
TARGET_DIRS=("/mnt/tank/media/movies" "/mnt/tank/media/shows") # <--- Verify your TrueNAS paths!
DRY_RUN=true                                                   # <--- Set to 'false' to actually rename the folders

echo "========================================="
echo "       STARTING TRaSH FOLDER MASHER      "
echo "========================================="
if [ "$DRY_RUN" = true ]; then
    echo "⚠️  DRY RUN MODE ENABLED: No directories will be changed."
else
    echo "🔥 LIVE MODE ENABLED: Directories will be renamed."
fi
echo "========================================="

for TARGET_DIR in "${TARGET_DIRS[@]}"; do
    
    if [ ! -d "$TARGET_DIR" ]; then
        echo "[WARNING] Directory not found, skipping: $TARGET_DIR"
        continue
    fi

    echo "Scanning Directory: $TARGET_DIR"

    # We MUST use -depth to process child folders BEFORE parent folders.
    find "$TARGET_DIR" -depth -type d | while read -r dirpath; do
        
        parent_dir=$(dirname "$dirpath")
        dirname=$(basename "$dirpath")
        
        # ==========================================================================
        # THE CLEANUP
        # ==========================================================================
        # 1. The Jellyfin Bracket Fixer
        clean_dirname=$(echo "$dirname" | perl -pe 's/[\{\[]tmdb(id)?-(\d+)[\}\]]/\[tmdbid-$2\]/ig')
        
        # 2. NEW FEATURE: The Season Zero-Padder
        # Hunts for "Season 1" through "Season 9" and converts to "Season 01", etc.
        clean_dirname=$(echo "$clean_dirname" | perl -pe 's/^Season\s+(\d)$/Season 0$1/ig')
        
        if [ "$dirname" == "$clean_dirname" ]; then continue fi

        echo "📁 Original: $dirname"
        echo "✨ Upgraded: $clean_dirname"
        echo "-------------------------------------------------"

        if [ "$DRY_RUN" = false ]; then
            mv "$dirpath" "$parent_dir/$clean_dirname"
        fi

    done
done

echo "Done Mashing Folders!"#!/bin/bash
# ==============================================================================
# SCRIPT: TRaSH Folder Masher
# VERSION: 1.0.0
# PURPOSE: Safely performs a depth-first scan of media directories to hunt 
#          down non-compliant TMDB bracket formats (e.g., {tmdb-1234}) 
#          and standardizes them to the Jellyfin [tmdbid-1234] format.
# ==============================================================================

# --- Configuration ---
TARGET_DIR="/mnt/tank/media/movies"  # <--- Change this to your actual TrueNAS path!
DRY_RUN=true                         # <--- Set to 'false' to actually rename the folders

echo "========================================="
echo "       STARTING TRaSH FOLDER MASHER      "
echo "========================================="
if [ "$DRY_RUN" = true ]; then
    echo "⚠️  DRY RUN MODE ENABLED: No directories will be changed."
else
    echo "🔥 LIVE MODE ENABLED: Directories will be renamed."
fi
echo "========================================="

# We MUST use -depth. This forces 'find' to process child folders BEFORE 
# parent folders. If we renamed a parent first, the paths to all its 
# children would instantly break!
find "$TARGET_DIR" -depth -type d | while read -r dirpath; do
    
    parent_dir=$(dirname "$dirpath")
    dirname=$(basename "$dirpath")
    
    # ==========================================================================
    # THE CLEANUP (Fixing the brackets)
    # ==========================================================================
    # We use Perl regex to hunt down {tmdb-123}, {tmdbid-123}, or [tmdb-123] 
    # and forcefully reforge it into the TRaSH/Jellyfin standard: [tmdbid-123]
    clean_dirname=$(echo "$dirname" | perl -pe 's/[\{\[]tmdb(id)?-(\d+)[\}\]]/\[tmdbid-$2\]/ig')
    
    # If the folder name is already perfect (or has no TMDB ID), skip it
    if [ "$dirname" == "$clean_dirname" ]; then
        continue
    fi

    # Output the planned change
    echo "📁 Original: $dirname"
    echo "✨ Upgraded: $clean_dirname"
    echo "-------------------------------------------------"

    # Execute the rename if Dry Run is off
    if [ "$DRY_RUN" = false ]; then
        mv "$dirpath" "$parent_dir/$clean_dirname"
    fi

done

echo "Done Mashing!"
