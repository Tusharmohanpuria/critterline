#!/usr/bin/env bash
# critterline: a Claude Code status line with a pet. Install or update:
#   curl -fsSL https://critterline.tushar.cloud/install.sh | bash        (on Windows: in Git Bash)
# or, in a clone of the repository:  bash install.sh
# It writes ~/.claude/statusline.sh, ~/.claude/statusline-pets, ~/bin/pet (with a link in ~/.local/bin where ~/bin is not in the PATH), the statusLine setting and 7 fonts, for your user only.
# Files it replaces are copied to ~/.claude/backups first.
# VS Code: adds the fonts of the pets behind the font of its terminal; false when its settings are not as expected
vscode() {
  local s=$1 w=$2 t=$'{\n}' v= m r k='"terminal.integrated.fontFamily"' q='"[[:space:]]*:[[:space:]]*"(([^"\]|\\.)*)"' x=", 'StatusPet4 Bunny', 'StatusPet4 Capybara', 'StatusPet4 Cat', 'StatusPet4 Otter', 'StatusPet4 Panda', 'StatusPet4 Penguin', 'StatusPet4 Redpanda'"
  [ ! -s "$s" ] || t=$(< "$s")
  r=$(sed -E 's/"([^"\\]|\\.)*"//g; s#//.*##' <<< "$t")      # a comment in /* */ could hold anything; the same two signs in a text, such as "**/*.log", are no comment
  [[ $t =~ ^[[:space:]]*\{ && $r != *'/*'* ]] || return 1
  for r in Bunny Capybara Cat Otter Panda Penguin Redpanda; do t=${t//, \'StatusPet3 $r\'/}; done      # the fonts before these
  r='[{,][[:space:]]*"terminal\.integrated\.fontFamily'$q
  if [[ $t =~ $r ]] && [ -n "${BASH_REMATCH[1]}" ]; then m=${BASH_REMATCH[0]} v=${BASH_REMATCH[1]}
    [[ $v != *StatusPet4* ]] || return 0
    t=${t%%"$m"*}${m%\"}$x\"${t#*"$m"}
  else
    [[ $t != *"$k"* ]] || return 1
    r='[{,][[:space:]]*"editor\.fontFamily'$q
    if [[ $t =~ $r ]]; then v=${BASH_REMATCH[1]}; elif [[ $t == *'"editor.fontFamily"'* ]]; then return 1; fi
    [ -n "$v" ] || case $(uname -s) in Darwin) v="Menlo, Monaco, 'Courier New', monospace" ;; Linux) v="'Droid Sans Mono', monospace" ;; *) v="Consolas, 'Courier New', monospace" ;; esac
    m=${t#*\{}; [[ $m =~ ^[[:space:]]*\} ]] && r= || r=,
    t="{"$'\n'"    $k: \"$v$x\"$r$m"
  fi
  r=${s##*/Code}; r=${r%/settings.json}; r=${r/\/User/}; r=${r/\/profiles\//-}      # nothing, " - Insiders" or "-" and the name of the profile
  [ ! -f "$s" ] || cp "$s" "$w/vscode-settings${r// /}.json"
  printf '%s\n' "$t" > "$s"
}
main() { # $1: this file, empty when it comes through a pipe
  set -e
  if ((BASH_VERSINFO[0] * 100 + BASH_VERSINFO[1] < 403)); then      # the Mac's own bash: go on with the one from Homebrew, also when it is not first in PATH
    local n s i
    for i in 1 2; do
      for n in /opt/homebrew/bin/bash /usr/local/bin/bash; do
        [ -x "$n" ] && "$n" -c '((BASH_VERSINFO[0] * 100 + BASH_VERSINFO[1] >= 403))' || continue
        [ ! -f "$1" ] || exec "$n" "$1"
        s=$(curl -fsSL https://critterline.tushar.cloud/install.sh); exec "$n" -c "$s"
      done
      for n in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        [ $i = 2 ] || [ ! -x $n ] || { echo "critterline needs a newer bash than the Mac's own. Homebrew installs it now..."; $n install -q bash < /dev/null || true; break; }
      done
    done
    echo "This needs bash 4.3 or newer, and this is $BASH_VERSION. On a Mac: install Homebrew from https://brew.sh, then run the same command again. On Linux: update bash."; exit 1
  fi
  local d=$HOME/.claude from= tmp= win= v= c l t f F a r m h L= C ok=1; local p=$d/statusline-pets b
  b=$d/backups/critterline-$(date +%Y%m%d-%H%M%S)-$$; case $(uname -s) in MINGW* | MSYS* | CYGWIN*) win=1 ;; esac
  [ ! -f "$1" ] || from=$(cd "$(dirname "$1")" && pwd)
  if [ -z "$from" ] || [ ! -f "$from/pets/cat.txt" ]; then      # not in a clone: fetch the files
    tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT; from=$tmp; echo "Downloading critterline (about 12 MB)..."
    v=$(curl -fsSL https://critterline.tushar.cloud/version.txt 2> /dev/null) || v=      # the newest version that passed all tests
    [[ $v =~ ^[0-9a-f]{40}$ ]] || v=refs/heads/main
    curl -fsSL "https://codeload.github.com/Tusharmohanpuria/critterline/tar.gz/$v" | tar -xz -C "$tmp" --strip-components=1
  fi
  mkdir -p "$b" "$p/real" "$p/images" "$d/statusline-state/statusline-in" "$HOME/bin"
  for f in "$d/statusline.sh" "$d/settings.json" "$HOME/bin/pet"; do [ ! -f "$f" ] || cp "$f" "$b/"; done
  # moved into place, because bash may be reading the old ones right now
  cp "$from/statusline.sh" "$d/statusline.sh.$$"; cp "$from/pet" "$HOME/bin/pet.$$"; chmod +x "$d/statusline.sh.$$" "$HOME/bin/pet.$$"
  mv -f "$d/statusline.sh.$$" "$d/statusline.sh"; mv -f "$HOME/bin/pet.$$" "$HOME/bin/pet"
  cp "$from"/pets/*.txt "$p/"; cp "$from"/pets/real/*.txt "$p/real/"; mkdir -p "$p/real/code"; cp "$from"/pets/real/code/*.txt "$p/real/code/"; cp "$from"/pets/images/*.png "$p/images/"; [ -f "$p/current" ] || echo cat > "$p/current"

  # the statusLine setting; on Windows `source` saves starting a second shell
  c='~/.claude/statusline.sh'; [ -z "$win" ] || c="source $c"
  l='"statusLine": { "type": "command", "command": "'$c'" }'; t=; [ ! -f "$d/settings.json" ] || t=$(< "$d/settings.json")
  if [[ $t =~ ^[[:space:]]*(\{[[:space:]]*\})?[[:space:]]*$ ]]; then printf '{\n  %s\n}\n' "$l" > "$d/settings.json"
  elif [[ $t == *'"statusLine"'* ]]; then
    if command -v jq > /dev/null && jq --arg c "$c" '.statusLine = { type: "command", command: $c }' "$d/settings.json" > "$b/new.json" 2> /dev/null
    then cat "$b/new.json" > "$d/settings.json"; rm "$b/new.json"
    elif rm -f "$b/new.json"; r='"statusLine"[[:space:]]*:[[:space:]]*\{([^{}"]|"([^"\]|\\.)*")*\}'; [[ $t =~ $r ]] && m=${BASH_REMATCH[0]} && [[ ${t#*"$m"} != *'"statusLine"'* && ${t%%"$m"*} != *'"statusLine"'* ]]
    then printf '%s%s%s\n' "${t%%"$m"*}" "$l" "${t#*"$m"}" > "$d/settings.json"      # without jq, as on most Windows computers
    else [[ $t == *"\"$c\""* ]] || echo "One step left: in $d/settings.json, replace the statusLine setting by $l"; fi
  elif [[ $t =~ ^[[:space:]]*\{ ]]; then printf '{\n  %s,%s\n' "$l" "${t#*\{}" > "$d/settings.json"
  else echo "One step left: add this to $d/settings.json: $l"; fi

  if [ -n "$win" ]; then F=$(cygpath "$LOCALAPPDATA")/Microsoft/Windows/Fonts
  elif [ "$(uname -s)" = Darwin ]; then F=$HOME/Library/Fonts; else F=${XDG_DATA_HOME:-$HOME/.local/share}/fonts; fi
  mkdir -p "$F"
  rm -rf "$d"/backups/critterline-*/fonts "$p/fonts-new" 2> /dev/null || true      # fonts that earlier versions replaced, 17 MB, and their list of fonts still to load
  for a in "$from"/fonts/*.ttf; do f=${a##*/}
    # on Windows the name carries the content: a font that a window uses can be neither replaced nor moved, and one replaced under its own name shows boxes until Windows restarts
    [ -z "$win" ] || { h=$(sha1sum < "$a"); f=${f%.ttf}-${h:0:8}.ttf; L="$L $f"; }
    ! cmp -s "$a" "$F/$f" 2> /dev/null || continue
    cp "$a" "$F/$f" || { ok=; [ -z "$win" ] || { rm -f "$F/$f" 2> /dev/null || true; L=${L% "$f"}; }; echo "$f could not be replaced."; }; done      # Windows keeps the font it has for that pet
  if [ -n "$win" ]; then
    cat > "$b/fonts.ps1" <<'END_PS'      # run as a file: through a pipe, Windows PowerShell can cut a long line in two
$ErrorActionPreference = 'Stop'
$k = 'HKCU:\Software\' + $(if ($env:PET_TEST_KEY) { $env:PET_TEST_KEY } else { 'Microsoft\Windows NT\CurrentVersion\Fonts' }); if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null }
Add-Type -Namespace W -Name F -MemberDefinition '[DllImport("gdi32.dll",CharSet=CharSet.Unicode)]public static extern int AddFontResourceW(string f); [DllImport("gdi32.dll",CharSet=CharSet.Unicode)]public static extern bool RemoveFontResourceW(string f); [DllImport("user32.dll")]public static extern IntPtr SendMessageTimeoutW(IntPtr h, uint m, IntPtr w, IntPtr l, uint o, uint t, out IntPtr r);'
$D = "$env:LOCALAPPDATA\Microsoft\Windows\Fonts"; $list = @(); $new = $false
foreach ($e in @(-split $env:PET_FONTS | Where-Object { $_ })) { $f = "$D\$e"; $a = $e -replace '^StatusPet4-|(-[0-9a-f]{8})?\.ttf$', ''; $n = 'StatusPet4 ' + $a.Substring(0,1).ToUpper() + $a.Substring(1); $list += $n
  # older files of this pet, also the one without the content in its name from earlier versions: Windows lets go of them, and one that a window still has open is deleted next time
  $old = @(Get-ChildItem "$D\StatusPet4-$a*.ttf" | Where-Object { $_.Name -ne $e -and $_.BaseName -match "^StatusPet4-$a(-[0-9a-f]{8})?$" }); $c = (Get-ItemProperty $k)."$n (TrueType)" -ne $f
  New-ItemProperty $k -Name "$n (TrueType)" -Value $f -PropertyType String -Force | Out-Null
  if (-not $env:PET_TEST_KEY) { foreach ($o in $old) { for ($i = 0; $i -lt 99 -and [W.F]::RemoveFontResourceW($o.FullName); $i++) { } }; if ($c) { for ($i = 0; $i -lt 99 -and [W.F]::RemoveFontResourceW($f); $i++) { } }; [void][W.F]::AddFontResourceW($f) }
  foreach ($o in $old) { try { [IO.File]::Delete($o.FullName); $new = $true } catch { } }; $new = $new -or $c }
if ($new -and -not $env:PET_TEST_KEY) { $r = [IntPtr]::Zero; [void][W.F]::SendMessageTimeoutW([IntPtr]0xffff, 0x1D, [IntPtr]::Zero, [IntPtr]::Zero, 2, 1000, [ref]$r) }      # WM_FONTCHANGE, to all windows
$wt = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json"
if ($env:PET_OK -and (Test-Path $wt)) { $x = [IO.File]::ReadAllText($wt); $y = [regex]::Replace(($x -replace ',\s*StatusPet3 \w+', ''), '("face"\s*:\s*")(?!(?:[^"\\]|\\.)*StatusPet4)((?:[^"\\]|\\.)+)"', ('$1$2, ' + ($list -join ', ') + '"'))
  # no font chosen yet, as on a new computer: the standard one and the pets, for all profiles
  $face = '"face": "Cascadia Mono, ' + ($list -join ', ') + '"'; $m = [regex]::Match($y, '"defaults"\s*:\s*\{(?:[^{}"]|"(?:[^"\\]|\\.)*"|\{[^{}]*\})*\}')
  if ($m.Success -and $m.Value -notmatch 'StatusPet4') { $o = $m.Value
    if ($o -match '"font"\s*:\s*\{') { $n = [regex]::Replace($o, '("font"\s*:\s*\{)(\s*\})?', { param($g) $g.Groups[1].Value + $(if ($g.Groups[2].Success) { $face + '}' } else { $face + ',' }) }) }
    elseif ($o -notmatch '"fontFace"') { $n = [regex]::Replace($o, '^("defaults"\s*:\s*\{)(\s*\})?', { param($g) $g.Groups[1].Value + '"font": {' + $face + '}' + $(if ($g.Groups[2].Success) { '}' } else { ',' }) }) }
    else { $n = $o }
    $y = $y.Substring(0, $m.Index) + $n + $y.Substring($m.Index + $m.Length) }
  if ($y -match 'StatusPet4') { if ($y -ne $x) { Copy-Item $wt "$env:PET_BACKUP\terminal-settings.json"; [IO.File]::WriteAllText($wt, $y) } } else { 'One step left: in Windows Terminal, Settings > Defaults > Appearance > Font face, enter: Cascadia Mono, ' + ($list -join ', ') } }
foreach ($n in $list) { if (-not (Test-Path (Get-ItemProperty $k).("$n (TrueType)"))) { throw "$n is not registered" } }
# the fonts before these; one that a window still uses goes next time
$o = Get-ItemProperty $k; foreach ($n in $o.PSObject.Properties.Name) { if ($n -like 'StatusPet3 *') { Remove-ItemProperty $k $n } }
Remove-Item "$env:LOCALAPPDATA\Microsoft\Windows\Fonts\StatusPet3-*.ttf" -ErrorAction SilentlyContinue
END_PS
    PET_OK=$ok PET_FONTS=$L PET_BACKUP=$(cygpath -w "$b") powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$b/fonts.ps1")" || ok=; rm -f "$b/fonts.ps1"
  else
    rm -f "$F"/StatusPet3-*.ttf
    command -v fc-cache > /dev/null && fc-cache -f "$F" || true
    echo "Terminals that passed the test show the real pictures, others simple drawings. To choose: ~/bin/pet pictures or ~/bin/pet blocks"
  fi
  if [ -n "$win" ]; then f=$(cygpath "$APPDATA"); elif [ "$(uname -s)" = Darwin ]; then f="$HOME/Library/Application Support"; else f=${XDG_CONFIG_HOME:-$HOME/.config}; fi
  rm -f "$p/vscode" "$p/vscode-insiders"; for v in Code "Code - Insiders"; do [ -n "$ok" ] && [ -d "$f/$v/User" ] || continue; r=1      # a profile of VS Code has settings of its own
    for a in "$f/$v/User/settings.json" "$f/$v"/User/profiles/*/settings.json; do [[ $a == */profiles/* && ! -f $a ]] || vscode "$a" "$b" || { r=; echo "These settings of VS Code stay as they are, so the pet is a simple drawing there: $a"; }; done
    [ -z "$r" ] || if [ "$v" = Code ]; then : > "$p/vscode"; else : > "$p/vscode-insiders"; fi; done
  rm -f "$d"/statusline-state/statusline-new-*.txt      # the line for the next new chat has the letters of the old fonts
  # an update keeps the choice made with pet; the installer of version 1.0.0 left an empty file on Windows, which is replaced
  [ -f "$p/blocks" ] || [ -s "$p/pictures" ] || { [ -z "$win" ] && [ -f "$p/pictures" ]; } || echo tested > "$p/pictures"
  if [ -z "$ok" ]; then
    [ "$(cat "$p/pictures" 2> /dev/null)" != tested ] || rm "$p/pictures"
    echo "The computer did not take the fonts of the pets (the error is above), so the pet is a simple drawing. The rest is installed. Run this again, or ask Claude: https://critterline.tushar.cloud/#help"; exit 1
  fi
  if [ -z "$win" ] && [[ $(uname -r) == *[Mm]icrosoft* ]]; then echo "This is Linux inside Windows (WSL). If you use Claude Code in Windows itself, run the command in Git Bash too."; fi
  # a download from GitHub has its version in this file, a clone does not, and only the first updates itself
  v=$(cat "$from/VERSION" 2> /dev/null) || v=; rm -f "$p/version"
  if [[ $v =~ ^[0-9a-f]{40}$ ]]; then echo "$v" > "$p/version"
    if [ "$(cat "$p/update" 2> /dev/null)" != off ]; then echo $(($(date +%s) + 86400)) > "$p/update"; echo "It looks for a new version once a day and installs it. To stop that: ~/bin/pet update off"; fi; fi
  # the plugin with the keys for the pet, once: who removes it later has it removed
  # a Mac has no ~/bin in its PATH, but most have ~/.local/bin, where Claude Code lives; another program called pet stays the one that answers
  a='~/bin/pet'; l=$HOME/.local/bin/pet; hash -r
  if [ -z "$win" ] && [[ :$PATH: == *":$HOME/.local/bin:"* ]] && ! command -v pet > /dev/null && [ ! -e "$l" ] && [ ! -L "$l" ]; then mkdir -p "${l%/*}" && ln -s "$HOME/bin/pet" "$l" || true; hash -r; fi
  [ ! "$(command -v pet)" -ef "$HOME/bin/pet" ] || a=pet
  echo "To choose a pet: $a penguin. In Claude Code: ! $a penguin"
  # claude can be an alias, or in a folder that only the user's own shell knows
  C=$(command -v claude) || for C in "$HOME/.local/bin/claude" "$HOME/.claude/local/claude" /opt/homebrew/bin/claude /usr/local/bin/claude ""; do [ ! -x "$C" ] || break; done
  if [ -z "$C" ]; then echo "For keys that change the pet, type this in Claude Code: /plugin install pet-bar --marketplace Tusharmohanpuria/critterline"
  elif [ -f "$p/keys" ]; then { "$C" plugin marketplace update critterline && "$C" plugin update pet-bar@critterline; } < /dev/null > /dev/null 2>&1 || true
  elif [[ $("$C" plugin list < /dev/null 2> /dev/null) == *pet-bar@* ]] || { "$C" plugin marketplace add Tusharmohanpuria/critterline && "$C" plugin install pet-bar@critterline; } < /dev/null > "$b/plugin.log" 2>&1
  then : > "$p/keys"; echo "Keys for the pet: Alt+N and Alt+L. On a Mac: Option+N (in Terminal, iTerm2 and VS Code twice) and Option+L. Your own keys: /plugin configure pet-bar@critterline"
  else echo "The plugin with the keys for the pet did not install. Type this in Claude Code: /plugin install pet-bar --marketplace Tusharmohanpuria/critterline"; fi
  echo "Installed. Open a new terminal window and start Claude Code there: windows that are open now get neither the new pictures nor the keys. Close VS Code completely once. Replaced files are in $b"
}
main "${BASH_SOURCE[0]:-}"
