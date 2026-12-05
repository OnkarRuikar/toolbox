@echo off
setlocal

REM Author: Onkar Khadangale
REM Repository: https://github.com/OnkarRuikar/toolbox/tree/main/audio_enhancer

REM Setup
REM ---------------
REM 1. Install FFmpeg.
REM Download ffmpeg-git-full.7z from https://www.gyan.dev/ffmpeg/builds/
REM Extract it and add its bin folder (e.g. C:\ffmpeg\bin) to Windows PATH.
REM
REM 2. Optional: Install ffmpeg-progress-yield for better live progress stats.
REM The script automatically falls back to ffmpeg.exe if it is not installed.

REM Usage
REM ----------------
REM Drag and drop one video or audio file onto this BAT file.
REM Or run: .\movie_audio_enhancer.bat input.mp3

REM Script
REM ----------------
if "%~1"=="" (
    echo Drag a video or audio file onto this BAT file.
    echo.
    pause
    exit /b 1
)

where ffmpeg.exe >nul 2>&1
if errorlevel 1 (
    echo ERROR: ffmpeg.exe was not found.
    echo Install FFmpeg and add its bin folder to Windows PATH.
    echo.
    pause
    exit /b 1
)

where ffprobe.exe >nul 2>&1
if errorlevel 1 (
    echo ERROR: ffprobe.exe was not found.
    echo FFprobe is normally included with FFmpeg. Add its bin folder to PATH.
    echo.
    pause
    exit /b 1
)

REM Use ffmpeg-progress-yield when installed; otherwise run FFmpeg directly.
where ffmpeg-progress-yield >nul 2>&1
if errorlevel 1 (
    set "FFMPEG_CMD=ffmpeg.exe"
) else (
    set "FFMPEG_CMD=ffmpeg-progress-yield ffmpeg.exe"
)

set "INPUT=%~f1"
set "OUTPUT=%~dp0%~n1_processed%~x1"

if not exist "%INPUT%" (
    echo ERROR: Input file not found:
    echo "%INPUT%"
    echo.
    pause
    exit /b 1
)

if exist "%OUTPUT%" (
    echo ERROR: The output file already exists:
    echo "%OUTPUT%"
    echo Rename or move it, then try again.
    echo.
    pause
    exit /b 1
)

REM Detect whether the input contains a video stream.
REM Audio files with embedded cover art may also expose a video stream;
REM those files may be treated as video by this simple stream check.
ffprobe.exe -v error -select_streams V:0 -show_entries stream=codec_type -of csv=p=0 "%INPUT%" 2>nul | findstr /i /x "video" >nul
if errorlevel 1 goto :audio

:video
echo Input : "%INPUT%"
echo.
echo VIDEO MODE
echo Enhancing video contrast and brightness, compressing audio peaks,
echo lifting quieter dialogue, and normalizing overall loudness.
echo Video is re-encoded to apply the visual enhancement.
echo.

REM Audio compressor and loudness normalization:
REM threshold=0.125: compressor threshold (approximately -18 dBFS).
REM ratio=4:1: reduces loud sounds above the threshold.
REM attack=20 ms; release=250 ms.
REM makeup=6 dB: makeup gain after compression.
REM loudnorm: targets -16 LUFS integrated loudness, -2 dBTP true peak,
REM and 7 LU loudness range.

start "" /b /abovenormal /wait %FFMPEG_CMD% -threads 0 -filter_threads 0 -hide_banner -i "%INPUT%" ^
    -vf "eq=contrast=1.3:brightness=0.09" ^
    -map 0:v? -map 0:a? -map 0:s? ^
    -map_metadata 0 -map_chapters 0 ^
    -c:v libx264 -preset medium -crf 18 ^
    -c:a aac -b:a 192k ^
    -filter:a "acompressor=threshold=0.125:ratio=4:attack=20:release=250:makeup=6,loudnorm=I=-16:TP=-2:LRA=7" ^
    -c:s copy ^
    -max_muxing_queue_size 2048 ^
    "%OUTPUT%"
goto :check_result

:audio
echo Input : "%INPUT%"
echo.
echo AUDIO MODE
echo Increasing audio volume by 2 dB.
echo No video filters, compression, or loudness normalization will be applied.
echo.

REM Apply a straightforward +2 dB gain.
REM FFmpeg selects the default audio encoder for the output container/extension.
REM Metadata and chapters are retained where supported.
start "" /b /abovenormal /wait %FFMPEG_CMD% -threads 0 -filter_threads 0 -hide_banner -i "%INPUT%" ^
    -map 0:a ^
    -map_metadata 0 -map_chapters 0 ^
    -vn ^
    -af "acompressor=threshold=0.125:ratio=4:attack=20:release=250:makeup=6,loudnorm=I=-14:TP=-1:LRA=7" ^
    "%OUTPUT%"

:check_result
if errorlevel 1 (
    echo.
    echo Processing FAILED. The source file has not been changed.
    echo Check the FFmpeg error above. The selected output container may
    echo not support the default audio encoder or copied metadata.
    pause
    exit /b 1
)

if not exist "%OUTPUT%" (
    echo.
    echo ERROR: FFmpeg did not create the expected output file.
    pause
    exit /b 1
)

echo.
echo SUCCESS!!
echo "%OUTPUT%"
pause
endlocal
