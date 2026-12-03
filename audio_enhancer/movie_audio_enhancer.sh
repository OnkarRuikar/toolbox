#!/usr/bin/env bash

# Author: Onkar Khadangale
# Repository: https://github.com/OnkarRuikar/toolbox/tree/main/audio_enhancer

# Setup: Linux
# ---------------
# 1. Install FFmpeg
#  sudo apt update
#  sudo apt install ffmpeg
#
# 2. Make this script file executable
#  chmod +x movie_audio_enhancer.sh
#
# 3. (Optional) Install ffmpeg-progress-yield for better live stats
#    sudo apt install pipx
#    pipx ensurepath
#  Close the terminal and open a new one.
#    pipx install ffmpeg-progress-yield
#    pipx ensurepath
#
#  Setup: macOS
# ------------------
# 1. nstall FFmpeg via Homebrew
#   brew install ffmpeg
#
# 2. (Optional) Install ffmpeg-progress-yield for better live stats.
#   brew install pipx
#   pipx ensurepath
#   pipx install ffmpeg-progress-yield
#
# 3. Make the script file executable
#    chmod +x movie_audio_enhancer.sh
#
# Usage
# -----------------
# Execute the script like the following
# ./movie_audio_enhancer.sh my_movie.mkv

# Script
# -------------------
# Stop on errors in the script itself.
set -o pipefail

# Find the directory containing this script.
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# Check that at least one input file was provided.
if [[ $# -eq 0 ]]; then
    echo "Usage: $0 <movie-file> [another-movie-file ...]"
    read -r -p "Press Enter to exit..."
    exit 1
fi

# Check FFmpeg availability.
if ! command -v ffmpeg >/dev/null 2>&1; then
    echo "ERROR: ffmpeg was not found."
    echo "Install FFmpeg using your Linux distribution's package manager."
    read -r -p "Press Enter to exit..."
    exit 1
fi

# Check optional progress wrapper.
if command -v ffmpeg-progress-yield >/dev/null 2>&1; then
    FFMPEG_CMD=(ffmpeg-progress-yield ffmpeg)
else
    FFMPEG_CMD=(ffmpeg)
    echo "NOTE: ffmpeg-progress-yield not found; using normal FFmpeg."
fi

# Try to use above-normal priority.
# Linux nice values: lower number = higher priority.
# -5 generally requires root/CAP_SYS_NICE.
if nice -n -5 true 2>/dev/null; then
    NICE_CMD=(nice -n -5)
    echo "Using elevated CPU scheduling priority (nice -5)."
else
    NICE_CMD=()
    echo "NOTE: Cannot set nice -5 without additional permissions."
    echo "Running with the current process priority."
fi

# Process each supplied input file.
for INPUT_ARG in "$@"; do

    # Resolve input to an absolute path.
    INPUT="$(realpath -- "$INPUT_ARG")"

    if [[ ! -f "$INPUT" ]]; then
        echo "ERROR: Input file does not exist: $INPUT_ARG"
        continue
    fi

    # Create output filename in the script's directory.
    BASENAME="$(basename -- "$INPUT")"
    EXT="${BASENAME##*.}"
    NAME="${BASENAME%.*}"

    if [[ "$BASENAME" == "$EXT" ]]; then
        OUTPUT="$SCRIPT_DIR/${BASENAME}_processed"
    else
        OUTPUT="$SCRIPT_DIR/${NAME}_processed.${EXT}"
    fi

    # Do not overwrite an existing output file.
    if [[ -e "$OUTPUT" ]]; then
        echo "ERROR: Output file already exists:"
        echo "$OUTPUT"
        echo "Skipping this file."
        continue
    fi

    echo
    echo "Input : $INPUT"
    echo
    echo "Processing audio: reducing loud peaks, lifting quieter dialogue,"
    echo "and normalizing overall loudness."
    echo "Video track is copied without re-encoding."
    echo

    # The default command sould work fine but if you wish to modify the ffmpeg command parameters then refer the description below.

    # acompressor: Think of a compressor as an automatic volume knob. When your audio gets too loud, it quickly turns it down; when it gets quiet again, it turns it back up.

    # threshold=0.125: The volume trigger point (-18dB). Value range from 0-1.(0-1)Any sound louder than this gets turned down. Anything quieter is left alone.

    # ratio=4: A 4:1 reduction ratio. For every 4 dB the sound goes above the threshold, the compressor only lets 1 dB pass through.

    # attack=20: How fast the compressor reacts, in milliseconds (20 ms). Once audio crosses the threshold, it takes 20 milliseconds to clamp down on the volume. This is fast enough to catch sudden loud noises without making the audio sound unnatural.

    # release=250: How fast the compressor lets go, in milliseconds (250 ms).

    # makeup=6: Makeup gain, in decibels (+6 dB). Because compressing loud parts lowers the overall volume, this boosts the entire signal back up by 6 dB so the audio doesn't sound too quiet.

    # loudnorm: Analyzes the perceived loudness of the entire track to make sure it matches modern streaming and podcast standards.

    # I=-16: Integrated Loudness target (-16 LUFS). This sets the average perceived loudness of the whole file. -16 LUFS is the standard target for podcasts, mobile devices, and web video (like YouTube).

    # TP=-2: True Peak maximum (-2 dBTP). This acts as a safety ceiling. It ensures no single audio spike goes above -2 dB, preventing harsh digital distortion (clipping) when the file is converted to formats like MP3 or AAC.

    # LRA=7: Loudness Range target (7 LU). This controls the difference between the quietest and loudest sections of your entire track. A value of 7 keeps the audio fairly consistent and easy to listen to in noisy environments (like a car) without sounding completely flat.

    # To improve video quality a bit, use `-vf "eq=contrast=1.3:brightness=0.09" \` instead of `-c:v copy \`. It will slightly enhance contrast and brightness. This will re-encode the video stream.

    "${NICE_CMD[@]}" "${FFMPEG_CMD[@]}" \
        -threads 0 \
        -filter_threads 0 \
        -hide_banner \
        -i "$INPUT" \
        -map '0:v?' -map '0:a?' -map '0:s?' \
        -map_metadata 0 \
        -map_chapters 0 \
        -c:v copy \
        -c:a aac -b:a 192k \
        -filter:a "acompressor=threshold=0.125:ratio=4:attack=20:release=250:makeup=6,loudnorm=I=-16:TP=-2:LRA=7" \
        -c:s copy \
        -max_muxing_queue_size 2048 \
        "$OUTPUT"

    STATUS=$?

    if [[ $STATUS -ne 0 ]]; then
        echo
        echo "Processing FAILED."
        echo "The source file has not been changed."
        echo "Check the FFmpeg error above."
        echo

        # Remove incomplete output, if one was created.
        rm -f -- "$OUTPUT"
        continue
    fi

    echo
    echo "SUCCESS!!"
    echo "$OUTPUT"
    echo

done

read -r -p "All processing finished. Press Enter to exit..."
