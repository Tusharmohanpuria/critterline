#!/usr/bin/env bash
# the installer in an empty home folder: every kind of settings.json, twice in a row, then the status line and pet from there
cd "$(dirname "$0")/.." || exit 1; R=$PWD; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; export HOME=$T/home; unset XDG_CONFIG_HOME; bad=0; if command -v cygpath > /dev/null; then export APPDATA=$(cygpath -w "$T/home/app")
  # on somebody's own computer the fonts and the settings of Windows Terminal there stay as they are; only the test machines, which are thrown away, use the real places
  if [ -z "$CI" ]; then mkdir -p "$T/local"; export LOCALAPPDATA=$(cygpath -w "$T/local") PET_TEST_KEY="critterline-test-$$"; trap 'powershell.exe -NoProfile -Command "Remove-Item HKCU:\\Software\\critterline-test-$$ -Recurse -ErrorAction SilentlyContinue"; rm -rf "$T"' EXIT; fi; fi
no() { ((bad++)); echo "BAD $*"; }
j() { tr -d ' \r\n' < "$HOME/.claude/settings.json"; }
# a stand-in for claude, which writes down what it is asked
mkdir -p "$T/cl"; printf '#!/bin/sh\necho "$*" >> "%s/claude"; [ "$2" != list ] || cat "%s/plugins" 2> /dev/null; [ ! -f "%s/fail" ]\n' "$T" "$T" "$T" > "$T/cl/claude"; chmod +x "$T/cl/claude"; PATH=$T/cl:$PATH
mkdir -p "$T/nojq"; printf '#!/bin/sh\nexit 1\n' > "$T/nojq/jq"; chmod +x "$T/nojq/jq"; P0=$PATH
for how in jq nojq; do [ $how = jq ] || PATH=$T/nojq:$P0      # nojq: a computer without a working jq
for s in none empty '{}' '{"model":"opus"}' '{"statusLine":null,"model":"opus","z":"other.sh"}' '{"statusLine":{"type":"command","command":"other.sh"},"model":"opus"}' '{"a":{"b":1},"statusLine":{"type":"command","command":"echo \"${x}\" } other.sh","padding":0},"model":"opus"}'; do
  rm -rf "$HOME"; mkdir -p "$HOME/.claude"
  case $s in none) ;; empty) : > "$HOME/.claude/settings.json" ;; *) echo "$s" > "$HOME/.claude/settings.json" ;; esac
  bash "$R/install.sh" > "$T/out" 2>&1 || { no "settings $s: rc $?"; cat "$T/out"; }
  if { [ $how = jq ] && command -v jq > /dev/null; } || [[ $s != *null* ]]; then [[ $(j) == *'"statusLine":{"type":"command","command":"'*'~/.claude/statusline.sh"}'* ]] || no "settings $s: $(j)"
  else grep -q 'One step left: in ' "$T/out" || no "settings $s: no advice"; fi
  [[ $s != *model* ]] || [[ $(j) == *'"model":"opus"'* ]] || no "settings $s: lost the other setting"
  [[ $s != *padding* ]] || [[ $(j) == '{"a":{"b":1},"statusLine":{"type":"command","command":"'*'"},"model":"opus"}' ]] || no "$how, settings $s: $(j)"
  PATH=$P0; ! command -v jq > /dev/null || jq -e . "$HOME/.claude/settings.json" > /dev/null || no "settings $s: not JSON any more"
  [ $how = jq ] || PATH=$T/nojq:$P0
