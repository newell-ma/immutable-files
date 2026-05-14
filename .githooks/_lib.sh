#!/usr/bin/env bash
# Shared helpers for immutable-file enforcement hooks.

MARKER="${IMMUTABLE_MARKER:-@immutable}"
# How many lines from the top of the file to scan for the marker.
# Lets a shebang or copyright banner precede the marker without breaking it.
MARKER_SCAN_LINES="${IMMUTABLE_SCAN_LINES:-5}"

red()    { printf '\033[31m%s\033[0m\n' "$*" >&2; }
yellow() { printf '\033[33m%s\033[0m\n' "$*" >&2; }
bold()   { printf '\033[1m%s\033[0m\n' "$*" >&2; }

# blob_has_marker <git-revision>:<path>
# Returns 0 if the blob exists AND the marker appears at the start of a
# native-comment line within the first $MARKER_SCAN_LINES lines, else 1.
#
# Accepts: `--`, `//`, `#`, `<!--`, `/*` followed by whitespace then the
# marker, with a word-boundary after it (whitespace, EOL, or punctuation).
# This avoids false positives from prose mentions like
#     # This module manages @immutable files
# or markdown documentation that references the marker by name.
blob_has_marker() {
    local ref_path="$1"
    local pattern="^[[:space:]]*(--|//|#|<!--|/\\*)[[:space:]]+${MARKER}([[:space:]]|\$|[[:punct:]])"
    git show "$ref_path" 2>/dev/null \
        | head -n "$MARKER_SCAN_LINES" \
        | grep -Eq "$pattern"
}

# print_violation_header — one-time banner before listing offending files
print_violation_header() {
    red   "Commit blocked: immutable file(s) modified."
    yellow "Files marked with the literal text \"$MARKER\" (in a native comment) cannot be modified, renamed, or deleted."
    yellow "If this change is intentional, remove the marker in a SEPARATE prior commit (and expect review)."
    echo  "" >&2
}
