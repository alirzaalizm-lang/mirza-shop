#!/usr/bin/env bash
# Prints the jobs and annotations (analyze/test/build output) of the latest CI run.
set -e
REPO=alirzaalizm-lang/mirza-shop
RUN=${1:-$(gh run list --repo $REPO --branch "$(git rev-parse --abbrev-ref HEAD)" --workflow build.yml --limit 1 --json databaseId -q '.[0].databaseId')}
gh run view "$RUN" --repo $REPO --json status,conclusion,headSha -q '"run '"$RUN"' \(.status) \(.conclusion) \(.headSha[0:7])"'
for job in $(gh run view "$RUN" --repo $REPO --json jobs -q '.jobs[] | "\(.databaseId)|\(.name|gsub(" ";"_"))|\(.status)|\(.conclusion)"'); do
  IFS='|' read -r id name st co <<< "$job"
  echo "== $name: $st $co"
  gh api "repos/$REPO/check-runs/$id/annotations" -q '.[] | "[\(.annotation_level)] \(.title): \(.message)"' 2>/dev/null | head -c ${MAX:-12000}
  echo
done
