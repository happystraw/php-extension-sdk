#!/usr/bin/env bash
set -euo pipefail

# Start one second before the upstream PHP 8.2.36 release.
cutoff=2026-11-21T01:59:36Z
requested=${1:-}
if [[ -n "$requested" && ! "$requested" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "Expected a PHP version in major.minor.patch format" >&2
    exit 2
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
gh api --paginate --slurp 'repos/php/php-src/releases?per_page=100' > "$work/upstream.json"
gh api --paginate --slurp "repos/$GITHUB_REPOSITORY/releases?per_page=100" > "$work/published.json"
jq -cn --arg cutoff "$cutoff" --arg requested "$requested" \
    --slurpfile upstream "$work/upstream.json" --slurpfile published "$work/published.json" '
    [$published[0][][] | select(.draft == false) | .tag_name] as $done
    | [$upstream[0][][]
       | select(.draft == false and .prerelease == false and .published_at > $cutoff)
       | .tag_name
       | select(test("^php-[0-9]+\\.[0-9]+\\.[0-9]+$"))
       | select(. as $tag | $done | index($tag) | not)
       | ltrimstr("php-")
       | select($requested == "" or . == $requested)]
    | unique
    | sort_by(split(".") | map(tonumber))
    | .[:32]
'