done; done; PATH=$P0
# Windows Terminal: the fonts of the pets get into its settings, whatever is there already
if command -v powershell.exe > /dev/null && command -v cygpath > /dev/null; then
  { echo '$list = "StatusPet4 Cat", "StatusPet4 Panda"; $env:PET_BACKUP = $env:TB'; sed -n '/^if (\$env:PET_OK -and (Test-Path \$wt))/,/^foreach/p' "$R/install.sh" | sed '$d'; } > "$T/wt"; n=0; f='"face":"CascadiaMono,StatusPet4Cat,StatusPet4Panda"'
  while IFS='|' read -r from want; do ((n++)); printf '%s' "$from" > "$T/wt.json"
    for i in 1 2; do { echo '$wt = $env:TW'; cat "$T/wt"; } > "$T/wt.ps1"; PET_OK=1 TB=$(cygpath -w "$T") TW=$(cygpath -w "$T/wt.json") powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$T/wt.ps1")" > "$T/out" 2>&1 || no "Windows Terminal $n: rc $?"; done
    [ "$(tr -d ' \r\n' < "$T/wt.json")" = "${want//FACE/$f}" ] || { no "Windows Terminal $n: $(cat "$T/wt.json")"; cat "$T/out"; }
  done <<'END'
{"profiles":{"defaults":{},"list":[{"a":{"b":1}}]}}|{"profiles":{"defaults":{"font":{FACE}},"list":[{"a":{"b":1}}]}}
{"profiles":{"defaults": { "x": "a}b", "y": 0.5 },"list":[]}}|{"profiles":{"defaults":{"font":{FACE},"x":"a}b","y":0.5},"list":[]}}
{"profiles":{"defaults":{"c":{"dark":"d"},"font":{"size":11}},"list":[]}}|{"profiles":{"defaults":{"c":{"dark":"d"},"font":{FACE,"size":11}},"list":[]}}
{"profiles":{"defaults":{"font":{}},"list":[{"font":{"face":"Hack"}}]}}|{"profiles":{"defaults":{"font":{FACE}},"list":[{"font":{"face":"Hack,StatusPet4Cat,StatusPet4Panda"}}]}}
{"profiles":{"defaults":{"font":{"face":"Hack"}}}}|{"profiles":{"defaults":{"font":{"face":"Hack,StatusPet4Cat,StatusPet4Panda"}}}}
{"profiles":{"defaults":{"font":{"face":"a\"b"}}}}|{"profiles":{"defaults":{"font":{"face":"a\"b,StatusPet4Cat,StatusPet4Panda"}}}}
{"profiles":{"defaults":{"font":{"face":"Hack, StatusPet3 Cat, StatusPet3 Redpanda"}}}}|{"profiles":{"defaults":{"font":{"face":"Hack,StatusPet4Cat,StatusPet4Panda"}}}}
{"profiles":{"defaults":{"fontFace":"Hack"}}}|{"profiles":{"defaults":{"fontFace":"Hack"}}}
END
  # while a font is missing, these settings wait, so that the list is complete
  echo '{"profiles":{"defaults":{}}}' > "$T/wt.json"; PET_OK= TB=$(cygpath -w "$T") TW=$(cygpath -w "$T/wt.json") powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$T/wt.ps1")" > "$T/out" 2>&1; [ "$(cat "$T/wt.json")" = '{"profiles":{"defaults":{}}}' ] || no "Windows Terminal without a font: $(cat "$T/wt.json")"
  # every font is registered; and when Windows refuses, the installer says so and the pet is a simple drawing
  n=$(powershell.exe -NoProfile -Command "@((Get-ItemProperty 'HKCU:\Software\\${PET_TEST_KEY:-Microsoft\Windows NT\CurrentVersion\Fonts}').PSObject.Properties | Where-Object { \$_.Name -like 'StatusPet4 *' -and (Test-Path \$_.Value) }).Count" | tr -d '\r')
  [ "$n" = 7 ] || no "fonts registered: $n"
  mkdir -p "$T/nops"; printf '#!/bin/sh\nexit 1\n' > "$T/nops/powershell.exe"; chmod +x "$T/nops/powershell.exe"; p=$HOME/.claude/statusline-pets
  ! PATH=$T/nops:$PATH bash "$R/install.sh" > "$T/out" 2>&1 && grep -q 'did not take the fonts' "$T/out" && ! grep -q '^Installed' "$T/out" && [ ! -f "$p/pictures" ] || { no "refused fonts"; cat "$T/out"; }
  bash "$R/install.sh" > "$T/out" 2>&1 && [ "$(cat "$p/pictures")" = tested ] || no "no pictures after the second try"
  # a font that a window holds open no longer stops an update: the new one comes under a name of its own, the registry names it, and the old file goes once the window lets go
  F=$(cygpath "$LOCALAPPDATA")/Microsoft/Windows/Fonts; K="HKCU:\\Software\\${PET_TEST_KEY:-Microsoft\Windows NT\CurrentVersion\Fonts}"
  reg() { cygpath "$(powershell.exe -NoProfile -Command "(Get-ItemProperty '$K').'StatusPet4 Cat (TrueType)'" | tr -d '\r')"; }      # the cat font that the registry names
  # on a test machine Windows loads the held font too, as it does on the computer of a user
  hold() { rm -f "$T/held" "$T/go"
    HELD=$(cygpath -w "$T/held") GO=$(cygpath -w "$T/go") FONT=$(cygpath -w "$1") powershell.exe -NoProfile -Command "\$ErrorActionPreference = 'Stop'; if (\$env:CI) { Add-Type -Namespace W -Name F -MemberDefinition '[DllImport(\"gdi32.dll\",CharSet=CharSet.Unicode)]public static extern int AddFontResourceW(string f);'; if ([W.F]::AddFontResourceW(\$env:FONT) -lt 1) { throw 'not loaded' } }; \$s = [IO.File]::Open(\$env:FONT, 'Open', 'Read', 'Read'); New-Item \$env:HELD | Out-Null; for (\$i = 0; \$i -lt 600 -and -not (Test-Path \$env:GO); \$i++) { Start-Sleep -Milliseconds 200 }; \$s.Close()" & 
    for i in {1..100}; do [ -f "$T/held" ] && return; sleep 0.2; done; no "the font is not held"; }
  # the next version, with another cat; held is the plain name of earlier versions, with older content, which the registry names
  mkdir -p "$T/v2"; cp -r "$R"/{install.sh,statusline.sh,pet,pets,fonts} "$T/v2/"; echo 2 >> "$T/v2/fonts/StatusPet4-cat.ttf"
  c=$(reg); o=$F/StatusPet4-cat.ttf; { cat "$R/fonts/StatusPet4-cat.ttf"; echo old; } > "$o"; powershell.exe -NoProfile -Command "Set-ItemProperty '$K' 'StatusPet4 Cat (TrueType)' '$(cygpath -w "$o")'"
  hold "$o"; ! cp "$R/fonts/StatusPet4-cat.ttf" "$o" 2> /dev/null || no "the font was not in use"
  bash "$T/v2/install.sh" > "$T/out" 2>&1 && grep -q '^Installed' "$T/out" && ! grep -q 'could not' "$T/out" && f=$(reg) && [[ $f == "$F"/StatusPet4-cat-????????.ttf && $f != "$c" ]] && cmp -s "$T/v2/fonts/StatusPet4-cat.ttf" "$f" && [ -f "$o" ] && [ ! -f "$c" ] || { no "a font in use"; cat "$T/out"; }
  # Windows had the old one loaded twice or more; now it has the new one, once
  if [ -n "$CI" ]; then n=$(FONT=$(cygpath -w "$f") powershell.exe -NoProfile -Command "Add-Type -Namespace W -Name F -MemberDefinition '[DllImport(\"gdi32.dll\",CharSet=CharSet.Unicode)]public static extern int AddFontResourceW(string f); [DllImport(\"gdi32.dll\",CharSet=CharSet.Unicode)]public static extern bool RemoveFontResourceW(string f);'; \$n = 0; while (\$n -lt 9 -and [W.F]::RemoveFontResourceW(\$env:FONT)) { \$n++ }; [void][W.F]::AddFontResourceW(\$env:FONT); \$n" | tr -d '\r'); [ "$n" = 1 ] || no "the new font is loaded $n times"; fi
  : > "$T/go"; wait; bash "$T/v2/install.sh" > "$T/out" 2>&1 && [ ! -f "$o" ] && [ "$(ls "$F"/StatusPet4-cat*.ttf)" = "$f" ] || { no "the old font after its window is closed"; ls "$F"; cat "$T/out"; }
  # a second change gets a name of its own, also while the one before is in use
  echo 3 >> "$T/v2/fonts/StatusPet4-cat.ttf"; o=$f; hold "$o"
  bash "$T/v2/install.sh" > "$T/out" 2>&1 && grep -q '^Installed' "$T/out" && f=$(reg) && [ "$f" != "$o" ] && cmp -s "$T/v2/fonts/StatusPet4-cat.ttf" "$f" && [ -f "$o" ] || { no "a second change"; cat "$T/out"; }; : > "$T/go"; wait
  # a run cut short before Windows took the font: the next one registers it
  echo 4 >> "$T/v2/fonts/StatusPet4-cat.ttf"; ! PATH=$T/nops:$PATH bash "$T/v2/install.sh" > "$T/out" 2>&1 && [ "$(reg)" = "$f" ] || no "a refused font is registered"
  bash "$T/v2/install.sh" > "$T/out" 2>&1 && f=$(reg) && cmp -s "$T/v2/fonts/StatusPet4-cat.ttf" "$f" || { no "the font is not registered by the next run"; cat "$T/out"; }
  # a font that cannot be copied leaves the one before in place, and the next run copies it (a test machine has the held one loaded, so it goes first there)
  echo 5 >> "$T/v2/fonts/StatusPet4-cat.ttf"; h=$(sha1sum < "$T/v2/fonts/StatusPet4-cat.ttf"); x=$F/StatusPet4-cat-${h:0:8}.ttf; cp "$R/fonts/StatusPet4-cat.ttf" "$x"; hold "$x"
  ! bash "$T/v2/install.sh" > "$T/out" 2>&1 && grep -q "${x##*/} could not be replaced" "$T/out" && [ "$(reg)" = "$f" ] && [ -f "$f" ] || { no "a font that cannot be copied"; cat "$T/out"; }; : > "$T/go"; wait; [ -z "$CI" ] || mv "$x" "$F/../cat.$RANDOM"
  bash "$T/v2/install.sh" > "$T/out" 2>&1 && [ "$(reg)" = "$x" ] && cmp -s "$T/v2/fonts/StatusPet4-cat.ttf" "$x" || { no "the font that could not be copied, next time"; cat "$T/out"; }
  # back to this version: one file for each pet, no backups of fonts, and the list that earlier versions kept is gone
  : > "$p/fonts-new"; bash "$R/install.sh" > "$T/out" 2>&1 && f=$(reg) && cmp -s "$R/fonts/StatusPet4-cat.ttf" "$f" && [ "$(ls "$F"/StatusPet4-cat*.ttf)" = "$f" ] && [ "$(ls "$F" | grep -c '^StatusPet4-.*\.ttf$')" = 7 ] && ! ls -d "$HOME"/.claude/backups/critterline-*/fonts > /dev/null 2>&1 && [ ! -f "$p/fonts-new" ] && [ -f "$p/pictures" ] || { no "the fonts pile up"; ls "$F"; cat "$T/out"; }
