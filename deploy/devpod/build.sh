#!/usr/bin/env bash
# Build IMAGE from DOCKERFILE with only the files git does not ignore as context.
#
# The repo root also holds the private, gitignored local/ (SSH keys). A
# .dockerignore keeps it out of the image, but Apple container archives the whole
# directory before applying it, and fails on the SSH sockets in there.
set -euo pipefail
unset CDPATH

image=${1:?image is required}
dockerfile=${2:?dockerfile is required}
engine=${DOCKER:-docker}
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(cd "$script_dir/../.." && pwd)

context=$(mktemp -d)
trap 'rm -rf "$context"' EXIT

cd "$repo_root"
# Skip files deleted from the working tree but still in the index.
git ls-files -z --cached --others --exclude-standard \
  | while IFS= read -r -d '' file; do
    if [[ -e $file || -L $file ]]; then printf '%s\0' "$file"; fi
  done \
  | rsync -a --from0 --files-from=- ./ "$context/"

"$engine" build -t "$image" -f "$script_dir/$dockerfile" "$context"
