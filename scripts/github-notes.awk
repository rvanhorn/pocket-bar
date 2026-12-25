FILENAME == "CHANGELOG.md" {
    if ($1 == ref) link = $2
    next
}

/^### Open Pocket Bar for the first time$/ {
    if (!link) {
        print "Missing changelog link for " ref > "/dev/stderr"
        exit 1
    }
    if (link ~ /\/compare\//)
        printf "\n[View all changes](%s)\n", link
    printf "\n<details>\n<summary>%s</summary>\n", substr($0, 5)
    active = 1
    next
}

active && /^#/ { exit }
active {
    print
    if (index($0, "Open Anyway")) found = 1
}

END {
    if (!found) exit 1
    print "</details>"
}
