#!/bin/bash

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

set -o errexit -o nounset -o pipefail

packages=()
for package in "$@"; do
    case "${PINNED:-1}" in
        1)
            if [[ "${package}" != *=* || -z "${package#*=}" ]]; then
                >&2 echo "ERROR: missing apt version for ${package}"
                exit 1
            fi
            packages+=("${package}")
            ;;
        0) packages+=("${package%%=*}") ;;
        *) >&2 echo "ERROR: PINNED must be 0 or 1"; exit 1 ;;
    esac
done

apt-get update
DEBIAN_FRONTEND=noninteractive TZ=Etc/UTC apt-get install --yes "${packages[@]}"
if [[ "${PINNED:-1}" == 0 ]]; then
    for package in "${packages[@]}"; do
        dpkg-query -W -f='PIN apt ${Package}=${Version}\n' "${package}"
    done
fi
apt-get clean
rm -rf /var/lib/apt/lists/*
