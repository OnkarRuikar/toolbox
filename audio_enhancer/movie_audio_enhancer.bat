@echo off
setlocal

REM Author: Onkar Khadangale
REM Repository: https://github.com/OnkarRuikar/toolbox/tree/main/audio_enhancer

REM Setup
REM ---------------
REM 1. Install ffmpeg
REM Download [ffmpeg-git-full.7z](https://www.gyan.dev/ffmpeg/builds/) and extract it in 'c:\' drive.
REM Add C:\ffmpeg\bin folder to Windows' PATH variable.

REM 2. Optional. Install ffmpeg-progress-yield for better live stats

REM Usage
REM ----------------
REM 1. Drag and drop one MKV, MP4, MOV, AVI, FLV or other FFmpeg-supported video file onto this BAT script file.
REM 2. Or run the following command
REM    .\movie_audio_enhancer.bat movie.mkv

REM Script
REM ----------------
if "%~1"=="" (
    echo Drag a movie file onto this BAT file.
    echo.
    pause
    exit /b 1
)

where ffmpeg.exe >nul 2>&1
if errorlevel 1 (
    echo ERROR: ffmpeg.exe was not found.
    echo Install FFmpeg and add its bin folder to your Windows PATH,
    echo or place this BAT file in the same folder as ffmpeg.exe.
    echo.
    pause
    exit /b 1
)

set "INPUT=%~f1"
REM set "OUTPUT=%~dpn1_processed%~x1"
set "OUTPUT=%~dp0%~n1_processed%~x1"

if exist "%OUTPUT%" (
    echo ERROR: The output file already exists:
    echo "%OUTPUT%"
    echo Rename or move it, then try again.
    echo.
    pause
    exit /b 1
)

echo Input : "%INPUT%"
echo.
echo Processing audio: reducing loud peaks, lifting quieter dialogue,
echo and normalizing overall loudness. Video content is copied without re-encoding.
echo.

REM The default command sould work fine but if you wish modify the ffmpeg command parameters then refer the description below.

REM use /high if /abovenormal is slowing down your computer

REM acompressor: Think of a compressor as an automatic volume knob. When your audio gets too loud, it quickly turns it down; when it gets quiet again, it turns it back up.

REM threshold=0.125: The volume trigger point (-18dB). Value range from 0-1.(0-1)Any sound louder than this gets turned down. Anything quieter is left alone.

REM ratio=4: A 4:1 reduction ratio. For every 4 dB the sound goes above the threshold, the compressor only lets 1 dB pass through.

REM attack=20: How fast the compressor reacts, in milliseconds (20 ms). Once audio crosses the threshold, it takes 20 milliseconds to clamp down on the volume. This is fast enough to catch sudden loud noises without making the audio sound unnatural.

REM release=250: How fast the compressor lets go, in milliseconds (250 ms).

REM makeup=6: Makeup gain, in decibels (+6 dB). Because compressing loud parts lowers the overall volume, this boosts the entire signal back up by 6 dB so the audio doesn't sound too quiet.

REM loudnorm: Analyzes the perceived loudness of the entire track to make sure it matches modern streaming and podcast standards.

REM I=-16: Integrated Loudness target (-16 LUFS). This sets the average perceived loudness of the whole file. -16 LUFS is the standard target for podcasts, mobile devices, and web video (like YouTube).

REM TP=-2: True Peak maximum (-2 dBTP). This acts as a safety ceiling. It ensures no single audio spike goes above -2 dB, preventing harsh digital distortion (clipping) when the file is converted to formats like MP3 or AAC.

REM LRA=7: Loudness Range target (7 LU). This controls the difference between the quietest and loudest sections of your entire track. A value of 7 keeps the audio fairly consistent and easy to listen to in noisy environments (like a car) without sounding completely flat.

REM To improve video quality a bit, use `-vf "eq=contrast=1.3:brightness=0.09" ^` instead of `-c:v copy ^`. It will slightly enhance contrast and brightness. This will re-encode the video stream.

start "" /b /abovenormal /wait  ffmpeg-progress-yield ffmpeg.exe -threads 0 -filter_threads 0 -hide_banner -i "%INPUT%" ^
    -map 0:v? -map 0:a? -map 0:s? ^
    -map_metadata 0 -map_chapters 0 ^
    -c:v copy ^
    -c:a aac -b:a 192k ^
    -filter:a "acompressor=threshold=0.125:ratio=4:attack=20:release=250:makeup=6,loudnorm=I=-16:TP=-2:LRA=7" ^
    -c:s copy ^
    -max_muxing_queue_size 2048 ^
    "%OUTPUT%"

if errorlevel 1 (
    echo.
    echo Processing FAILED. The source file has not been changed.
    echo Some subtitle formats may not be compatible with the original
    echo container. See the FFmpeg error above.
    pause
    exit /b 1
)

echo.
echo SUCCESS!!
echo "%OUTPUT%"
pause
endlocal
