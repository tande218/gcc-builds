# Copyright (c) Joby Aviation 2022
# Original authors: Thulio Ferraz Assis (thulio@aspect.dev), Aspect.dev
#
# Copyright (c) Thulio Ferraz Assis 2024-2025
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# Global ARG needed so HOST_ARCH can be used in FROM instructions (stage selectors).
# This allows us to conditionally depend on either a single gcc build (if HOST_ARCH=x86_64),
# or a Canadian Cross build (using a bootstrapped gcc to cross-bootstrap gcc for another host).
ARG HOST_ARCH=x86_64
ARG BASE_IMAGE=ubuntu:22.04@sha256:b000e69a50ff940390233025e7a337fb8469b509e2334fa4d018ac30f3e18cdb
ARG PINNED=1

FROM ${BASE_IMAGE} AS base_image
ARG PINNED

WORKDIR /bin
SHELL ["/bin/bash", "-c"]

WORKDIR /
RUN --mount=source=apt-install.sh,target=/usr/bin/apt-install.sh apt-install.sh \
        bison=2:3.8.2+dfsg-1ubuntu0.22.04.1 \
        bzip2=1.0.8-5ubuntu0.1 \
        curl=7.81.0-1ubuntu1.30 \
        dpkg-dev=1.21.1ubuntu2.6 \
        file=1:5.41-3ubuntu0.1 \
        gawk=1:5.1.0-1ubuntu0.2 \
        gettext=0.21-4ubuntu4 \
        less=590-1ubuntu0.22.04.3 \
        zlib1g-dev=1:1.2.11.dfsg-2ubuntu9.2 \
        m4=1.4.18-5ubuntu2 \
        make=4.3-4.1build1 \
        pkg-config=0.29.2-1ubuntu3 \
        python3=3.10.6-1~22.04.1 \
        rsync=3.2.8-0ubuntu0.22.04.1 \
        texinfo=6.8-4build1 \
        xsltproc=1.1.34-4ubuntu0.22.04.5 \
        xz-utils=5.2.5-2ubuntu1.2

####################################################################################################
# Download steps
####################################################################################################

FROM base_image AS kernel_download
ARG KERNEL_VERSION=4.9
ARG KERNEL_SHA256=029098dcffab74875e086ae970e3828456838da6e0ba22ce3f64ef764f3d7f1a
WORKDIR /downloads/kernel
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh KERNEL \
        "https://cdn.kernel.org/pub/linux/kernel/v4.x/linux-${KERNEL_VERSION}.tar.xz" "${KERNEL_SHA256}" --strip-components=1

FROM base_image AS glibc_download
ARG GLIBC_VERSION=2.28
ARG GLIBC_SHA256=b1900051afad76f7a4f73e71413df4826dce085ef8ddb785a945b66d7d513082
WORKDIR /downloads/glibc
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh GLIBC \
        "https://ftp.gnu.org/gnu/glibc/glibc-${GLIBC_VERSION}.tar.xz" "${GLIBC_SHA256}" --strip-components=1

FROM base_image AS gcc_download
ARG GCC_VERSION
WORKDIR /downloads/gcc
RUN curl --fail-early --location https://ftp.gnu.org/gnu/gcc/gcc-${GCC_VERSION}/gcc-${GCC_VERSION}.tar.xz \
        | tar --xz --extract --strip-components=1 --file -
RUN ./contrib/download_prerequisites

FROM base_image AS util-macros_download
ARG UTIL_MACROS_VERSION=1.17
ARG UTIL_MACROS_SHA256=a7de22d6828b2a4469d32b4744ac2fe9103fcb85e72dd70794ef77f188946371
WORKDIR /downloads/util-macros
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh UTIL_MACROS \
        "https://www.x.org/releases/X11R7.7/src/util/util-macros-${UTIL_MACROS_VERSION}.tar.gz" "${UTIL_MACROS_SHA256}" --strip-components=1
FROM base_image AS xproto_download
ARG XPROTO_VERSION=7.0.23
ARG XPROTO_SHA256=07efb40fdd23943ec554920eaf1fe175f70d20127c7a0ee8ab818bd88226f696
WORKDIR /downloads/xproto
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh XPROTO \
        "https://www.x.org/releases/X11R7.7/src/proto/xproto-${XPROTO_VERSION}.tar.gz" "${XPROTO_SHA256}" --strip-components=1
