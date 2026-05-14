#!/usr/bin/env bash
# Shared helpers for immutable-file enforcement hooks.

MARKER="${IMMUTABLE_MARKER:-@immutable}"

red()    { printf '\033[31m%s\033[0m\n' "$*" >&2; }
yellow() { printf '\033[33m%s\033[0m\n' "$*" >&2; }
bold()   { printf '\033[1m%s\033[0m\n' "$*" >&2; }

# blob_has_marker <git-revision>:<path>
# Returns 0 if the blob exists AND contains the immutability marker, else 1.
blob_has_marker() {
    local ref_path="$1"
    git show "$ref_path" 2>/dev/null | grep -Fq "$MARKER"
}

# print_violation_header — one-time banner before listing offending files
print_violation_header() {
    red   "Commit blocked: immutable file(s) modified."
    yellow "Files marked with the literal text \"$MARKER\" (in a native comment) cannot be modified, renamed, or deleted."
    yellow "If this change is intentional, remove the marker in a SEPARATE prior commit (and expect review)."
    echo  "" >&2
}
