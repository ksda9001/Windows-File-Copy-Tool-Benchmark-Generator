# 🚀 Windows File Copy Tool Benchmark Generator

[![Platform](https://img.shields.io/badge/Platform-Windows%2010%20%7C%2011-blue.svg)](https://microsoft.com/windows)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B%20%7C%207.x-blue.svg)](https://github.com/PowerShell/PowerShell)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

一个专门用于评估和测试 **Windows 文件复制工具（File Copy Utilities）** 性能与稳定性的自动化数据集生成工具。

用于测试自研 Windows 复制工具、`robocopy`、`teracopy` 或 `FastCopy` 在极值场景下的表现，涵盖 **海量小文件 IOPS、顺序读写极限吞吐、深层长路径解析及边界边缘条件**。

---

## 🌟 核心特性 (Features)

* 🚀 **秒级大文件分配**：基于 `.NET Stream` 文件系统预分配，数秒内生成 GB / TB 级连续文件。
* 🌲 **突破 260 字符长路径限制 (MAX_PATH)**：底层支持 `\\?\` UNC 规范，可自动创建 25+ 层嵌套的超深目录，用于测试复制工具的路径解析与容错能力。
* 🎲 **真实数据填充 (Non-Zero Buffer)**：使用加密随机数生成器 (RNG) 填充数据，防止由于全 0 字节导致磁盘驱动器、透明压缩或网络硬件传输速度虚高。
* 🛡️ **防误写与空间保护**：在管理员模式下运行能自动定位路径（防止写至 `C:\Windows\system32`），并在生成前检查磁盘可用空间。
* ⚡ **多版本兼容**：无缝支持 **Windows 10 / 11** 默认的 `Windows PowerShell 5.1` (包含 UTF-8 BOM 编码兼容修复) 以及 `PowerShell 7.x`。

---

## 📊 测试数据集说明 (Test Suites)

工具生成的测试数据集划分为 5 个核心分类，全面覆盖文件复制工具的核心能力维度：

| 测试分类 | 包含文件规格 | 评价指标 (Metrics) | 核心考察点 |
| :--- | :--- | :--- | :--- |
| **`1_SmallFiles_IOPS`** | 1,000 ~ 5,000 个 4KB~64KB 小文件，跨 30+ 目录 | **IOPS / 文件数/秒** | 测试线程池调度、句柄创建/关闭开销、目录递归遍历效率与碎片 I/O 延迟。 |
| **`2_MediumFiles_Mixed`** | 10 ~ 20 个 10MB~50MB 文件 | **综合传输速率 (MB/s)** | 模拟常见办公文档、高精照片与安装包的日常混合复制体验。 |
| **`3_LargeFiles_Throughput`** | 100MB ~ 5GB 连续大文件 | **极限吞吐带宽 (GB/s)** | 测试顺序读写带宽、内存 Buffer 尺寸优化及异步 I/O (IOCP / I/O Ring) 效率。 |
| **`4_DeepPaths_And_EdgeCases`** | 25 层深层嵌套目录 (路径长度 > 260 字符) | **长路径容错能力** | 测试是否完美支持 Win32 `\\?\` 扩展长路径与递归算法栈溢出防护。 |
| **`5_EmptyFiles`** | 50 ~ 100 个 0 字节空文件 | **边界处理速度** | 测试空元数据创建、逻辑越界控制与零长度 File Stream 的处理逻辑。 |

---

## 🛠️ 快速开始 (Quick Start)

### 选项 A：使用 PowerShell 脚本 (推荐)

获取脚本后，打开 PowerShell 运行：

```powershell
# 1. 使用默认参数运行 (生成约 1.5GB 规格的标准测试集)
.\Generate-TestFiles.ps1

# 2. 磁盘空间受限或虚拟机环境？使用轻量模式 (仅约 500MB)
.\Generate-TestFiles.ps1 -Preset Light

# 3. 仅测试小文件 IOPS 与长路径 (跳过所有 GB 级大文件)
.\Generate-TestFiles.ps1 -SkipLargeFiles

# 4. 指定生成至高吞吐固态硬盘 (NVMe / SSD)
.\Generate-TestFiles.ps1 -TargetDir "D:\Benchmark_Files" -Preset Full
```

#### 参数说明 (Parameters)

| 参数 | 类型 | 默认值 | 描述 |
| :--- | :--- | :--- | :--- |
| `-TargetDir` | `string` | `.\TestFiles` | 测试文件的目标存放路径。 |
| `-Preset` | `string` | `Standard` | 数据规模预设：`Light` (~500MB), `Standard` (~1.5GB), `Full` (~8GB)。 |
| `-SkipLargeFiles` | `switch` | `False` | 启用后将跳过分配 1GB+ 尺寸的大文件。 |

---

### 选项 B：使用 CMD / BAT 批处理脚本

如果环境禁止运行 PowerShell 脚本，可使用基于 `fsutil` 的批处理脚本：

```cmd
:: 默认生成在当前目录下
Generate-TestFiles.bat

:: 指定生成目标路径
Generate-TestFiles.bat D:\Benchmark_Files
```

---

## 📈 性能基准测试方法建议 (Methodology)

为了获得最科学准确的复制性能对比数据，建议按照以下步骤进行 Benchmarking：

### 1. 冷缓存 (Cold Cache) vs 热缓存 (Warm Cache)
* **冷缓存测试 (Cold)**：重启系统或清除系统文件缓存后测试，反映实际物理磁盘/网络的真实 I/O 极限。
* **热缓存测试 (Warm)**：连续第二次运行相同的复制任务，反映复制工具在内存数据已缓存时的纯 API 调度与内存传输效率。

### 2. 命令行基准对照 (Benchmark Baseline)
建议使用 Windows 内置最高效的 `robocopy` 作为参照组基准：

```cmd
:: 测多线程小文件 IOPS (8 线程)
robocopy .\TestFiles\1_SmallFiles_IOPS NUL /E /MT:8 /NJH /NJS

:: 测大文件吞吐
robocopy .\TestFiles\3_LargeFiles_Throughput NUL /J
```

---

## ❓ 常见问题 (FAQ)

> [!NOTE]
> **Q: 为什么生成的深层目录提示 `DirectoryNotFoundException`？**  
> A: 这是因为传统的 API 限制路径最大为 260 字符 (`MAX_PATH`)。V2.0 版本的 PowerShell 脚本已默认开启 `\\?\` 长路径前缀，确保能正常生成。您的复制工具也应当使用该 UNC 规范以支持长路径。

> [!TIP]
> **Q: 在 Windows PowerShell 5.1 运行报语法错误怎么办？**  
> A: 确保 `.ps1` 文件以 **UTF-8 with BOM** 编码保存。本项目代码已被转换为 BOM UTF-8，完美兼容中文 Windows 10 系统。

---

## 📄 开源协议 (License)

本项目采用 [MIT License](LICENSE) 协议开源。