FROM base_image AS xextproto_download
ARG XEXTPROTO_VERSION=7.3.0
ARG XEXTPROTO_SHA256=1b1bcdf91221e78c6c33738667a57bd9aaa63d5953174ad8ed9929296741c9f5
WORKDIR /downloads/xextproto
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh XEXTPROTO \
        "https://www.x.org/releases/individual/proto/xextproto-${XEXTPROTO_VERSION}.tar.gz" "${XEXTPROTO_SHA256}" --strip-components=1
FROM base_image AS kbproto_download
ARG KBPROTO_VERSION=1.0.6
ARG KBPROTO_SHA256=01fd22286ca9c2a93ca7bb686dbb2f3c108ceb944cd3dfdc9ceeb50f9b7f4505
WORKDIR /downloads/kbproto
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh KBPROTO \
        "https://www.x.org/releases/X11R7.7/src/proto/kbproto-${KBPROTO_VERSION}.tar.gz" "${KBPROTO_SHA256}" --strip-components=1
FROM base_image AS inputproto_download
ARG INPUTPROTO_VERSION=2.2
ARG INPUTPROTO_SHA256=ce20535f66529f7b7d79768cb2de36bf71648092de0a4741e4efb5c537ea7dee
WORKDIR /downloads/inputproto
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh INPUTPROTO \
        "https://www.x.org/releases/X11R7.7/src/proto/inputproto-${INPUTPROTO_VERSION}.tar.gz" "${INPUTPROTO_SHA256}" --strip-components=1
FROM base_image AS xcb-proto_download
ARG XCB_PROTO_VERSION=1.7.1
ARG XCB_PROTO_SHA256=a101cf4987609ca702cfefdbabcd48dde39511539459c284fbcda19e31394b9f
WORKDIR /downloads/xcb-proto
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh XCB_PROTO \
        "https://www.x.org/releases/X11R7.7/src/xcb/xcb-proto-${XCB_PROTO_VERSION}.tar.gz" "${XCB_PROTO_SHA256}" --strip-components=1
FROM base_image AS libXau_download
ARG LIBXAU_VERSION=1.0.7
ARG LIBXAU_SHA256=cbb81b4ba0f585faac8b9914b0bdbef6e0ef886a30c70d6584e2b30efeda9ac4
WORKDIR /downloads/libXau
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh LIBXAU \
        "https://www.x.org/releases/X11R7.7/src/lib/libXau-${LIBXAU_VERSION}.tar.gz" "${LIBXAU_SHA256}" --strip-components=1
FROM base_image AS xtrans_download
ARG XTRANS_VERSION=1.2.7
ARG XTRANS_SHA256=ef3d2c236adb609813e1e8397e1f92b5496436379edf4336ec38611b8e1d55ef
WORKDIR /downloads/xtrans
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh XTRANS \
        "https://www.x.org/releases/X11R7.7/src/lib/xtrans-${XTRANS_VERSION}.tar.gz" "${XTRANS_SHA256}" --strip-components=1
FROM base_image AS libxcb_download
ARG LIBXCB_VERSION=1.8.1
ARG LIBXCB_SHA256=a171c660155dedf1fda9802a37abd04097820486525f4b6618a6203e9ce368a9
WORKDIR /downloads/libxcb
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh LIBXCB \
        "https://www.x.org/releases/X11R7.7/src/xcb/libxcb-${LIBXCB_VERSION}.tar.gz" "${LIBXCB_SHA256}" --strip-components=1
FROM base_image AS libpthread-stubs_download
ARG LIBPTHREAD_STUBS_VERSION=0.4
ARG LIBPTHREAD_STUBS_SHA256=50d5686b79019ccea08bcbd7b02fe5a40634abcfd4146b6e75c6420cc170e9d9
WORKDIR /downloads/libpthread-stubs
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh LIBPTHREAD_STUBS \
        "https://www.x.org/releases/individual/xcb/libpthread-stubs-${LIBPTHREAD_STUBS_VERSION}.tar.gz" "${LIBPTHREAD_STUBS_SHA256}" --strip-components=1
