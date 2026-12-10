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

name=$1
url=$2
expected=$3
shift 3

archive=$(mktemp)
trap 'rm -f "${archive}"' EXIT
curl --fail --location --retry 2 --silent --show-error --output "${archive}" "${url}"
actual=$(sha256sum "${archive}")
actual=${actual%% *}

case "${PINNED:-1}" in
    1)
        if [[ ! "${expected}" =~ ^[a-f0-9]{64}$ || "${actual}" != "${expected}" ]]; then
            >&2 echo "ERROR: SHA256 mismatch or missing checksum for ${name}: got ${actual}"
            exit 1
        fi
        ;;
    0) echo "PIN ${name}_SHA256=${actual}" ;;
    *) >&2 echo "ERROR: PINNED must be 0 or 1"; exit 1 ;;
esac

tar --extract --file "${archive}" "$@"
