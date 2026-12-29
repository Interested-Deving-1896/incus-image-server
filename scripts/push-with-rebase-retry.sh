#!/usr/bin/env bash
# Push the generated documentation commit, rebasing on concurrent main updates.
set -Eeuo pipefail

REMOTE="${1:-origin}"
BRANCH="${2:-main}"
MAX_ATTEMPTS="${MAX_PUSH_ATTEMPTS:-3}"

if ! [[ "${MAX_ATTEMPTS}" =~ ^[1-9][0-9]*$ ]]; then
  echo "MAX_PUSH_ATTEMPTS must be a positive integer" >&2
  exit 2
fi

for ((attempt=1; attempt<=MAX_ATTEMPTS; attempt++)); do
  if git push "${REMOTE}" "HEAD:refs/heads/${BRANCH}"; then
    echo "Push succeeded on attempt ${attempt}."
    exit 0
  fi

  if (( attempt == MAX_ATTEMPTS )); then
    break
  fi

  echo "Push attempt ${attempt} failed; fetching and rebasing on ${REMOTE}/${BRANCH}." >&2
  git fetch "${REMOTE}" "${BRANCH}"
  git rebase FETCH_HEAD
done

echo "Unable to push after ${MAX_ATTEMPTS} attempts." >&2
exit 1