FROM base_image AS libX11_download
ARG LIBX11_VERSION=1.5.0
ARG LIBX11_SHA256=2ddc05170baf70dd650ee6108c5882eb657cafaf61a5b5261badb26703122518
WORKDIR /downloads/libX11
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh LIBX11 \
        "https://www.x.org/releases/X11R7.7/src/lib/libX11-${LIBX11_VERSION}.tar.gz" "${LIBX11_SHA256}" --strip-components=1
FROM base_image AS binutils_download
ARG BINUTILS_VERSION=2.46.0
ARG BINUTILS_SHA256=d75a94f4d73e7a4086f7513e67e439e8fcdcbb726ffe63f4661744e6256b2cf2
WORKDIR /downloads/binutils
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh BINUTILS \
        "https://ftp.gnu.org/gnu/binutils/binutils-${BINUTILS_VERSION}.tar.xz" "${BINUTILS_SHA256}" --strip-components=1
FROM base_image AS llvm_download
ARG LLVM_VERSION=22.1.7
ARG LLVM_SHA256=5cc4a3f12bba50b6bdfb4b61bdc852117a0ff2517807c3902fc13267fb93562e
WORKDIR /downloads/llvm
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh LLVM \
        "https://github.com/llvm/llvm-project/releases/download/llvmorg-${LLVM_VERSION}/llvm-project-${LLVM_VERSION}.src.tar.xz" "${LLVM_SHA256}" --strip-components=1 \
                "llvm-project-${LLVM_VERSION}.src/cmake" \
                "llvm-project-${LLVM_VERSION}.src/third-party" \
                "llvm-project-${LLVM_VERSION}.src/libunwind/include" \
                "llvm-project-${LLVM_VERSION}.src/llvm" \
                "llvm-project-${LLVM_VERSION}.src/lld"
FROM base_image AS zlib_download
ARG ZLIB_VERSION=1.3.1
ARG ZLIB_SHA256=9a93b2b7dfdac77ceba5a558a580e74667dd6fede4585b91eefb60f03b72df23
WORKDIR /downloads/zlib
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh ZLIB \
        "https://github.com/madler/zlib/releases/download/v${ZLIB_VERSION}/zlib-${ZLIB_VERSION}.tar.gz" "${ZLIB_SHA256}" --strip-components=1
FROM base_image AS zstd_download
ARG ZSTD_VERSION=1.5.6
ARG ZSTD_SHA256=8c29e06cf42aacc1eafc4077ae2ec6c6fcb96a626157e0593d5e82a34fd403c1
WORKDIR /downloads/zstd
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh ZSTD \
        "https://github.com/facebook/zstd/releases/download/v${ZSTD_VERSION}/zstd-${ZSTD_VERSION}.tar.gz" "${ZSTD_SHA256}" --strip-components=1
FROM base_image AS patchelf_download
ARG PATCHELF_VERSION=0.18.0
ARG PATCHELF_X86_64_SHA256=ce84f2447fb7a8679e58bc54a20dc2b01b37b5802e12c57eece772a6f14bf3f0
ARG PATCHELF_AARCH64_SHA256=ae13e2effe077e829be759182396b931d8f85cfb9cfe9d49385516ea367ef7b2
WORKDIR /downloads/patchelf
# patchelf runs on the build machine (not on HOST_ARCH), and it can edit ELF files of any
# architecture, so it must match the machine performing the build.
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh \
        case "$(uname -m)" in \
            x86_64) name=PATCHELF_X86_64; checksum="${PATCHELF_X86_64_SHA256}" ;; \
            aarch64) name=PATCHELF_AARCH64; checksum="${PATCHELF_AARCH64_SHA256}" ;; \
            *) >&2 echo "Unsupported build architecture $(uname -m)"; exit 1 ;; \
        esac \
        && fetch.sh "${name}" "https://github.com/NixOS/patchelf/releases/download/${PATCHELF_VERSION}/patchelf-${PATCHELF_VERSION}-$(uname -m).tar.gz" "${checksum}" --strip-components=1

FROM base_image AS build_image

ARG BOOTSTRAP_GCC_VERSION=14.3.0
ARG BOOTSTRAP_RELEASE=22052026
ARG BOOTSTRAP_BASE_URL=https://github.com/f0rmiga/gcc-builds/releases/download
ARG BOOTSTRAP_AARCH64_SHA256=2f5ae3e8f8ece3c5aa4e37ef6798714f98d2ff31be8ffb4197ad618a102991b8
ARG BOOTSTRAP_ARMV7_SHA256=9f2189e44d0c5c6bb76aebd6bfb7c93794f1396f1d131dcada67cfcb5b77e25d
ARG BOOTSTRAP_X86_64_SHA256=367a39cd5ab3bfe6f8a50ed6dd6a0a29cae8f3258b2108e92daafa0edeaa7f28

