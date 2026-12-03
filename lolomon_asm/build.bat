@echo off
setlocal
echo Assembling Lolomon Pure x86 Assembly (mingw32 IA-32)...
for %%f in (types pokemon battle_logic video_ui overworld menus_care audio save_main) do (
    echo   [AS] %%f.s
    gcc -c %%f.s -o %%f.o || goto :fail
)
echo   [LD] lolomon_asm.exe
gcc types.o pokemon.o battle_logic.o video_ui.o overworld.o menus_care.o audio.o save_main.o -o lolomon_asm.exe -mwindows -lgdi32 -luser32 -lmsimg32 -lwinmm -lgdiplus -lm || goto :fail
del /q types.o pokemon.o battle_logic.o video_ui.o overworld.o menus_care.o audio.o save_main.o
echo Build succeeded: lolomon_asm.exe
exit /b 0
:fail
echo Build FAILED!
exit /b 1
