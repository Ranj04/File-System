# Mini Filesystem (MFS) in C

A small teaching filesystem built on a block device, plus a demo shell (`fsshell`) that runs file and directory operations against a volume file. Built for CSC-415 (Operating Systems), "Basic File System" project.

## Team

Group "The Ducklings":

- Ty Bohlander
- Julia Bui
- Eugenio Ramirez
- Juan Ramirez
- Ranjiv Jithendran (rjithendran@sfsu.edu / ranjiv.jithendran@gmail.com)

The low-level block driver (`fsLow.h`, `fsLow.o`, `fsLowM1.o`), `fsshell.c`, and the `Hexdump` tool were provided by the course (Professor Bierman).

## What it does

- **Block I/O** through `LBAread` / `LBAwrite` on a volume file (block size 512 bytes).
- **Volume layout:** volume control block in block 0, a FAT-style free-space table in blocks 1-6, then the root directory (50 entries) and data blocks.
- **Directories:** fixed-size directories of `DirectoryEntry` records with `.` and `..`; absolute and relative paths; current working directory.
- **Files:** buffered open/read/write/seek/close in `b_io.c`.
- **Shell (`fsshell`):** the commands listed below, with readline history.

A new volume file is created and formatted the first time `fsshell` opens a path that doesn't exist. Opening an existing volume reuses it ("Volume already formatted").

## Build and run

The block driver ships only as prebuilt **Linux** objects with no source: `fsLow.o` (x86-64) and `fsLowM1.o` (64-bit ARM). So `fsshell` builds and runs only on Linux. On macOS or Windows, use Docker (below). Running `make` on a non-Linux host stops with a message saying so.

### Linux

Prerequisites: `gcc`, `make` and the readline headers (Debian/Ubuntu: `sudo apt-get install gcc make libreadline-dev`).

```sh
make                              # builds ./fsshell (picks fsLow.o or fsLowM1.o from uname -m)
make run                          # ./fsshell SampleVolume 10000000 512
./fsshell myvol 1000000 512       # any volume file, size in bytes, block size
make vrun                         # same as make run, under valgrind
make clean
```

Arguments: `fsshell volumeFile volumeSizeBytes blockSize`. Size and block size only matter when the volume file is created; an existing file keeps its own size.

### Docker (macOS, Windows or Linux)

```sh
docker build -t mfs .
docker run -it --rm -v "$PWD/volumes:/data" mfs
```

The container runs `./fsshell /data/SampleVolume 10000000 512`. Mounting `./volumes` keeps the volume file between runs (it's gitignored). To use another volume or size:

```sh
docker run -it --rm -v "$PWD/volumes:/data" mfs ./fsshell /data/myvol 1000000 512
```

On Apple Silicon the image builds for 64-bit ARM and links `fsLowM1.o`; on x86-64 hosts it links `fsLow.o`.

### Example session

```
Prompt > md docs
Prompt > touch docs/notes.txt
Prompt > cp2fs host.txt docs/readme.txt
Prompt > ls docs
Prompt > cat docs/readme.txt
Prompt > cd docs
Prompt > pwd
Prompt > exit
```

## Shell commands

| Command   | Description                                | Example                         |
| --------- | ------------------------------------------ | ------------------------------- |
| `ls`      | List a directory (`-a` all, `-l` long)     | `ls` / `ls -l docs`             |
| `cp`      | Copy a file within this filesystem         | `cp src [dest]`                 |
| `mv`      | Move or rename a file or directory         | `mv src dest`                   |
| `md`      | Make a directory                           | `md projects`                   |
| `rm`      | Remove a file, or an empty directory       | `rm file.txt` / `rm emptydir`   |
| `touch`   | Create an empty file                       | `touch notes.txt`               |
| `cat`     | Print a file to the console                | `cat notes.txt`                 |
| `cp2l`    | Copy from this filesystem to the host      | `cp2l fsfile [hostfile]`        |
| `cp2fs`   | Copy from the host into this filesystem    | `cp2fs hostfile [fsfile]`       |
| `cd`      | Change directory                           | `cd docs`                       |
| `pwd`     | Print the working directory                | `pwd`                           |
| `history` | Show command history                       | `history`                       |
| `help`    | Show help                                  | `help`                          |
| `exit`    | Close the volume and quit                  | `exit`                          |

## Code layout

| File | Contents |
| ---- | -------- |
| `fsInit.c` | Formats a new volume (VCB, free space, root directory) or loads an existing one |
| `freeSpace.c` / `.h` | FAT-style free-space table: allocate, release, extend chains |
| `createDirectory.c` / `.h` | Directory entry struct and directory creation |
| `mfs.c` / `.h` | Path parsing and directory operations (`fs_mkdir`, `fs_rmdir`, `fs_opendir`, `fs_readdir`, `fs_setcwd`, `fs_getcwd`, `fs_stat`, `fs_delete`, `fs_mv`) |
| `b_io.c` / `.h` | Buffered file I/O (`b_open`, `b_read`, `b_write`, `b_seek`, `b_close`) |
| `vcb.h` | Volume control block struct (`vcb.c` is not part of the build) |
| `fsshell.c` | Interactive shell (course-provided driver) |
| `fsLow.h`, `fsLow.o`, `fsLowM1.o` | Course-provided block driver, prebuilt for Linux |
| `Hexdump/` | Course-provided tool for inspecting a volume file |

## Known issues

These are bugs in the submitted design. Fixing them would change the on-disk format, so they're documented rather than fixed, and existing volume files keep working as they are.

- **Free-space table too small.** The FAT is fixed at 6 blocks (768 entries), but a 10,000,000-byte volume has about 19,500 blocks. Entries for blocks past 768 fall outside the table and land on the root directory and data blocks, so a large or busy volume gets corrupted.
- **Files don't grow past one block.** A new file gets one block and is never extended, while reads and writes address blocks contiguously from the start block. Writing more than 512 bytes to a file (for example `cp2fs` of a larger host file) overwrites whatever follows it on disk.
- **Freed blocks aren't reused.** `releaseBlocks` links freed blocks into a list, but `allocateBlocks` only looks for blocks marked free and scans forward, so space from deleted files is never handed out again.
- **Directories are written twice.** `createDirectory` writes the new directory contiguously and then again by walking its block chain, which is wrong if the chain isn't contiguous.
- **`mv` inside a subdirectory** that isn't the current directory loads the parent twice and the second write can overwrite the first. A moved directory keeps its old `..` entry.
- **Truncate and seek.** `O_TRUNC` sets the size to 0 without releasing blocks, and `b_seek` doesn't reload the buffer when it moves to another block.
- **Deleted entries** are marked by renaming them to `NULL`, and lookups don't check the in-use flag, so a file actually named `NULL` can match a deleted slot.
- **No automated tests.**
