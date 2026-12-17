@echo off

cd..
nim c ol.nim
nim c config.nim
nim c exporter.nim
rcedit-x64 "Of Lands.exe" --set-icon "ol.ico"
set RETVAL_OL=%ERRORLEVEL%
rcedit-x64 "Of Lands Configurator.exe" --set-icon "ol.ico"
set RETVAL_CF=%ERRORLEVEL%
rcedit-x64 "Of Lands Map Exporter.exe" --set-icon "ol.ico"
set RETVAL_EX=%ERRORLEVEL%

: if both return values are 0, prompts successful compilation message
if %RETVAL_OL%+%RETVAL_CF%+%RETVAL_EX% LSS 1 (
    echo Compilation successful!
) else (
    echo Compilation failed
)