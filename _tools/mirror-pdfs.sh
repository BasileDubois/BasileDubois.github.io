#!/bin/sh
# Keeps a copy of every paper's PDF in downloads/, so that a paper is always at
# basiledubois.com/downloads/<file name>, whichever section its folder is in.
#
# It runs by itself, there is no need to run it by hand:
#   - at every commit (git hook _tools/hooks/pre-commit): the copies in downloads/ are refreshed
#     and added to the commit;
#   - in preview.command: the previewed site gets the same copies, without touching your files.
#
# The paper's folder is the reference. One courtesy: if you replace the copy in downloads/ and
# leave the paper's folder alone, the new file is carried over to the folder instead of being lost.
#
#   usage: sh _tools/mirror-pdfs.sh --sync
#          sh _tools/mirror-pdfs.sh --preview <downloads folder of the built site>

set -eu
mode="${1:-}"
dest="${2:-}"
case "$mode" in
  --sync) ;;
  --preview) [ -n "$dest" ] || { echo "usage: mirror-pdfs.sh --preview <folder>" >&2; exit 2; } ;;
  *) echo "usage: mirror-pdfs.sh --sync | --preview <folder>" >&2; exit 2 ;;
esac
cd "$(dirname "$0")/.."

list="$(mktemp)"
plan="$(mktemp)"
trap 'rm -f "$list" "$plan"' EXIT
tab="$(printf '\t')"

# Git tells which of two differing copies changed since the last commit. Without it
# (the site folder is not a repository yet), the paper's folder simply wins.
git=no
if [ "$(git rev-parse --show-toplevel 2>/dev/null || true)" = "$(pwd -P)" ] \
   && git rev-parse -q --verify HEAD >/dev/null 2>&1; then
  git=yes
fi

sections="$(sed -n 's/^ *- *folder: *\([^ #]*\).*$/\1/p' _config.yml | tr -d "\"'")"

# Every PDF sitting directly in a paper folder.
printf '%s\n' "$sections" | while IFS= read -r section; do
  [ -n "$section" ] && [ -d "$section" ] || continue
  find "$section" -mindepth 2 -maxdepth 2 -type f -iname '*.pdf'
done | LC_ALL=C sort > "$list"

# Two papers cannot share a file name: they would land on the same address.
dups="$(sed 's|.*/||' "$list" | tr '[:upper:]' '[:lower:]' | LC_ALL=C sort | uniq -d)"
if [ -n "$dups" ]; then
  echo "ERROR: two papers use the same PDF file name. Rename one of them:" >&2
  printf '%s\n' "$dups" | while IFS= read -r name; do
    grep -i -F "/$name" "$list" | sed 's/^/         /' >&2
  done
  exit 1
fi

# Where the paper PDF called $1 was at the last commit (its folder may have moved since).
head_paper_path() {
  printf '%s\n' "$sections" | while IFS= read -r section; do
    [ -n "$section" ] || continue
    git -c core.quotePath=false ls-tree -r --name-only HEAD -- "$section/" 2>/dev/null
  done | awk -F/ -v n="$1" 'NF == 3 && $3 == n { print; exit }'
}

# Sets $action for the paper PDF $1:
#   skip      not part of what is being committed
#   none      the copy in downloads/ is already identical
#   f2d       copy the paper's PDF to downloads/
#   d2f       the copy in downloads/ is the new one: carry it over to the paper's folder
#   conflict  the two differ and nothing says which is right
decide() {
  name="$(basename "$1")"
  copy="downloads/$name"
  # A PDF that git does not know yet (not added) is not being published: leave it alone for now.
  if [ "$mode" = --sync ] && [ "$git" = yes ] && ! git ls-files --error-unmatch -- "$1" >/dev/null 2>&1; then
    action=skip; return 0
  fi
  if [ ! -e "$copy" ]; then action=f2d; return 0; fi
  if cmp -s "$1" "$copy"; then action=none; return 0; fi
  if [ "$git" != yes ]; then action=f2d; return 0; fi
  copy_then="$(git rev-parse -q --verify "HEAD:$copy" 2>/dev/null || true)"
  paper_then=""
  was="$(head_paper_path "$name")"
  if [ -n "$was" ]; then paper_then="$(git rev-parse -q --verify "HEAD:$was" 2>/dev/null || true)"; fi
  if [ -n "$paper_then" ] && [ "$paper_then" = "$copy_then" ]; then
    # They were the same file at the last commit, so whichever changed since is the new draft.
    if [ "$(git hash-object "$1")" != "$paper_then" ]; then action=f2d; else action=d2f; fi
  else
    action=conflict
  fi
}

conflicts=0
while IFS= read -r pdf; do
  decide "$pdf"
  if [ "$action" = conflict ]; then
    conflicts=1
    echo "ERROR: downloads/$(basename "$pdf") and $pdf are different files, and nothing says which one is right." >&2
    echo "       Same paper: delete the one you do not want and commit again (the copy in downloads/ is recreated by itself)." >&2
    echo "       Two different documents: rename the PDF in the paper's folder." >&2
    action=f2d
  fi
  printf '%s\t%s\n' "$action" "$pdf" >> "$plan"
done < "$list"

# Nothing is touched if a commit cannot go through; the preview carries on with the papers' folders.
if [ "$conflicts" = 1 ] && [ "$mode" = --sync ]; then exit 1; fi

if [ "$mode" = --preview ]; then mkdir -p "$dest"; else mkdir -p downloads; fi
while IFS="$tab" read -r action pdf; do
  name="$(basename "$pdf")"
  copy="downloads/$name"
  case "$mode:$action" in
    --sync:skip) ;;
    --sync:f2d)
      cp "$pdf" "$copy"
      [ "$git" = yes ] && git add -- "$copy" ;;
    --sync:d2f)
      cp "$copy" "$pdf"
      [ "$git" = yes ] && git add -- "$pdf" "$copy"
      echo "note: $copy was newer than the paper's folder; copied it to $pdf" ;;
    --sync:none)
      [ "$git" = yes ] && git add -- "$copy" ;;
    --preview:d2f)
      cp "$copy" "$dest/$name" ;;
    --preview:*)
      cp "$pdf" "$dest/$name" ;;
  esac
done < "$plan"
exit 0
