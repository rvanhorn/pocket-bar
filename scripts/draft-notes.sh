#!/bin/bash
set -eo pipefail

base=$(git tag --merged HEAD --sort=-version:refname |
    awk '/^v[0-9]+\.[0-9]+\.[0-9]+$/ && !found { print; found = 1 }')
if [[ -z "$base" ]]; then
    echo "No release tag found. Fetch tags and history before drafting notes." >&2
    exit 1
fi

echo "Drafting from $base to HEAD." >&2
git log --reverse --format='%h %s' "$base..HEAD" -- | awk '
    {
        subject = $0
        sub(/^[^ ]+ /, "", subject)
        if (!match(subject, /^(feat|fix|perf)(\([^)]+\))?!?: +/)) {
            if (!review++) print "Other commits to review" > "/dev/stderr"
            print $0 > "/dev/stderr"
            next
        }
        prefix = substr(subject, 1, RLENGTH)
        subject = substr(subject, RLENGTH + 1)
        group = prefix ~ /^feat/ ? "Added" : (prefix ~ /^fix/ ? "Fixed" : "Changed")
        if (prefix ~ /!: +$/) subject = "**Breaking change** " subject
        items[group] = items[group] "- " subject "\n"
    }
    END {
        count = split("Added Changed Fixed", groups)
        for (i = 1; i <= count; i++) {
            group = groups[i]
            if (items[group]) {
                printf "%s### %s\n\n%s", separator, group, items[group]
                separator = "\n"
            }
        }
        if (!NR) print "No commits since the last release." > "/dev/stderr"
    }'
