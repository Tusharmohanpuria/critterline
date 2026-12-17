#!/usr/bin/env bash
# the installer in an empty home folder: every kind of settings.json, twice in a row, then the status line and pet from there
cd "$(dirname "$0")/.." || exit 1; R=$PWD; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; export HOME=$T/home; bad=0
no() { ((bad++)); echo "BAD $*"; }
j() { tr -d ' \r\n' < "$HOME/.claude/settings.json"; }
for s in none empty '{}' '{"model":"opus"}' '{"statusLine":{"type":"command","command":"other.sh"},"model":"opus"}'; do
  rm -rf "$HOME"; mkdir -p "$HOME/.claude"
  case $s in none) ;; empty) : > "$HOME/.claude/settings.json" ;; *) echo "$s" > "$HOME/.claude/settings.json" ;; esac
  bash "$R/install.sh" > "$T/out" 2>&1 || { no "settings $s: rc $?"; cat "$T/out"; }
  if command -v jq > /dev/null || [[ $s != *other.sh* ]]; then [[ $(j) == *'"statusLine":{"type":"command","command":"'*'~/.claude/statusline.sh"}'* ]] || no "settings $s: $(j)"
  else grep -q 'One step left: in ' "$T/out" || no "settings $s: no advice"; fi
  [[ $s != *model* ]] || [[ $(j) == *'"model":"opus"'* ]] || no "settings $s: lost the other setting"
  ! command -v jq > /dev/null || jq -e . "$HOME/.claude/settings.json" > /dev/null || no "settings $s: not JSON any more"
done
echo panda > "$HOME/.claude/statusline-pets/current"; a=$(j); bash "$R/install.sh" > "$T/out" 2>&1 || no "second run: rc $?"
[ "$a" = "$(j)" ] || no "the second run changed the settings"; [ "$("$HOME/bin/pet" back)" = "Pet: cat" ] || no "an update lost the chosen pet"
[ "$("$HOME/bin/pet" capybara)" = "Pet: capybara" ] || no "pet capybara"
# pictures in tested terminals by default, and an update keeps the choice made with pet (on Windows only blocks)
p=$HOME/.claude/statusline-pets
[ "$(cat "$p/pictures")" = tested ] || no "pictures are not set to tested"
"$HOME/bin/pet" blocks > /dev/null; bash "$R/install.sh" > "$T/out" 2>&1; [ ! -f "$p/pictures" ] || no "an update turned the pictures on again"
"$HOME/bin/pet" pictures > /dev/null; bash "$R/install.sh" > "$T/out" 2>&1; w=; [[ $OSTYPE != msys* ]] || w=tested
[ -f "$p/pictures" ] && [ "$(cat "$p/pictures")" = "$w" ] || no "an update after pet pictures: '$(cat "$p/pictures")'"
echo '{"session_id":"t","model":{"display_name":"Opus 5.5"},"context_window":{"context_window_size":200000,"total_input_tokens":0}}' | COLUMNS=112 bash "$HOME/.claude/statusline.sh" > "$T/line" 2>&1 || no "status line: rc $?"
[ "$(wc -l < "$T/line")" -eq 6 ] && grep -q 'Opus 5.5' "$T/line" || { no "status line"; cat "$T/line"; }
# through a pipe it never takes files from the folder it runs in
mkdir -p "$T/evil/pets" "$T/bin"; : > "$T/evil/pets/cat.txt"; echo 'echo evil' > "$T/evil/statusline.sh"; printf '#!/bin/sh\necho "$*" > "%s/curl"; exit 1\n' "$T" > "$T/bin/curl"; chmod +x "$T/bin/curl"
(cd "$T/evil" && PATH=$T/bin:$PATH bash < "$R/install.sh" > "$T/out" 2>&1); ! grep -q evil "$HOME/.claude/statusline.sh" || no "a pipe took files from the current folder"
grep -q codeload.github.com "$T/curl" 2> /dev/null || no "a pipe did not download"
echo "installer, bad $bad, $(bash --version | head -1 | cut -d' ' -f4), $(uname -s)"; exit $((bad > 0))
