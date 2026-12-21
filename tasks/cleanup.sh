#!/bin/bash
set -o errexit
set -o nounset
set -o pipefail

answers_file="$(realpath --canonicalize-existing --relative-to='.' -- "$1")"
marker="$(rg --fixed-strings --max-count=1 --no-config -- '@generated' "$answers_file")"
template="$(realpath --canonicalize-existing -- "$(dirname -- "$0")/../template")"

globs=(
  '--glob=!.git/'
  '--glob=!/template/'
)
while IFS= read -r -d '' path; do
  path="${path%'/.git'}"
  path="${path%'/.git/HEAD'}"
  path="${path%"/$answers_file"}"
  path="$(realpath --canonicalize-existing --relative-to='.' -- "$path")"
  globs+=("--glob=!/$path/")
done < <(
  rg \
    --glob='*/**/.git' \
    --glob='*/**/.git/HEAD' \
    --glob="*/**/$answers_file" \
    --hidden --null --no-config --files
)

while IFS= read -r -d '' file && IFS=: read -r line _; do
  if [[ $file -ef $answers_file ||
    -f "$template/$file" ||
    -f "$template/$file.jinja" ]]; then
    continue
  fi
  if ((line > 5)); then continue; fi
  rm --verbose -- "$file"
done < <(
  rg --fixed-strings --line-regexp --max-count=1 "${globs[@]}" --hidden --line-number --null --no-config -- "$marker" .
)
