# Windows 文件复制工具基准测试数据集生成器

[English](README.en.md) | 简体中文

用于 Windows 10/11 上创建可重复使用的**合成测试目录**，对比 Robocopy、TeraCopy、FastCopy 或自研复制工具的小文件处理、吞吐量、深层路径与空文件处理能力。不会自动运行性能测试，也不读取真实业务数据。

> 请使用独立的空目录；重复运行会覆盖同名测试文件。Full 模式需要预留足够空间，空间检查仅提示风险，不保证写入一定成功。


## 第一次可复现复制对比

1. 在有足够剩余空间的磁盘上选一个独立空目录，先用 **Light**，不要直接生成 Full：`.\Generate-TestFiles.ps1 -TargetDir "D:\CopyBench-Source" -Preset Light`。
2. 检查已创建的子目录和文件大小，再选择一个单独的空目标目录，例如 `E:\CopyBench-Target-A`。不要把生成器指向业务文件夹。
3. 比较各复制工具时使用完全相同的源文件、等价选项、目标磁盘与校验策略；每轮用新的空目标目录，记录耗时和实际传输字节数。
4. 重复实验时考虑磁盘缓存、温度降速及后台 I/O；小文件处理和大文件吞吐量应分开比较。

生成中断或空间不足时，只清理自己创建的测试专用目录，改用更小预设再生成。生成器提供测试输入，不统计或评定复制工具成绩。

## 快速开始（PowerShell）

使用 Windows PowerShell 5.1（脚本已保存为 UTF-8 BOM）或 PowerShell 7，打开仓库目录后运行：

```powershell
.\Generate-TestFiles.ps1 -Preset Light
.\Generate-TestFiles.ps1
.\Generate-TestFiles.ps1 -SkipLargeFiles
.\Generate-TestFiles.ps1 -TargetDir "D:\Benchmark_Files" -Preset Full
```

| 参数 | 默认值 | 说明 |
|---|---|---|
| `-TargetDir` | 脚本目录下 `TestFiles` | 数据输出目录 |
| `-Preset` | `Standard` | Light / Standard / Full |
| `-SkipLargeFiles` | 关闭 | 跳过大文件组，保留其余组 |

## 数据集

以当前 [PowerShell 实现](Generate-TestFiles.ps1) 为准，各档位的中型文件大小随机，因此总体大小不是固定值。

| 预设 | 小文件（4/64 KiB，30 个目录） | 中型文件（10–30 MiB） | 大文件 |
|---|---:|---:|---|
| Light | 1,000 | 5 | 100 / 200 MiB |
| Standard | 3,000 | 10 | 500 MiB / 1 GiB |
| Full | 5,000 | 20 | 1 / 2 / 5 GiB |

- `1_SmallFiles_IOPS/`：创建与遍历性能；小文件以随机非零缓冲区写入（缓冲区复用）。
- `2_MediumFiles_Mixed/`：混合文件复制。
- `3_LargeFiles_Throughput/`：顺序文件吞吐。中、大文件利用 .NET Stream.SetLength 快速分配；**不是随机填满的不可压缩数据**，因此应单独考虑去重、压缩、稀疏文件的影响。
- `4_DeepPaths_And_EdgeCases/`：25 层深目录，每层一个 4 KiB 文件。
- `4_DeepPaths_And_EdgeCases/EmptyFiles/`：50 个空文件，属于边界测试组的子目录。

脚本使用 `\\?\` / `\\?\UNC\` 扩展路径前缀，便于测试超过传统 MAX_PATH 的路径；复制工具自身也需要相应支持。

## CMD / BAT 备选

[Generate-TestFiles.bat](Generate-TestFiles.bat) 是基于 Windows fsutil 的另一个入口，生成逻辑与 PowerShell 预设不完全相同，可能需要管理员权限。

```cmd
Generate-TestFiles.bat
Generate-TestFiles.bat D:\Benchmark_Files
```

## 如何进行可比测试

使用相同的数据集、复制选项、源/目标磁盘，分别记录首次（冷缓存）和重复（热缓存）运行的时间、文件数、字节数、失败情况。重启后的冷缓存测试须在保存工作后进行；不要用生产目录或清除生产数据。对照组可用 Robocopy，例如：

```cmd
robocopy .\TestFiles\1_SmallFiles_IOPS D:\Benchmark_Copy\Small /E /MT:8 /NJH /NJS
robocopy .\TestFiles\3_LargeFiles_Throughput D:\Benchmark_Copy\Large /J
```

每次使用相同条件下的新空目标目录，避免将跳过已有文件误算为复制性能。

## 许可证

旧版 README 声明 MIT 许可，但当前仓库根目录未包含 LICENSE 文件。分发前请向维护者核实许可文本。
