#!/bin/bash
# Preview the site on this computer before pushing it.
#
#   Double-click this file (or run ./preview.command in a terminal).
#   Leave the window open: the site rebuilds whenever you save a change, just refresh the browser.
#   Close the window (or press Ctrl-C) to stop.
#
# It uses the same Jekyll version as GitHub Pages, downloaded once into _preview/
# (ignored by git, never published). Nothing is installed anywhere else on the Mac.

cd "$(dirname "$0")" || exit 1

PORT=4321
TOOL="_preview"
RUBY=/usr/bin/ruby; [ -x "$RUBY" ] || RUBY="$(command -v ruby)"
GEM=/usr/bin/gem;   [ -x "$GEM" ]  || GEM="$(command -v gem)"
GEMS="jekyll:3.10.0 liquid:4.0.4 kramdown:2.4.0 kramdown-parser-gfm:1.1.0 rouge:3.30.0 mercenary:0.3.6
      pathutil:0.16.2 forwardable-extended:2.6.0 safe_yaml:1.0.5 addressable:2.8.7 public_suffix:5.1.1
      colorator:1.1.0 i18n:1.14.7 concurrent-ruby:1.3.4 jekyll-sass-converter:1.5.2 sass:3.7.4 webrick:1.8.2"

if [ -z "$RUBY" ] || [ -z "$GEM" ]; then
  echo "Ruby was not found on this Mac, so the preview cannot run."
  exit 1
fi

if [ ! -f "$TOOL/.ready" ]; then
  echo "First run: downloading the preview tool (about 15 MB, one time only)..."
  for g in $GEMS; do
    "$GEM" install "${g%%:*}" -v "${g##*:}" --ignore-dependencies --no-document --install-dir "$TOOL" >/dev/null 2>&1 \
      || { echo "Could not download ${g%%:*}. Check your internet connection and try again."; exit 1; }
  done
  touch "$TOOL/.ready"
fi

LIBS="$PWD/$TOOL/gems/concurrent-ruby-1.3.4/lib/concurrent-ruby"
for d in "$PWD/$TOOL"/gems/*/lib; do LIBS="$LIBS:$d"; done
export RUBYLIB="$LIBS"

build() {
  "$RUBY" -W0 "$TOOL/gems/jekyll-3.10.0/exe/jekyll" build --quiet && sh _tools/mirror-pdfs.sh --preview _site/downloads
  local status=$?
  touch "$TOOL/.built"
  return $status
}

# On a freshly cloned repository, switch on the automatic copy of the papers' PDFs
# into downloads/ at each commit (see _tools/mirror-pdfs.sh).
if [ -d .git ] && [ "$(git config core.hooksPath 2>/dev/null)" != "_tools/hooks" ]; then
  git config core.hooksPath _tools/hooks && echo "Switched on the automatic copy of the papers into downloads/ at each commit."
fi

echo "Building the site..."
build || echo "The build reported a problem (see above). Fix the file and save: it will rebuild."

"$RUBY" -W0 -rwebrick -e '
  server = WEBrick::HTTPServer.new(Port: ARGV[0].to_i, BindAddress: "127.0.0.1", DocumentRoot: "_site",
                                   AccessLog: [], Logger: WEBrick::Log.new(File::NULL))
  trap("INT") { server.shutdown }
  trap("TERM") { server.shutdown }
  server.start' "$PORT" &
SERVER=$!
trap 'kill $SERVER 2>/dev/null' EXIT
trap 'exit 0' INT TERM

sleep 1
if ! kill -0 $SERVER 2>/dev/null; then
  echo "Port $PORT is busy: a preview is probably already running. Opening it."
  open "http://localhost:$PORT/"
  exit 0
fi

open "http://localhost:$PORT/"
echo
echo "Preview running at http://localhost:$PORT/   (keep this window open, Ctrl-C to stop)"
echo

while sleep 1; do
  changed="$(find . -newer "$TOOL/.built" -not -path "." -not -path "./_site*" -not -path "./$TOOL*" \
                    -not -path "./.git*" -not -name ".DS_Store" -print -quit 2>/dev/null)"
  if [ -n "$changed" ]; then
    echo "$(date +%H:%M:%S)  ${changed#./} changed, rebuilding..."
    if build; then echo "          done, refresh the browser"; else echo "          the build reported a problem (see above)"; fi
  fi
done