WORKDIR /opt/gcc/aarch64
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh BOOTSTRAP_AARCH64 \
        "${BOOTSTRAP_BASE_URL}/${BOOTSTRAP_RELEASE}/gcc-toolchain-${BOOTSTRAP_GCC_VERSION}-aarch64.tar.xz" "${BOOTSTRAP_AARCH64_SHA256}"
WORKDIR /opt/gcc/armv7
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh BOOTSTRAP_ARMV7 \
        "${BOOTSTRAP_BASE_URL}/${BOOTSTRAP_RELEASE}/gcc-toolchain-${BOOTSTRAP_GCC_VERSION}-armv7.tar.xz" "${BOOTSTRAP_ARMV7_SHA256}"
WORKDIR /opt/gcc/armv7/bin
RUN --mount=source=create_symlinks.sh,target=/usr/bin/create_symlinks.sh create_symlinks.sh arm-linux-gnueabihf- arm-linux-
WORKDIR /opt/gcc/x86_64
RUN --mount=source=fetch.sh,target=/usr/bin/fetch.sh fetch.sh BOOTSTRAP_X86_64 \
        "${BOOTSTRAP_BASE_URL}/${BOOTSTRAP_RELEASE}/gcc-toolchain-${BOOTSTRAP_GCC_VERSION}-x86_64.tar.xz" "${BOOTSTRAP_X86_64_SHA256}"
WORKDIR /opt/gcc/x86_64/bin
RUN --mount=source=create_symlinks.sh,target=/usr/bin/create_symlinks.sh create_symlinks.sh "" x86_64-linux-
WORKDIR /

####################################################################################################
# Setup steps
####################################################################################################

ARG ARCH
ENV ARCH="${ARCH}"
RUN if [ -z "${ARCH}" ]; then >&2 echo "Missing ARCH argument"; exit 1; fi

ARG HOST_ARCH
ENV HOST_ARCH="${HOST_ARCH}"
RUN case "${HOST_ARCH}" in \
        x86_64|aarch64) ;; \
        *) >&2 echo "Unsupported HOST_ARCH '${HOST_ARCH}'. Supported: x86_64, aarch64"; exit 1 ;; \
    esac
RUN rm --force /lib/cpp \
        && if [ "${ARCH}" = "armv7" ]; then \
                ln --symbolic /opt/gcc/armv7/bin/arm-linux-gnueabihf-cpp /lib/cpp; \
        else \
                ln --symbolic "/opt/gcc/${ARCH}/bin/${ARCH}-linux-cpp" /lib/cpp; \
        fi

ENV PATH="/opt/gcc/x86_64/bin:/opt/gcc/${ARCH}/bin:${PATH}"

####################################################################################################
# Build steps
####################################################################################################

FROM build_image AS kernel
COPY --from=kernel_download /downloads/kernel /build/kernel
WORKDIR /build/kernel
RUN --mount=source=build_kernel.sh,target=/usr/bin/build_kernel.sh build_kernel.sh

FROM build_image AS glibc
COPY --from=kernel /var/install/kernel /var/install/kernel
COPY --from=glibc_download /downloads/glibc /build/glibc
WORKDIR /build/glibc/build
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh configure.sh \
        --enable-kernel=4.9 \
        --disable-werror \
        --prefix=/usr \
        --with-headers=/var/install/kernel/usr/include \
        --with-tls \
        libc_cv_slibdir=/lib \
        || (cat config.log && exit 1)
RUN make all --jobs $(nproc)
RUN make DESTDIR=/var/install/glibc install

