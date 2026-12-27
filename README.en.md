# Windows File Copy Tool Benchmark Generator

English | [简体中文](README.md)

Generate disposable synthetic datasets for comparing Windows file-copy utilities, such as Robocopy, TeraCopy, FastCopy, or your own implementation. The generator creates test inputs; it does not run or score the benchmarks.

Use an empty dedicated output directory: rerunning may overwrite test files with the same names. Free-space checks are advisory, and the Full preset needs adequate disk capacity.

## Quick start

From the repository directory in Windows PowerShell 5.1 or PowerShell 7 (the script has a UTF-8 BOM):

```powershell
.\Generate-TestFiles.ps1 -Preset Light
.\Generate-TestFiles.ps1
.\Generate-TestFiles.ps1 -SkipLargeFiles
.\Generate-TestFiles.ps1 -TargetDir "D:\Benchmark_Files" -Preset Full
```

| Parameter | Default | Purpose |
|---|---|---|
| `-TargetDir` | `TestFiles` next to the script | Output directory |
| `-Preset` | `Standard` | Light, Standard, or Full |
| `-SkipLargeFiles` | Off | Omit the large-file group |

## Dataset layout

| Preset | 4/64 KiB files (30 directories) | 10–30 MiB files | Large files |
|---|---:|---:|---|
| Light | 1,000 | 5 | 100 / 200 MiB |
| Standard | 3,000 | 10 | 500 MiB / 1 GiB |
| Full | 5,000 | 20 | 1 / 2 / 5 GiB |

Medium-size lengths vary randomly, so total size varies.

- `1_SmallFiles_IOPS/`: directory traversal and small-file operations; random nonzero buffers are reused.
- `2_MediumFiles_Mixed/`: mixed-size transfer.
- `3_LargeFiles_Throughput/`: sequential transfer. Medium and large files are allocated using Stream.SetLength, **not filled with incompressible random bytes**. Compression, deduplication and sparse allocation may affect results.
- `4_DeepPaths_And_EdgeCases/`: 25 nested levels, one 4 KiB file per level; its `EmptyFiles/` directory contains 50 zero-byte files.

The script uses Windows extended path prefixes for long-path testing. The copy utility must support them too.

## Batch alternative

The [batch script](Generate-TestFiles.bat) uses Windows fsutil, has its own dataset configuration and may require elevation.

```cmd
Generate-TestFiles.bat
Generate-TestFiles.bat D:\Benchmark_Files
```

## Benchmark method

Keep source, destination, options, and data identical. Record elapsed time, file and byte counts, and errors for cold and warm cache runs separately. Run only on disposable test directories. Compare against Robocopy using an empty destination for each run:

```cmd
robocopy .\TestFiles\1_SmallFiles_IOPS D:\Benchmark_Copy\Small /E /MT:8 /NJH /NJS
robocopy .\TestFiles\3_LargeFiles_Throughput D:\Benchmark_Copy\Large /J
```

## License

The previous README stated MIT; no LICENSE file is currently included at the repository root. Confirm the license text with the maintainer before redistributing.
