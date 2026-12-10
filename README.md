# GCC Builds

This repository contains the definitions and scripts to build optimized toolchains for x86_64, armv7
and aarch64 (aka arm64 and armv8) architectures. The build process has been unified to create both
GCC binaries and sysroots in a single, efficient compilation pipeline.

## Building the Toolchains

Use the `build.sh` script to build the sysroots and GCC binaries using Docker. The current
restriction is that the container must run in x86_64. The sysroots for other architectures are built
using cross-compilation from x86_64.

### Using the Build Script

#### Building the Toolchains

For the default host (`x86_64`)

```shell
./build.sh 14.3.0 x86_64 .
./build.sh 14.3.0 armv7 .
./build.sh 14.3.0 aarch64 .
```

##### Building for Different Hosts

```shell
./build.sh 14.3.0 x86_64 . aarch64 # Build an aarch64 gcc that can target x86_64.
./build.sh 14.3.0 x86_64 . x86_64  # Build an x86_64 gcc that can target x86_64.
./build.sh 14.3.0 x86_64 .         # Shorthand for the above.
```

#### Output

The build process generates optimized toolchain archives:
- `gcc-toolchain-14.3.0-x86_64.tar.xz`
- `gcc-toolchain-14.3.0-armv7.tar.xz`
- `gcc-toolchain-14.3.0-aarch64.tar.xz`

These archives contain both the GCC binaries and the corresponding sysroot, providing a complete
hermetic toolchain for each target architecture.

### Dependency pins

By default, the Dockerfile pins the Ubuntu base image by digest, explicitly installed apt packages
by version, and source and bootstrap archives by SHA-256. A missing or incorrect archive checksum
fails the build before extraction. The requested GCC archive is an exception: its version is
selected by the user and its download is not verified by this project. The GCC source's own
`contrib/download_prerequisites` script downloads its prerequisites.

To refresh pins, change the relevant version or URL in the Dockerfile, then run:

```shell
set -o pipefail
pin_log=$(mktemp)
UNPINNED=1 ./build.sh 14.3.0 x86_64 . 2>&1 | tee "$pin_log"
grep 'PIN ' "$pin_log"
```

This mode pulls the current Ubuntu image, installs current apt packages and prints their versions,
and downloads the configured source and bootstrap archive versions without checking their hashes.
It prints the base image digest and the computed archive hashes; it does not automatically select
new source versions. It disables the Docker build cache so the pin output is complete for the
stages used by the build. Check the downloaded artifacts and their hashes against trusted upstream
information before copying the reported values into the corresponding Dockerfile `ARG`s and apt
package lists. A typical x86_64 build prints only the x86_64 patchelf checksum; obtain the aarch64
checksum separately if updating that artifact. Re-run a default pinned build after updating pins.

Direct Docker builds can use `--build-arg PINNED=0` to skip archive verification and apt version
pins; also set `--build-arg BASE_IMAGE=ubuntu:22.04` to refresh the base image. For pinned builds,
an overridden archive version also requires the matching `*_SHA256` build argument.

Explicit apt version pins do not freeze transitive packages or Ubuntu repositories, and older
package versions can disappear from the repositories. The runner image and GCC input also remain
mutable, so these pins do not guarantee bit-for-bit reproducible builds. The release workflow uses
pinned mode and pins its checkout action to a commit.

If you have [specified a host](#building-for-different-hosts) other than the default `x86_64`, the
archive names will be keyed by host:

- `gcc-toolchain-14.3.0-x86_64-host-aarch64.tar.xz`
- `gcc-toolchain-14.3.0-armv7-host-aarch64.tar.xz`
- `gcc-toolchain-14.3.0-aarch64-host-aarch64.tar.xz`

## Linkers

Each toolchain ships with multiple linkers:

- `ld` / `ld.bfd` and `ld.gold` from binutils (GNU ld is the default).
- `ld.lld` from [LLD](https://lld.llvm.org/), built from source as part of the same pipeline.

LLD is built from the LLVM sources alongside GCC and binutils. Because LLD is a single,
inherently cross-target linker, one x86_64 host build links for every supported target. To use it
instead of GNU ld, pass `-fuse-ld=lld` to the compiler:

```shell
gcc -fuse-ld=lld -o hello hello.c
```