# gcc_x86_64: always builds the x86_64-hosted cross-compiler at the requested GCC version,
# regardless of the top-level HOST_ARCH. For x86_64 builds this IS the final product.
# For aarch64 builds it is the same-version intermediate for the Canadian cross, ensuring
# libgcc/libstdc++ are compiled by a matching compiler rather than the bootstrap.
FROM build_image AS gcc_x86_64
COPY --from=gcc_download /downloads/gcc /build/gcc
WORKDIR /build/gcc/build
COPY --from=kernel /var/install/kernel /var/install/gcc/sysroot
COPY --from=glibc /var/install/glibc /var/install/gcc/sysroot
ENV HOST_ARCH=x86_64
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh IS_GCC_BUILD=1 configure.sh \
        --disable-bootstrap \
        --enable-default-pie \
        --enable-languages=c,c++,fortran,lto \
        --disable-multilib \
        --prefix=/var/install/gcc \
        --enable-libstdcxx-threads \
        --with-linker-hash-style=gnu \
        --with-build-sysroot=/var/install/gcc/sysroot \
        --with-sysroot=/RELOCATABLE_SYSROOT \
        || (cat config.log && exit 1)
RUN grep -rl '/RELOCATABLE_SYSROOT' . | xargs sed -i 's|/RELOCATABLE_SYSROOT|$(exec_prefix)/sysroot|g'
RUN make --jobs $(nproc) all-gcc
RUN make install-gcc
ENV PATH="/var/install/gcc/bin:${PATH}"
RUN make --jobs $(nproc)
RUN make install

FROM build_image AS binutils_base
COPY --from=binutils_download /downloads/binutils /build/binutils
WORKDIR /build/binutils/build
COPY --from=kernel /var/install/kernel /var/install/gcc/sysroot
COPY --from=glibc /var/install/glibc /var/install/gcc/sysroot

# binutils_x86_64: always x86_64-hosted. For x86_64 builds this is the final product; for
# aarch64 builds it provides the same-version cross assembler and linker consumed by the
# Canadian cross (gcc_aarch64).
FROM binutils_base AS binutils_x86_64
ENV HOST_ARCH=x86_64
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh IS_GCC_BUILD=1 configure.sh \
        --enable-64-bit-bfd \
        --enable-default-pie \
        --enable-gold \
        --enable-plugins \
        --disable-shared \
        --enable-static \
        --with-static-standard-libraries \
        --enable-threads \
        --prefix=/var/install/binutils \
        --with-build-sysroot=/var/install/gcc/sysroot \
        --with-lib-path=/var/install/glibc/usr/lib \
        || (cat config.log && exit 1)
RUN make --jobs $(nproc)
RUN make install

# gcc_aarch64: Canadian cross. Uses
# - gcc_x86_64 as the compiler and
# - binutils_x86_64 as the cross-assembler and linker
# to build a gcc that runs on aarch64.
FROM build_image AS gcc_aarch64
COPY --from=gcc_x86_64 /var/install/gcc /opt/gcc/same_version_cross
COPY --from=binutils_x86_64 /var/install/binutils /opt/gcc/same_version_cross
COPY --from=gcc_download /downloads/gcc /build/gcc
WORKDIR /build/gcc/build
COPY --from=kernel /var/install/kernel /var/install/gcc/sysroot
COPY --from=glibc /var/install/glibc /var/install/gcc/sysroot
# The same-version cross toolchain comes first in PATH so that the ${target}-prefixed
# binutils and any tool not explicitly pinned resolve to it instead of the bootstrap
# toolchain in /opt/gcc. The target compilers (*_FOR_TARGET) are pinned to absolute paths
# under /opt/gcc/same_version_cross by configure.sh, and the host-side compilers are
# unaffected: configure.sh exports those as absolute paths too.
ENV PATH="/opt/gcc/same_version_cross/bin:${PATH}"
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh \
    IS_GCC_BUILD=1 configure.sh \
        --disable-bootstrap \
        --enable-default-pie \
        --enable-languages=c,c++,fortran,lto \
        --disable-multilib \
        --prefix=/var/install/gcc \
        --enable-libstdcxx-threads \
        --with-linker-hash-style=gnu \
        --with-build-sysroot=/var/install/gcc/sysroot \
        --with-sysroot=/RELOCATABLE_SYSROOT \
        || (cat config.log && exit 1)
RUN grep -rl '/RELOCATABLE_SYSROOT' . | xargs sed -i 's|/RELOCATABLE_SYSROOT|$(exec_prefix)/sysroot|g'
RUN make --jobs $(nproc) all-gcc
RUN make install-gcc
RUN make --jobs $(nproc)
RUN make install


