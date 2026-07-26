@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

echo ==================================================
echo    Windows 复制工具性能测试数据集生成器 (BAT版)
echo ==================================================

set "TARGET_DIR=.\TestFiles_BAT"
if not "%~1"=="" set "TARGET_DIR=%~1"

echo 目标输出路径: %TARGET_DIR%
echo.

if not exist "%TARGET_DIR%" mkdir "%TARGET_DIR%"

REM 1. 海量小文件 (SmallFiles)
echo [1/3] 生成小文件 (1,000个 4KB 文件)...
set "SMALL_DIR=%TARGET_DIR%\1_SmallFiles_IOPS"
if not exist "%SMALL_DIR%" mkdir "%SMALL_DIR%"

for /L %%i in (1,1,1000) do (
    set "SUB_DIR=%SMALL_DIR%\SubDir_!random:~-1!"
    if not exist "!SUB_DIR!" mkdir "!SUB_DIR!"
    fsutil file createnew "!SUB_DIR!\small_%%i.dat" 4096 >nul 2>&1
)

REM 2. 中型文件 (MediumFiles)
echo [2/3] 生成中型文件 (10个 20MB 文件)...
set "MED_DIR=%TARGET_DIR%\2_MediumFiles_Mixed"
if not exist "%MED_DIR%" mkdir "%MED_DIR%"

for /L %%i in (1,1,10) do (
    fsutil file createnew "%MED_DIR%\medium_%%i.bin" 20971520 >nul 2>&1
)

REM 3. 大文件 (LargeFiles)
echo [3/3] 生成大文件 (1GB, 2GB)...
set "LARGE_DIR=%TARGET_DIR%\3_LargeFiles_Throughput"
if not exist "%LARGE_DIR%" mkdir "%LARGE_DIR%"

fsutil file createnew "%LARGE_DIR%\large_1GB.iso" 1073741824 >nul 2>&1
fsutil file createnew "%LARGE_DIR%\large_2GB.iso" 2147483648 >nul 2>&1

echo.
echo ==================================================
echo    测试数据集生成完成！
echo ==================================================
echo 根路径: %TARGET_DIR%
pause
