# Movie Audio Enhancer – FFmpeg Batch Script

## What Does It Do?

Movie Audio Enhancer is a drag-and-drop script that improves movie audio by reducing the difference between loud and quiet sounds. In other words, the script does Dynamic Range Compression (DRC). It reduces excessively loud sounds such as gunshots, explosions, and action scenes while amplifying quieter dialogue so conversations are easier to hear. It also increases the overall volume of quiet movies through loudness normalization, while preventing audio peaks from clipping. The original video is copied without re-encoding, making processing considerably faster than re-encoding the entire movie. All audio language tracks are processed independently using the same settings.

## Supported File Formats

The script supports FFmpeg-compatible video formats, including: MKV, MP4, AVI, MOV, M4V and other FFmpeg-supported containers.

The output retains the original filename with `_processed` appended before the extension. For example, `Movie.mkv` becomes `Movie_processed.mkv`.

## How to Use

1. Download `movie_audio_enhancer.bat` (Windows) or `movie_audio_enhancer.sh` (Linux based systems).
2. Read the script and modify parameters as per your need.
3. Install FFmpeg using steps mentioned in the script file.
4. On Windows drag and drop a movie file onto the script file. On Linux execute the script with the movie file as a parameter.
5. Wait for audio processing to finish.
6. Find the processed movie in the same folder as the script file.

The original movie is not modified. The processed file is saved beside the BAT file, not beside the original movie.

## How It Works

The video stream is copied directly without re-encoding. Audio streams are decoded, processed and re-encoded as AAC at 192 kbps. Subtitles and metadata are preserved where supported by the output container.

## Important Notes

- Ensure sufficient free disk space for the processed output.
- Audio is re-encoded, so the output audio data is not bit-for-bit identical to the original.
- All audio language tracks receive the same processing settings.
- If the output filename already exists, the script stops rather than overwriting it.
- Processing time depends on movie duration, audio codec, CPU performance and the number of audio streams.