# binutils_aarch64: cross-compiled with the bootstrap toolchain so it runs on aarch64.
# Note that we need everything to be statically linked to support cross-compilation
# For instance:
#  - `--with-static-standard-libraries`, which should be turned on when we're building GCC: https://sourceware.org/legacy-ml/gdb-cvs/2019-08/msg00123.html
#  - `--disable-gprofng`, because it links against dynamic stdlibs regardless of the value of the flag above.
FROM binutils_base AS binutils_aarch64
ENV HOST_ARCH=aarch64
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh IS_GCC_BUILD=1 configure.sh \
        --enable-64-bit-bfd \
        --enable-default-pie \
        --enable-gold \
        --enable-plugins \
        --disable-shared \
        --enable-static \
        --with-static-standard-libraries \
        --enable-threads \
        --disable-gprofng \
        --prefix=/var/install/binutils \
        --with-build-sysroot=/var/install/gcc/sysroot \
        --with-lib-path=/var/install/glibc/usr/lib \
        || (cat config.log && exit 1)
RUN make --jobs $(nproc)
RUN make install

# Pick the x86_64 or aarch64 variants for gcc and binutils based on HOST_ARCH.
# The interpolation below is resolved from the global ARG declared at the top of this file.
FROM gcc_${HOST_ARCH} AS gcc

FROM binutils_${HOST_ARCH} AS binutils

FROM build_image AS lld
COPY --from=llvm_download /downloads/llvm /build/llvm
RUN --mount=source=apt-install.sh,target=/usr/bin/apt-install.sh apt-install.sh \
        cmake=3.22.1-1ubuntu1.22.04.2 \
        ninja-build=1.10.1-1
COPY --from=zlib_download /downloads/zlib /build/zlib
WORKDIR /build/zlib
RUN CC=/opt/gcc/${HOST_ARCH}/bin/${HOST_ARCH}-linux-gcc ./configure --static --prefix=/var/install/zlib \
        && make --jobs $(nproc) \
        && make install
COPY --from=zstd_download /downloads/zstd /build/zstd
WORKDIR /build/zstd/lib
RUN make --jobs $(nproc) \
        CC=/opt/gcc/${HOST_ARCH}/bin/${HOST_ARCH}-linux-gcc \
        PREFIX=/var/install/zstd \
        install-static install-includes
WORKDIR /build/llvm/build
RUN case "${ARCH}" in \
                x86_64) llvm_target=X86 ;; \
                armv7) llvm_target=ARM ;; \
                aarch64) llvm_target=AArch64 ;; \
                *) >&2 echo "Unsupported ARCH '${ARCH}' for LLVM_TARGETS_TO_BUILD"; exit 1 ;; \
        esac \
        && cmake -G Ninja \
        -S /build/llvm/llvm \
        -B . \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX=/var/install/lld \
        -DCMAKE_C_COMPILER=/opt/gcc/${HOST_ARCH}/bin/${HOST_ARCH}-linux-gcc \
        -DCMAKE_CXX_COMPILER=/opt/gcc/${HOST_ARCH}/bin/${HOST_ARCH}-linux-g++ \
        -DCMAKE_SYSTEM_NAME=Linux \
        -DCMAKE_SYSTEM_PROCESSOR=${HOST_ARCH} \
        -DLLVM_ENABLE_PROJECTS=lld \
        -DLLVM_TARGETS_TO_BUILD="${llvm_target}" \
        -DLLVM_INCLUDE_TESTS=OFF \
        -DLLVM_INCLUDE_EXAMPLES=OFF \
        -DLLVM_INCLUDE_BENCHMARKS=OFF \
        -DLLVM_ENABLE_ZLIB=FORCE_ON \
        -DZLIB_INCLUDE_DIR=/var/install/zlib/include \
        -DZLIB_LIBRARY=/var/install/zlib/lib/libz.a \
        -DLLVM_ENABLE_ZSTD=FORCE_ON \
        -DLLVM_USE_STATIC_ZSTD=ON \
        -Dzstd_INCLUDE_DIR=/var/install/zstd/include \
        -Dzstd_LIBRARY=/var/install/zstd/lib/libzstd.a \
        -DLLVM_ENABLE_LIBXML2=OFF \
        -DLLVM_ENABLE_TERMINFO=OFF \
        -DLLVM_STATIC_LINK_CXX_STDLIB=ON \
        -DCMAKE_EXE_LINKER_FLAGS="-static-libgcc -static-libstdc++" \
        -DCMAKE_SYSROOT=/opt/gcc/${HOST_ARCH}/sysroot \
        -DCMAKE_FIND_ROOT_PATH="/opt/gcc/${HOST_ARCH}/" \
        -DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER \
        -DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY \
        -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY \
        -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ONLY