fi
# the plugin with the keys: installed once, then only updated; not when there is one already; and a command to type when it fails
k=$HOME/.claude/statusline-pets/keys; plug() { : > "$T/claude"; bash "$R/install.sh" > "$T/out" 2>&1 || no "plugin: rc $?"; [ "$(tr '\n' ';' < "$T/claude")" = "$1" ] || no "plugin: $(cat "$T/claude")"; }
rm -f "$k"; plug 'plugin list;plugin marketplace add Tusharmohanpuria/critterline;plugin install pet-bar@critterline;'; [ -f "$k" ] || no "plugin: not noted"
plug 'plugin marketplace update critterline;plugin update pet-bar@critterline;'; rm "$k"; echo '  pet-bar@mine' > "$T/plugins"; plug 'plugin list;'; rm "$k" "$T/plugins"; : > "$T/fail"
plug 'plugin list;plugin marketplace add Tusharmohanpuria/critterline;'; grep -q 'did not install. Type this' "$T/out" && grep -q '^Installed' "$T/out" && [ ! -f "$k" ] || no "plugin: no advice"; rm "$T/fail"
# claude is not in the PATH of the installer, as with an alias: it is found in its usual folders, and without one there is a command to type
Q=$PATH; N=; IFS=:; for x in $PATH; do [ -x "$x/claude" ] || N=$N:$x; done; unset IFS; N=${N#:}
for x in .local/bin .claude/local; do mkdir -p "$HOME/$x"; cp "$T/cl/claude" "$HOME/$x/claude"; rm -f "$k"; PATH=$N; plug 'plugin list;plugin marketplace add Tusharmohanpuria/critterline;plugin install pet-bar@critterline;'; PATH=$Q; [ -f "$k" ] || no "plugin: claude in $x"; rm "$HOME/$x/claude"; done
rm -f "$k"; if [ ! -x /opt/homebrew/bin/claude ] && [ ! -x /usr/local/bin/claude ]; then PATH=$N; plug ''; PATH=$Q; grep -q 'type this in Claude Code: /plugin install' "$T/out" || no "plugin: no advice without claude"; fi
# pet without its folder: in ~/bin when that is in the PATH, else through ~/.local/bin, and never over another program called pet
l=$HOME/.local/bin/pet; says() { bash "$R/install.sh" > "$T/out" 2>&1 || no "pet in the PATH: rc $?"; grep -qF "To choose a pet: $1 penguin" "$T/out" || { no "pet in the PATH: not $1"; grep choose "$T/out"; }; }
rm -f "$l"; says '~/bin/pet'; [ ! -e "$l" ] || no "pet linked into a folder outside the PATH"
PATH=$HOME/bin:$Q; says pet; [ ! -e "$l" ] || no "pet linked without need"
if ! command -v cygpath > /dev/null; then PATH=$HOME/.local/bin:$Q; says pet; [ "$(PATH=$HOME/.local/bin:$Q pet cat)" = "Pet: cat" ] || no "pet through ~/.local/bin"; says pet
  rm "$l"; echo mine > "$l"; says '~/bin/pet'; [ "$(cat "$l")" = mine ] || no "another program called pet is gone"; rm "$l"
  mkdir -p "$T/other"; printf '#!/bin/sh\necho mine\n' > "$T/other/pet"; chmod +x "$T/other/pet"; PATH=$HOME/.local/bin:$Q:$T/other; says '~/bin/pet'; [ ! -e "$l" ] && [ "$(pet)" = mine ] || no "pet answers for another program"
  PATH=$T/other:$HOME/bin:$Q; says '~/bin/pet'; fi; PATH=$Q
echo panda > "$HOME/.claude/statusline-pets/current"; a=$(j); bash "$R/install.sh" > "$T/out" 2>&1 || no "second run: rc $?"
[ "$a" = "$(j)" ] || no "the second run changed the settings"; [ "$("$HOME/bin/pet" back)" = "Pet: cat" ] || no "an update lost the chosen pet"
[ "$("$HOME/bin/pet" capybara)" = "Pet: capybara" ] || no "pet capybara"
# pictures in tested terminals by default, and an update keeps the choice made with pet
p=$HOME/.claude/statusline-pets
[ "$(cat "$p/pictures")" = tested ] || no "pictures are not set to tested"
"$HOME/bin/pet" blocks > /dev/null; bash "$R/install.sh" > "$T/out" 2>&1; [ ! -f "$p/pictures" ] || no "an update turned the pictures on again"
"$HOME/bin/pet" pictures > /dev/null; bash "$R/install.sh" > "$T/out" 2>&1
[ "$(cat "$p/pictures")" = on ] || no "an update after pet pictures: '$(cat "$p/pictures")'"
echo '{"session_id":"t","model":{"display_name":"Opus 5.5"},"context_window":{"context_window_size":200000,"total_input_tokens":0}}' | COLUMNS=112 bash "$HOME/.claude/statusline.sh" > "$T/line" 2>&1 || no "status line: rc $?"
[ "$(wc -l < "$T/line")" -eq 6 ] && grep -q 'Opus 5.5' "$T/line" || { no "status line"; cat "$T/line"; }
# VS Code: the fonts come behind the font of its terminal, whatever is in the settings already; a second run changes nothing
case $(uname -s) in Darwin) c="$HOME/Library/Application Support" w="Menlo,Monaco,'CourierNew',monospace" ;; Linux) c=$HOME/.config w="'DroidSansMono',monospace" ;; *) c=$HOME/app w="Consolas,'CourierNew',monospace" ;; esac
[ ! -f "$p/vscode" ] || no "VS Code is not there"; mkdir -p "$c/Code/User"; e=$c/Code/User/settings.json n=0
f=$(printf ",'StatusPet4%s'" Bunny Capybara Cat Otter Panda Penguin Redpanda); k='"terminal.integrated.fontFamily":"'
while IFS='|' read -r from want; do ((n++)); rm -f "$e"; [ "$from" = none ] || printf '%s' "$from" > "$e"
  for i in 1 2; do bash "$R/install.sh" > "$T/out" 2>&1 || no "VS Code $n: rc $?"; done
  want=${want//KEY/$k}; want=${want//DEFAULT/$w}; want=${want//PETS/$f}; [ "$(tr -d ' \r\n' < "$e")" = "${want#!}" ] || no "VS Code $n: $(cat "$e")"
  if [[ $want == !* ]]; then [ ! -f "$p/vscode" ] && grep -q 'settings of VS Code stay' "$T/out"; else [ -f "$p/vscode" ]; fi || no "VS Code $n: the file vscode"
done <<'END'
none|{KEYDEFAULTPETS"}
{}|{KEYDEFAULTPETS"}
{ "a": 1, "b": {"c": "}"} }|{KEYDEFAULTPETS","a":1,"b":{"c":"}"}}
{"a":1,"terminal.integrated.fontFamily": "Hack, \"Fira\"","z":2}|{"a":1,KEYHack,\"Fira\"PETS","z":2}
{"terminal.integrated.fontFamily": "Menlo, monospace, 'StatusPet3 Cat', 'StatusPet3 Bunny', 'StatusPet3 Panda', 'StatusPet3 Redpanda', 'StatusPet3 Penguin', 'StatusPet3 Capybara', 'StatusPet3 Otter'"}|{KEYMenlo,monospacePETS"}
{"terminal.integrated.fontFamily": "", "editor.fontFamily": "Hack"}|!{KEY","editor.fontFamily":"Hack"}
{"a":1,"editor.fontFamily":"'JetBrains', monospace"}|{KEY'JetBrains',monospacePETS","a":1,"editor.fontFamily":"'JetBrains',monospace"}
{"a":1 /* "editor.fontFamily": "x" */}|!{"a":1/*"editor.fontFamily":"x"*/}
[1]|![1]
{"files.exclude": {"**/*.pyc": true, "a\"/*": 1}, "b": 2}|{KEYDEFAULTPETS","files.exclude":{"**/*.pyc":true,"a\"/*":1},"b":2}
{"files.exclude": {"**/*.pyc": true} /* "x" */}|!{"files.exclude":{"**/*.pyc":true}/*"x"*/}
END
# VS Code Insiders has a folder of its own; what happens to one of the two says nothing about the other
mkdir -p "$c/Code - Insiders/User"; echo '[1]' > "$e"; echo '{"b": 2}' > "$c/Code - Insiders/User/settings.json"; bash "$R/install.sh" > "$T/out" 2>&1 || no "Insiders: rc $?"
grep -q "StatusPet4 Cat" "$c/Code - Insiders/User/settings.json" && [ -f "$p/vscode-insiders" ] && [ ! -f "$p/vscode" ] || no "VS Code Insiders"
b=$(ls -d "$HOME"/.claude/backups/critterline-*/ | tail -1); [ "$(cat "${b}vscode-settings-Insiders.json")" = '{"b": 2}' ] || no "no copy of the settings of Insiders"; rm -rf "$c/Code - Insiders"
# a profile of VS Code has settings of its own: each gets the fonts, and one that stays as it is keeps the drawings everywhere
rm -rf "$c/Code"; mkdir -p "$c/Code/User/profiles/-7f84" "$c/Code/User/profiles/empty"; echo '{"editor.fontFamily": "Hack"}' | tee "$e" > "$c/Code/User/profiles/-7f84/settings.json"
bash "$R/install.sh" > "$T/out" 2>&1 || no "profiles: rc $?"; [ "$(grep -l "StatusPet4 Cat" "$e" "$c"/Code/User/profiles/*/settings.json | wc -l)" -eq 2 ] && [ -f "$p/vscode" ] && [ ! -e "$c/Code/User/profiles/empty/settings.json" ] || no "the settings of a profile"
[ -f "$(ls -d "$HOME"/.claude/backups/critterline-*/ | tail -1)vscode-settings--7f84.json" ] || no "no copy of a profile's settings"
echo '[1]' > "$c/Code/User/profiles/-7f84/settings.json"; bash "$R/install.sh" > "$T/out" 2>&1 || no "a strange profile: rc $?"; [ ! -f "$p/vscode" ] && grep -q 'settings of VS Code stay.*-7f84' "$T/out" || no "a profile that cannot be changed"
rm -rf "$c"
# through a pipe it never takes files from the folder it runs in
mkdir -p "$T/evil/pets" "$T/bin"; : > "$T/evil/pets/cat.txt"; echo 'echo evil' > "$T/evil/statusline.sh"; printf '#!/bin/sh\necho "$*" > "%s/curl"; exit 1\n' "$T" > "$T/bin/curl"; chmod +x "$T/bin/curl"
(cd "$T/evil" && PATH=$T/bin:$PATH bash < "$R/install.sh" > "$T/out" 2>&1); ! grep -q evil "$HOME/.claude/statusline.sh" || no "a pipe took files from the current folder"
grep -q codeload.github.com "$T/curl" 2> /dev/null || no "a pipe did not download"
# updates: a stand-in for curl gives out version B; the status line fetches it once a day, in the background
A=$(printf 'a%.0s' {1..40}) B=$(printf 'b%.0s' {1..40}); mkdir -p "$T/new/x" "$T/up"; cp -r "$R"/{install.sh,statusline.sh,pet,pets,fonts} "$T/new/x/"; echo $B > "$T/new/x/VERSION"; echo '# version B' >> "$T/new/x/statusline.sh"
tar -czf "$T/new.tgz" -C "$T/new" x; echo $B > "$T/newest"
printf '#!/bin/sh\nfor u; do :; done; echo "$u" >> "%s/asked"; case $u in *version.txt) cat "%s/newest" ;; */compare/*) cat "%s/compare" ;; */'$B') cat "%s/new.tgz" ;; *) exit 22 ;; esac\n' "$T" "$T" "$T" "$T" > "$T/up/curl"; echo '{ "status": "ahead" }' > "$T/compare"; chmod +x "$T/up/curl"
line() { echo '{"model":{"display_name":"Opus"}}' | PATH=$T/up:$PATH COLUMNS=112 "$@" bash "$HOME/.claude/statusline.sh" > "$T/line" 2>&1 && [ "$(wc -l < "$T/line")" -eq 6 ] || { no "a line while updating"; cat "$T/line"; }; }
is() { local i; for i in {1..60}; do [ "$(cat "$p/version" 2> /dev/null)" = "$1" ] && grep -q '^Installed' "$p/update.log" && return; sleep 1; done; no "$2: $(cat "$p/update.log")"; }
quiet() { : > "$T/asked"; line "${@:2}"; sleep 2; [ ! -s "$T/asked" ] || no "$1: asked for an update"; }
pet() { PATH=$T/up:$PATH "$HOME/bin/pet" "$@" 2>&1; }
bash "$R/install.sh" > "$T/out" 2>&1; [ ! -f "$p/version" ] || no "a clone must not update itself"; quiet "a clone"
echo $A > "$p/version"; rm -f "$p/update"; echo bunny > "$p/current"; line; is $B "the daily update"
grep -q 'version B' "$HOME/.claude/statusline.sh" && [ "$(cat "$p/current")" = bunny ] || no "after the update"; quiet "the same day"
echo $A > "$p/version"; echo 0 > "$p/update"; quiet "a redraw" env STATUSLINE_REDRAW=1; pet update off > /dev/null; quiet "switched off"; [ "$(cat "$p/version")" = $A ] || no "an update although it is off"
[[ $(pet update) == *Installed* && $(cat "$p/update") == off ]] || no "by hand, and it stays off"; [[ $(pet update) == *'up to date'* ]] || no "up to date"
for x in '{"status": "behind"}' '{"status": "diverged"}' ''; do echo $A > "$p/version"; echo "$x" > "$T/compare"; [[ $(pet update) == *'does not confirm'* && $(cat "$p/version") == $A ]] || no "a version that GitHub calls '$x'"; done; echo '{ "status": "ahead" }' > "$T/compare"
pet update on > /dev/null; echo $A > "$p/version"; echo 99999999999 > "$p/update"; rm "$p/update.log"; line; is $B "a date far ahead"
for x in '' '<html>' "$A x"; do echo "$x" > "$T/newest"; [[ $(pet update) == *'Nothing has changed'* ]] || no "answer '$x'"; done; echo $A > "$T/newest"; [[ $(pet update) == *'Nothing has changed'* && $(cat "$p/version") == $B ]] || no "a download that fails"
echo "installer, bad $bad, $(bash --version | head -1 | cut -d' ' -f4), $(uname -s)"; exit $((bad > 0))
