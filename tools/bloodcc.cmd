@echo off
setlocal enabledelayedexpansion
set "ARGS=%*"
set "ARGS=!ARGS:-fno-gnu-inline-asm=!"
clang -fgnu-inline-asm !ARGS!
