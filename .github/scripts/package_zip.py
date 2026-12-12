#!/usr/bin/env python3
"""Stages the redistributable tree MMVII/ (binary, its DLLs from the conda environment, resources, PROJ/GDAL data).
usage: package_zip.py <checkout> <conda-prefix> <out-dir>      (Windows; needs: pip install pefile)"""
import shutil, sys
from pathlib import Path
import pefile

root, prefix, out = (Path(a) for a in sys.argv[1:4])
libbin = prefix / "Library" / "bin"
dest = out / "MMVII"
shutil.rmtree(dest, ignore_errors=True)
(dest / "bin").mkdir(parents=True)
shutil.copy2(root / "bin" / "MMVII.exe", dest / "bin")

# DLL closure: imports found in the environment are copied, the others are Windows system DLLs
todo, done = [dest / "bin" / "MMVII.exe"], set()
while todo:
    pe = pefile.PE(str(todo.pop()))
    # a DLL without imports has no such attribute; delay-loaded DLLs are listed apart
    for entry in getattr(pe, "DIRECTORY_ENTRY_IMPORT", []) + getattr(pe, "DIRECTORY_ENTRY_DELAY_IMPORT", []):
        name = entry.dll.decode()
        key = name.lower()
        if key in done:
            continue
        done.add(key)
        src = libbin / name
        if src.exists():
            shutil.copy2(src, dest / "bin" / name)
            todo.append(src)
print(len(done), "imported DLLs,", sum(1 for _ in (dest / "bin").glob("*.dll")), "copied")

for d in ("MMVII-LocalParameters", "MMVII-RessourceDir", "MMVII-TestDir", "bash-completion"):
    shutil.copytree(root / d, dest / d, ignore=shutil.ignore_patterns("Tmp", "MMVII-LogFile.txt", "MMVII-Tmp-Dir-Glob"))
shutil.copy2(root / "README.md", dest)
for lib in ("proj", "gdal"):  # data found next to the DLLs (../share), set by MMVII-env.bat otherwise
    src = prefix / "Library" / "share" / lib
    if src.is_dir():
        shutil.copytree(src, dest / "share" / lib)
(dest / "MMVII-env.bat").write_text("@echo off\r\nset PROJ_DATA=%~dp0share\\proj\r\nset GDAL_DATA=%~dp0share\\gdal\r\nset PATH=%~dp0bin;%PATH%\r\n")