RUN ninja lld
RUN ninja install-lld

####################################################################################################
# Extra libs
####################################################################################################

FROM build_image AS libX11
# Use the always-x86_64-hosted gcc here: this stage produces target-side sysroot libraries,
# so its output must not vary with HOST_ARCH — and with HOST_ARCH=aarch64 the selected `gcc`
# stage binaries could not execute on the x86_64 build machine anyway.
COPY --from=gcc_x86_64 /var/install/gcc /var/install/gcc
ENV PATH="/var/install/gcc/bin:${PATH}"

# Provides an up-to-date config.sub/config.guess that recognizes aarch64. The
# X11R7.7 (2012) sources built below ship versions too old to know about it,
# so each package overlays these from /usr/share/misc before configuring.
RUN --mount=source=apt-install.sh,target=/usr/bin/apt-install.sh apt-install.sh \
        autotools-dev=20220109.1

WORKDIR /build/util-macros/build
COPY --from=util-macros_download /downloads/util-macros /build/util-macros
RUN cp /usr/share/misc/config.sub /usr/share/misc/config.guess /build/util-macros/
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh configure.sh \
        || (cat config.log && exit 1)
RUN make --jobs $(nproc)
RUN make install
RUN make DESTDIR=/var/install/libX11 install

WORKDIR /build/xproto/build
COPY --from=xproto_download /downloads/xproto /build/xproto
RUN cp /usr/share/misc/config.sub /usr/share/misc/config.guess /build/xproto/
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh configure.sh \
        || (cat config.log && exit 1)
RUN make --jobs $(nproc)
RUN make install
RUN make DESTDIR=/var/install/libX11 install

WORKDIR /build/xextproto/build
COPY --from=xextproto_download /downloads/xextproto /build/xextproto
RUN cp /usr/share/misc/config.sub /usr/share/misc/config.guess /build/xextproto/
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh configure.sh \
        || (cat config.log && exit 1)
RUN make --jobs $(nproc)
RUN make install
RUN make DESTDIR=/var/install/libX11 install

WORKDIR /build/kbproto/build
COPY --from=kbproto_download /downloads/kbproto /build/kbproto
RUN cp /usr/share/misc/config.sub /usr/share/misc/config.guess /build/kbproto/
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh configure.sh \
        || (cat config.log && exit 1)
RUN make --jobs $(nproc)
RUN make install
RUN make DESTDIR=/var/install/libX11 install

WORKDIR /build/inputproto/build
COPY --from=inputproto_download /downloads/inputproto /build/inputproto
RUN cp /usr/share/misc/config.sub /usr/share/misc/config.guess /build/inputproto/
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh configure.sh \
        || (cat config.log && exit 1)
RUN make --jobs $(nproc)
RUN make install
RUN make DESTDIR=/var/install/libX11 install

WORKDIR /build/xcb-proto/build
COPY --from=xcb-proto_download /downloads/xcb-proto /build/xcb-proto
RUN cp /usr/share/misc/config.sub /usr/share/misc/config.guess /build/xcb-proto/
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh configure.sh \
        || (cat config.log && exit 1)
RUN make --jobs $(nproc)
RUN make install
RUN make DESTDIR=/var/install/libX11 install

WORKDIR /build/libXau/build
COPY --from=libXau_download /downloads/libXau /build/libXau
RUN cp /usr/share/misc/config.sub /usr/share/misc/config.guess /build/libXau/
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh configure.sh \
        || (cat config.log && exit 1)
RUN make --jobs $(nproc)
RUN make install
RUN make DESTDIR=/var/install/libX11 install

WORKDIR /build/xtrans/build
COPY --from=xtrans_download /downloads/xtrans /build/xtrans
RUN cp /usr/share/misc/config.sub /usr/share/misc/config.guess /build/xtrans/
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh configure.sh \
        || (cat config.log && exit 1)
