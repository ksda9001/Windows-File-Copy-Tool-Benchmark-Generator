<#
.SYNOPSIS
    Generate-TestFiles.ps1 - Windows File Copy Performance Benchmark Generator (V2.0 Enhanced)
#>

[CmdletBinding()]
param (
    [string]$TargetDir = "",
    [ValidateSet("Light", "Standard", "Full")]
    [string]$Preset = "Standard",
    [switch]$SkipLargeFiles
)

# 1. 巧妙处理默认路径：若未指定路径，默认创建在脚本所在目录，避免管理员模式下打入 C:\Windows\system32
if ([string]::IsNullOrWhiteSpace($TargetDir)) {
    if ($PSScriptRoot) {
        $TargetDir = Join-Path $PSScriptRoot "TestFiles"
    } else {
        $TargetDir = Join-Path (Get-Location) "TestFiles"
    }
}

$TargetDir = [System.IO.Path]::GetFullPath($TargetDir)

# 2. 长路径兼容处理函数 (支持 Windows MAX_PATH 260 字符突破)
function Get-LongPath {
    param ([string]$Path)
    $fullPath = [System.IO.Path]::GetFullPath($Path)
    if (-not $fullPath.StartsWith("\\?\")) {
        if ($fullPath.StartsWith("\\")) {
            return "\\?\UNC\" + $fullPath.Substring(2)
        } else {
            return "\\?\" + $fullPath
        }
    }
    return $fullPath
}

function Ensure-Directory {
    param ([string]$Path)
    $longPath = Get-LongPath $Path
    if (-not [System.IO.Directory]::Exists($longPath)) {
        [System.IO.Directory]::CreateDirectory($longPath) | Out-Null
    }
}

function New-FastFile {
    param (
        [string]$Path,
        [long]$SizeBytes
    )
    Ensure-Directory ([System.IO.Path]::GetDirectoryName($Path))
    $longPath = Get-LongPath $Path
    $stream = [System.IO.File]::Create($longPath)
    try {
        $stream.SetLength($SizeBytes)
    } finally {
        $stream.Close()
    }
}

function New-DataFile {
    param (
        [string]$Path,
        [byte[]]$Buffer
    )
    Ensure-Directory ([System.IO.Path]::GetDirectoryName($Path))
    $longPath = Get-LongPath $Path
    [System.IO.File]::WriteAllBytes($longPath, $Buffer)
}

Write-Host "==================================================" -ForegroundColor Cyan
Write-Host "    Windows 复制工具性能测试数据集生成器 (V2.0)" -ForegroundColor Cyan
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host "目标输出路径: $TargetDir" -ForegroundColor Yellow
Write-Host "生成预设模式: $Preset`n" -ForegroundColor Yellow

# 3. 检查磁盘剩余空间
$driveRoot = [System.IO.Path]::GetPathRoot($TargetDir)
try {
    $driveInfo = Get-WmiObject Win32_LogicalDisk -Filter "DeviceID='$($driveRoot.TrimEnd('\'))'" -ErrorAction SilentlyContinue
    if ($driveInfo) {
        $freeGB = [math]::Round($driveInfo.FreeSpace / 1GB, 2)
        Write-Host "目标盘容量信息: 驱动器 $($driveRoot) | 剩余可用空间: $freeGB GB" -ForegroundColor Gray
        if ($freeGB -lt 2 -and $Preset -eq "Full") {
            Write-Host "[警告] 磁盘剩余空间较小 ($freeGB GB)，建议使用 -Preset Light 模式！" -ForegroundColor Red
        }
    }
} catch {}

Ensure-Directory $TargetDir

# 4. 初始化内存缓冲数据
Write-Host "`n[1/5] 初始化内存缓冲数据..." -ForegroundColor Green
$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
$buffer4KB  = New-Object byte[] (4 * 1024)
$buffer64KB = New-Object byte[] (64 * 1024)
$buffer1MB  = New-Object byte[] (1 * 1024 * 1024)

$rng.GetBytes($buffer4KB)
$rng.GetBytes($buffer64KB)
$rng.GetBytes($buffer1MB)

# 配置预设参数
if ($Preset -eq "Light") {
    $smallFileCount = 1000
    $largeFiles = @(100MB, 200MB)
    $mediumCount = 5
} elseif ($Preset -eq "Standard") {
    $smallFileCount = 3000
    $largeFiles = @(500MB, 1GB)
    $mediumCount = 10
} else { # Full
    $smallFileCount = 5000
    $largeFiles = @(1GB, 2GB, 5GB)
    $mediumCount = 20
}

# 5. 生成海量小文件
$smallFilesDir = Join-Path $TargetDir "1_SmallFiles_IOPS"
Write-Host "[2/5] 生成海量小文件 (模拟代码库/配置文件/IOPS测试)..." -ForegroundColor Green
Write-Host "      预计生成 $smallFileCount 个小文件 (4KB ~ 64KB)..." -ForegroundColor Gray

$subDirCount = 30
for ($i = 1; $i -le $smallFileCount; $i++) {
    $dirIndex = $i % $subDirCount
    $filePath = Join-Path $smallFilesDir "SubDir_$dirIndex\small_file_$i.dat"
    
    if ($i % 2 -eq 0) {
        New-DataFile -Path $filePath -Buffer $buffer4KB
    } else {
        New-DataFile -Path $filePath -Buffer $buffer64KB
    }

    if ($i % 1000 -eq 0) {
        Write-Host "      已生成 $i / $smallFileCount 个小文件..." -ForegroundColor Gray
    }
}

# 6. 生成中型文件
$medFilesDir = Join-Path $TargetDir "2_MediumFiles_Mixed"
Write-Host "[3/5] 生成中型混合文件 (模拟文档/高分辨率图片)..." -ForegroundColor Green
Write-Host "      生成 $mediumCount 个 10MB ~ 30MB 尺寸文件..." -ForegroundColor Gray

for ($i = 1; $i -le $mediumCount; $i++) {
    $filePath = Join-Path $medFilesDir "medium_media_$i.bin"
    $targetMB = Get-Random -Minimum 10 -Maximum 31
    New-FastFile -Path $filePath -SizeBytes ($targetMB * 1MB)
}

# 7. 生成大文件
$largeFilesDir = Join-Path $TargetDir "3_LargeFiles_Throughput"
Write-Host "[4/5] 生成大文件 (顺序读写与吞吐带宽测试)..." -ForegroundColor Green

if ($SkipLargeFiles) {
    Write-Host "      [-SkipLargeFiles 启用了跳过大文件生成]" -ForegroundColor Yellow
} else {
    foreach ($size in $largeFiles) {
        $sizeGB = [math]::Round($size / 1GB, 2)
        $sizeMB = [math]::Round($size / 1MB, 0)
        $fileName = if ($sizeGB -ge 1) { "large_${sizeGB}GB.iso" } else { "large_${sizeMB}MB.iso" }
        Write-Host "      正在分配大文件: $fileName ..." -ForegroundColor Gray
        try {
            New-FastFile -Path (Join-Path $largeFilesDir $fileName) -SizeBytes $size
        } catch {
            Write-Host "      [跳过] 创建 $fileName 失败 (可能是磁盘空间不足)。" -ForegroundColor Red
        }
    }
}

# 8. 生成深层嵌套目录与边界文件 (完美支持 \\?\ 长路径突破 260 字符限制)
$deepFilesDir = Join-Path $TargetDir "4_DeepPaths_And_EdgeCases"
Write-Host "[5/5] 生成深层嵌套目录及边界测试文件 (测试 MAX_PATH 突破能力)..." -ForegroundColor Green

$currentDeepPath = $deepFilesDir
for ($depth = 1; $depth -le 25; $depth++) {
    $currentDeepPath = Join-Path $currentDeepPath "level_$depth"
    Ensure-Directory $currentDeepPath
    New-DataFile -Path (Join-Path $currentDeepPath "deep_file_$depth.txt") -Buffer $buffer4KB
}

$emptyFilesDir = Join-Path $deepFilesDir "EmptyFiles"
for ($i = 1; $i -le 50; $i++) {
    $filePath = Join-Path $emptyFilesDir "zero_byte_$i.tmp"
    New-FastFile -Path $filePath -SizeBytes 0
}

Write-Host "`n==================================================" -ForegroundColor Cyan
Write-Host "    测试数据集创建完成!" -ForegroundColor Cyan
Write-Host "==================================================" -ForegroundColor Cyan

# 统计信息
$allFiles = Get-ChildItem -Path (Get-LongPath $TargetDir) -Recurse -File
$totalSizeBytes = ($allFiles | Measure-Object -Property Length -Sum).Sum
$totalSizeGB = [math]::Round($totalSizeBytes / 1GB, 2)
$totalCount = $allFiles.Count
$totalDirs = (Get-ChildItem -Path (Get-LongPath $TargetDir) -Recurse -Directory).Count

Write-Host "统计概要:" -ForegroundColor Yellow
Write-Host "  - 根路径    : $TargetDir"
Write-Host "  - 文件总数  : $totalCount 个"
Write-Host "  - 文件夹总数: $totalDirs 个"
Write-Host "  - 数据总容量: $totalSizeGB GB`n"

Write-Host "推荐测试提示:" -ForegroundColor Cyan
Write-Host "  - 可使用 -Preset Light 生成快速测试集 (约 500MB)"
Write-Host "  - 可使用 -Preset Standard 生成标准测试集 (默认，约 2GB)"
Write-Host "  - 可使用 -Preset Full 生成完整大文件测试集 (约 8GB)"
Write-Host "  - 可使用 -SkipLargeFiles 仅测试小文件与深层目录"