RUN make --jobs $(nproc)
RUN make install
RUN make DESTDIR=/var/install/libX11 install

WORKDIR /build/libpthread-stubs/build
COPY --from=libpthread-stubs_download /downloads/libpthread-stubs /build/libpthread-stubs
RUN cp /usr/share/misc/config.sub /usr/share/misc/config.guess /build/libpthread-stubs/
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh configure.sh \
        || (cat config.log && exit 1)
RUN make --jobs $(nproc)
RUN make install
RUN make DESTDIR=/var/install/libX11 install

WORKDIR /build/libxcb/build
COPY --from=libxcb_download /downloads/libxcb /build/libxcb
RUN cp /usr/share/misc/config.sub /usr/share/misc/config.guess /build/libxcb/
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh configure.sh \
        || (cat config.log && exit 1)
RUN make --jobs $(nproc)
RUN make install
RUN make DESTDIR=/var/install/libX11 install

WORKDIR /build/libX11/build
COPY --from=libX11_download /downloads/libX11 /build/libX11
RUN cp /usr/share/misc/config.sub /usr/share/misc/config.guess /build/libX11/
RUN --mount=source=configure.sh,target=/usr/bin/configure.sh configure.sh \
        || (cat config.log && exit 1)
RUN make --jobs $(nproc)
RUN make install
RUN make DESTDIR=/var/install/libX11 install

# Rename /var/install/libX11/usr/local to /var/install/libX11/usr, i.e. remove the "local" segment.
# We do this instead of setting the prefix to /usr to make the whole dependency resolution of the
# libX11 build simpler. We do not want to have /usr/local in the include and lib paths, as it is not
# part of the default include and lib paths of GCC.
RUN mv /var/install/libX11/usr/local /var/install/libX11/usr.tmp
RUN rm --recursive /var/install/libX11/usr
RUN mv /var/install/libX11/usr.tmp /var/install/libX11/usr

####################################################################################################
# Assemble final toolchain
####################################################################################################

FROM build_image AS toolchain

COPY --from=gcc /var/install/gcc /var/install/gcc
COPY --from=binutils /var/install/binutils /var/install/binutils
COPY --from=lld /var/install/lld /var/install/lld
COPY --from=libX11 /var/install/libX11 /var/install/libX11
RUN mkdir --parents /var/builds/toolchain \
        && rsync --archive /var/install/gcc/ /var/builds/toolchain/ \
        && rsync --archive /var/install/binutils/* /var/builds/toolchain/ \
        && rsync --archive /var/install/lld/* /var/builds/toolchain/ \
        && rsync --archive /var/install/libX11/* /var/builds/toolchain/sysroot/
RUN --mount=source=dedup,target=/usr/bin/dedup dedup /var/builds/toolchain

# We patch the shared libraries to set the rpath to $ORIGIN, so that during runtime the
# libraries are found in the same directory as the executable.
# Only real ELF files are patched: '*.so*' also matches linker scripts (e.g. glibc's libc.so)
# and symlinks. Failures are fatal, unlike `find -exec ... \;` which swallows them.
COPY --from=patchelf_download /downloads/patchelf /var/install/patchelf
RUN set -o errexit -o nounset -o pipefail \
        && while IFS= read -r -d '' elf; do \
                if file --brief "${elf}" | grep --quiet '^ELF'; then \
                        /var/install/patchelf/bin/patchelf --set-rpath '$ORIGIN/' "${elf}"; \
                fi; \
        done < <(find /var/builds/toolchain -name '*.so*' -type f -print0)

# Strip with the binutils matching HOST_ARCH: the shipped binaries are HOST_ARCH ELF files,
# which the build machine's own strip cannot process when HOST_ARCH differs from it.
RUN set -o errexit -o nounset -o pipefail \
        && strip_tool="/opt/gcc/${HOST_ARCH}/bin/${HOST_ARCH}-linux-strip" \
        && while IFS= read -r -d '' elf; do \
                if file --brief "${elf}" | grep --quiet '^ELF'; then \
                        "${strip_tool}" \
                            --strip-all \
                            --remove-section=.comment \
                            --remove-section=.note \
                            --remove-section=.eh_frame \
                            --remove-section=.eh_frame_hdr \
                            "${elf}"; \
                fi; \
        done < <(find /var/builds/toolchain/bin -type f -print0)
