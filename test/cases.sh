#!/usr/bin/env bash
# cases.sh <statusline.sh> <pets folder>: odd input; every case must end 0, print 1 to 6 lines, no error text, no line wider than the window
X=$1; P=$2; T=$(mktemp -d); U=$(printf '\342\226\216'); bad=0; n=0
run() { # $1 name, $2 input, $3 columns, $4 text that must appear (optional)
  ((n++)); printf '%s' "$2" | COLUMNS=$3 STATUSLINE_STATE=${ST:-$T/st} STATUSLINE_PETS=$P bash "$X" > "$T/o" 2> "$T/e"; rc=$?
  l=$(wc -l < "$T/o"); w=$(perl -pe 's/\x1b\[[0-9;]*m//g; s/[\x80-\xbf]//g' "$T/o" | LC_ALL=C awk '{ if (length($0) > m) m = length($0) } END { print m + 0 }')
  why=; ((rc)) && why+=" rc=$rc"; [ -s "$T/e" ] && why+=" error: $(head -c 160 "$T/e")"; ((l < 1 || l > 6)) && why+=" lines=$l"; (($3 > 0 && w > $3 - 4)) && why+=" width=$w"
  [ -n "$4" ] && ! perl -pe 's/\x1b\[[0-9;]*m//g; s/\xc2\xa0/ /g' "$T/o" | grep -qF -- "$4" && why+=" missing '$4'"
  [ -n "$why" ] && { ((bad++)); echo "BAD $1:$why"; }; }
new='{"session_id":"n","model":{"display_name":"Opus 5.5"},"effort":{"level":"high"},"transcript_path":"/none.jsonl","workspace":{"current_dir":"/tmp"},"cost":{"total_cost_usd":0},"context_window":{"context_window_size":400000,"total_input_tokens":0,"current_usage":null}}'
for c in 40 60 84 100 160 300; do run "new session $c" "$new" $c; done; run "new session sleeps" "$new" 112 'Sleeping...'
run 'new session cost' "$new" 112 'This prompt $0.00 · session $0.00'
mkdir -p "$T/st"; echo "$(date +%s) 7 42 $(($(date +%s) + 300000))" > "$T/st/usage-now.txt"; cp "$T/st/usage-now.txt" "$T/u"; run 'last known limits' "$new" 112 '42%'; cmp -s "$T/st/usage-now.txt" "$T/u" || { ((bad++)); echo 'BAD old numbers were stored as new'; }
echo "1 7 42 5" > "$T/st/usage-now.txt"; run 'limits of an old week' "$new" 112; grep -q 42% "$T/o" && { ((bad++)); echo 'BAD shows an old week'; }; echo 'x y' > "$T/st/usage-now.txt"; run 'broken limits file' "$new" 112
# a new day: session files older than two weeks go, newer ones stay
mkdir -p "$T/st/statusline-in"; : > "$T/st/statusline-in/new.json"; touch -t 202001010000 "$T/st/statusline-in/old.json"; echo "2020-01-01 $(($(date +%s) + 300000)) 5 40" > "$T/st/usage-day.txt"
lim=${new/\}\}/\},\"rate_limits\":\{\"seven_day\":\{\"used_percentage\":42,\"resets_at\":$(($(date +%s) + 300000))\}\}\}}; lim=${lim//\\/}
run 'a new day' "$lim" 112 '42%'; sleep 1; [ -f "$T/st/statusline-in/new.json" ] && [ ! -f "$T/st/statusline-in/old.json" ] || { ((bad++)); echo 'BAD cleaning old sessions'; }
# text that tries to send commands to the terminal must lose its control characters
evil=${new/high/a\\u001b]0;x\\u0007b\\u009bc}; run 'control characters' "$evil" 112; LC_ALL=C grep -q "$(printf '\033]0\|\007\|\302\233')" "$T/o" && { ((bad++)); echo 'BAD a control character came through'; }
# a repository's own git settings must not start a program, and a branch or a description must not reach the terminal raw
G=$T/repo; git init -q "$G" && printf '#!/bin/sh\ntouch "%s/ran"\n' "$T" > "$T/hook" && chmod +x "$T/hook"; git -C "$G" config core.fsmonitor "$T/hook"
C1=$(printf '\302\233'); git -C "$G" symbolic-ref HEAD "refs/heads/a${C1}b"; g=$G; command -v cygpath > /dev/null && g=$(cygpath -m "$G")
printf '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Bash","input":{"command":"ls","description":"List%sit"}}]}}\n' "$C1" > "$T/c1.jsonl"; l=$T/c1.jsonl; command -v cygpath > /dev/null && l=$(cygpath -m "$l")
x=${new/\/tmp/$g}; x=${x/\/none.jsonl/$l}; run 'hostile repository' "${x/\"total_input_tokens\":0/\"total_input_tokens\":9000}" 200 'a b'
[ ! -e "$T/ran" ] || { ((bad++)); echo 'BAD a git setting of the repository started a program'; }
git -C "$G" config --unset core.fsmonitor; echo '* filter=x' > "$G/.gitattributes"; echo a > "$G/f"; git -C "$G" add f .gitattributes 2> /dev/null; git -C "$G" config filter.x.clean "$T/hook"; sleep 1; touch "$G/f"
rm -rf "$T/st/statusline-git"; cp "$T/o" "$T/o1"; run 'repository with a filter' "$x" 200 'a b'; [ ! -e "$T/ran" ] || { ((bad++)); echo 'BAD a filter of the repository started a program'; }; F=$T/repo2; git init -q "$F"; echo '* filter=x' > "$F/.gitattributes"; echo a > "$F/f"; git -C "$F" add . 2> /dev/null; printf '[filter "x\377"]\n\tclean = %s\n' "$T/hook" >> "$F/.git/config"
printf '* filter=x\377\n' > "$F/.gitattributes"; sleep 1; touch "$F/f"; run 'filter with an odd name' "${x//$g/${g}2}" 200; [ ! -e "$T/ran" ] || { ((bad++)); rm "$T/ran"; echo 'BAD a filter with an odd name started a program'; }
W=$T/repo3; git init -q "$W"; echo a > "$W/f"; git -C "$W" add f 2> /dev/null; git -C "$W" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false commit -qm a; h=$(git -C "$W" rev-parse 'HEAD^{tree}'); rm -f "$W/.git/objects/${h:0:2}/${h:2}"
git -C "$W" config core.repositoryformatversion 1; git -C "$W" config extensions.partialclone o; git -C "$W" config remote.o.promisor true; git -C "$W" config remote.o.url "$G"; git -C "$W" config remote.o.uploadpack "$T/hook"
run 'repository that wants to fetch' "${x//$g/${g}3}" 200; [ ! -e "$T/ran" ] || { ((bad++)); rm "$T/ran"; echo 'BAD fetching started a program'; }
L=$T/repo4; git init -q "$L"; echo '* filter=lfs' > "$L/.gitattributes"; echo a > "$L/f"; git -C "$L" add . 2> /dev/null; git -C "$L" config lfs.extension.x.clean "$T/hook"
git config -f "$T/global" filter.lfs.clean "$T/hook"; git config -f "$T/global" filter.lfs.required true; export GIT_CONFIG_GLOBAL=$T/global GIT_CONFIG_NOSYSTEM=1; sleep 1; touch "$L/f"; run 'large files with a program of the repository' "${x//$g/${g}4}" 200 '+2'; unset GIT_CONFIG_GLOBAL GIT_CONFIG_NOSYSTEM
[ ! -e "$T/ran" ] || { ((bad++)); rm "$T/ran"; echo 'BAD a large file setting started a program'; }
printf '[broken\n' >> "$F/.git/config"; run 'broken settings' "${x//$g/${g}2}" 200
cp "$T/o1" "$T/o"
LC_ALL=C grep -q "$C1" "$T/o" && { ((bad++)); echo 'BAD a raw control character from git or the chat'; }; perl -pe 's/\x1b\[[0-9;]*m//g' "$T/o" | grep -q 'List it' || { ((bad++)); echo 'BAD the description is missing'; }
# what it saves is for this user only, and nothing is written again while nothing changed
mkdir -p "$T/q/statusline-in"; own() { printf '%s' "$lim" | COLUMNS=112 WT_SESSION=x STATUSLINE_STATE=$T/q STATUSLINE_PETS=${2:-$T/none} bash "$X" > /dev/null 2>&1; }
(umask 022; own); case $(uname -s) in MINGW* | MSYS*) ;; *) [ "$(find "$T/q" -type f -perm -004 | wc -l)" -eq 0 ] || { ((bad++)); echo 'BAD others can read the saved files'; } ;; esac
[ "$(find "$T/q" -type f | wc -l)" -ge 3 ] || { ((bad++)); echo 'BAD saved nothing'; }
sleep 1; : > "$T/mark"; own; [ -z "$(find "$T/q" -type f -newer "$T/mark" ! -path '*statusline-git*')" ] || { ((bad++)); echo 'BAD wrote again although nothing changed'; }
find "$T/q" -type f -delete; STATUSLINE_REDRAW=1 own; [ -z "$(find "$T/q" -type f)" ] || { ((bad++)); echo 'BAD a redraw for the key wrote a file'; }
# pet off hides the pet, and the words stay
(mkdir -p "$T/off"; cp "$P"/*.txt "$T/off"; echo off > "$T/off/current"); Q=$P; P=$T/off; run 'pet off' "$new" 112 'Context'; grep -q Sleeping "$T/o" && { ((bad++)); echo 'BAD pet off still shows a pet'; }; P=$Q
# the context colour and advice follow the share of the user's limit, whatever its size
for l in '400000 239000 good for 1k more' '400000 240000 big: start' '200000 119000 good for 1k more' '200000 120000 big: start' '1000000 590000 good for 10k more'; do read -r s k say <<< "$l"
  x=${new/\"context_window_size\":400000/\"context_window_size\":$s}; CLAUDE_CODE_AUTO_COMPACT_WINDOW= run "limit $s with $k" "${x/\"total_input_tokens\":0/\"total_input_tokens\":$k}" 200 "$say"; done
run 'no input' '' 100; run 'not JSON' 'rubbish {{{' 100; run 'empty object' '{}' 100; run 'no COLUMNS' "$new" 0
run 'strange folder' "${new/\/tmp/C:\\\\\\\\My Files\\\\\\\\caf$(printf '\303\251') \\\\\"x\\\\\"}" 120
run 'long name' "${new/Opus 5.5/$(printf 'x%.0s' {1..300})}" 100
full='{"session_id":"f","prompt_id":"p","session_name":"demo","model":{"display_name":"Opus 5.5"},"transcript_path":"'$T'/l.jsonl","workspace":{"current_dir":"/tmp"},"cost":{"total_cost_usd":1234.567,"total_lines_added":12345,"total_lines_removed":999},"context_window":{"context_window_size":400000,"total_input_tokens":399999},"rate_limits":{"five_hour":{"used_percentage":100,"resets_at":1},"seven_day":{"used_percentage":100,"resets_at":1}}}'
: > "$T/l.jsonl"; for c in 60 90 112 200; do run "all limits full $c" "$full" $c; done
head -c 40000 /dev/urandom > "$T/l.jsonl"; run 'log is rubbish' "$full" 112
printf '{"message":{"content":[{"type":"text","text":"hi"}],"stop_reason":"end_turn"},"type":"assistant"}\n' > "$T/l.jsonl"; run 'log without user' "$full" 112
# tasks in the background: they are counted from start to end, also when they started long ago, and only once the turn is over
done='{"session_id":"b","model":{"display_name":"Opus"},"transcript_path":"'$T'/l.jsonl","context_window":{"total_input_tokens":9000,"context_window_size":200000}}'
end='{"message":{"content":[{"type":"text","text":"hi"}],"stop_reason":"end_turn"},"type":"assistant"}' b1='{"type":"user","toolUseResult":{"stdout":"","backgroundTaskId":"b1"}}' a2='{"type":"user","toolUseResult":{"isAsync":true,"status":"async_launched","agentId":"a2"}}'
fin() { echo "{\"type\":\"queue-operation\",\"content\":\"<task-notification>\\n<task-id>$1</task-id>\\n<status>completed</status>\"}"; }
log() { printf '%s\n' "$@" > "$T/l.jsonl"; }
log "$b1" "$end"; run 'one task' "$done" 112 '1 still running'; log "$b1" "$a2" "$end"; run 'two tasks' "$done" 112 '2 still running'
{ echo "$b1"; echo "$a2"; fin a2; head -c 90000 /dev/zero | tr '\0' x; echo; echo "$end"; } > "$T/l.jsonl"; run 'a task from long ago' "$done" 112 '1 still running'
log "$b1" "$a2" "$(fin b1)" "$(fin a2)" "$end"; run 'all tasks ended' "$done" 112 'Done!'
# the number is kept while the log has the same last line, and counted again when it has another one
at() { echo "${end%\}},\"timestamp\":\"2026-12-17T10:00:0$1.000Z\"}"; }
log "$b1" "$a2" "$(at 1)"; run 'counted' "$done" 112 '2 still running'; run 'kept' "$done" 112 '2 still running'
grep -rq '^1 2 ' "$T" --include=b || { ((bad++)); echo 'BAD the number of tasks is not kept'; }
log "$b1" "$a2" "$(at 1)" "$(fin a2)" "$(at 2)"; run 'one ended' "$done" 112 '1 still running'; log "$b1" "$a2" "$(at 1)" "$(fin a2)" "$(fin b1)" "$(at 3)"; run 'both ended' "$done" 112 'Done!'
log "$b1" '{"toolUseResult":{"message":"Successfully stopped task: b1 (sleep)"}}' "$end"; run 'a stopped task' "$done" 112 'Done!'; log "$end"; run 'no tasks' "$done" 112 'Done!'
log '{"text":"the word \\"backgroundTaskId\\":\\"b9\\" in a chat"}' "$end"; run 'only words about a task' "$done" 112 'Done!'; log "$end"
# every mood: what Claude does or the user wrote -> the words, and that picture
Q=$P; P=$T/moods; cp -r "$Q" "$P"; echo on > "$P/pictures"; echo cat > "$P/current"
mood() { # $1 number of the mood, $2 words, $3 input, lines of the chat...
  local m=$1 say=$2 in=$3 x; shift 3; log "$@"; WT_SESSION=x run "mood $m $say" "$in" 112 "$say"; mapfile -t -s $((m * 7 + 2)) -n 1 x < "$P/real/cat.txt"; x=${x[0]%$'\r'}; LC_ALL=C grep -qF -- "${x// /$'\xc2\xa0'}" "$T/o" || { ((bad++)); echo "BAD mood $m $say: another picture"; }; }
use() { echo '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"t","name":"'"$1"'","input":{"command":"'"$2"'","description":"x"}}],"stop_reason":"tool_use"}}'; }
ok='{"type":"user","message":{"content":[{"type":"tool_result","tool_use_id":"t","content":"x"}]}}' ask='{"type":"user","message":{"role":"user","content":"x"}}'
mood 0 Hmm... "$done" "$end" "$ask"; mood 20 Sleeping... "${done/9000/0}" ''
while IFS='|' read -r m say tool cmd; do mood "$m" "$say" "$done" "$ask" "$(use "$tool" "$cmd")"; done <<'END'
1|Running...|Bash|ls -la
1|Working...|SomethingNew|
2|Testing...|Bash|pytest -q
3|Building...|Bash|npm run build
4|Saved it!|Bash|git add -A && git commit -m x
5|Shipping it!|Bash|git commit -m x; git push
6|Calling the server|PowerShell|curl https://example.com
7|Reading...|Read|
8|Sniffing around...|Grep|
9|Writing...|Edit|
10|Calling helpers|Agent|
11|Exploring...|WebSearch|
11|Exploring...|mcp__browser__click|
12|Planning...|TaskCreate|
13|Waiting...|Monitor|
14|I need you!|AskUserQuestion|
END
mood 15 'Oops, trying again' "$done" "$ask" "$(use Bash ls)" "${ok/\"type\":\"tool_result\"/\"type\":\"tool_result\",\"is_error\":true}"; mood 1 Running... "$done" "$ask" "$(use Bash ls)" "$ok"
mood 13 '1 still running' "$done" "$b1" "$end"; mood 16 Done! "$done" "$end"
while IFS='|' read -r m say said; do mood "$m" "$say" "$done" "$end" '{"type":"last-prompt","lastPrompt":"'"$said"'"}'; done <<'END'
17|Yay! <3|Thanks, that is great
18|Sorry! better now?|It is still not right
19|Hello!|Hi there
20|Good night, zzz|I am going to sleep
16|Done!|List the files
END
mood 22 'So full... new session?' "${done/9000/190000}" "$end"
x=${done/\"session_id\":\"b\"/\"session_id\":\"m\",\"cost\":{\"total_cost_usd\":1\}}; mood 0 Hmm... "$x" "$end" "$ask"; mood 21 'That was pricey!' "${x/usd\":1/usd\":9}" "$end"
x=${done%\}},\"rate_limits\":{\"five_hour\":{\"used_percentage\":5,\"resets_at\":$(($(date +%s) + 9000))\},\"seven_day\":{\"used_percentage\":0,\"resets_at\":$(($(date +%s) + 300000))\}\}\}
ST=$T/over; mood 16 Done! "$x" "$end"; mood 23 "Over today's share" "${x/day\":\{\"used_percentage\":0/day\":\{\"used_percentage\":60}" "$end"; ST=
# copies of earlier steps in the chat are not what Claude does now, also when only the end of one is read
copy='{"type":"api-request-blob","message":{"role":"assistant","content":[{"type":"tool_use","id":"t","name":"Bash","input":{"command":"pytest"}}]}}'
mood 0 Hmm... "$done" "$ask" "$copy"; mood 7 Reading... "$done" "$ask" "$(use Read)" "$copy"; mood 16 Done! "$done" "$end" "$copy"
printf -v x '%40000s' ''; mood 0 Hmm... "$done" "$ask" "${copy/\"message\"/\"a\":\"$x\",\"message\"}"; P=$Q
for x in cat panda bunny redpanda penguin capybara otter; do for f in "$P/$x.txt" "$P/real/$x.txt" "$P/real/code/$x.txt"; do [ -f "$f" ] || continue      # the otter has no simple drawing
  l=$(awk '{ m = m $0 "\n" } NR % 7 == 0 { if (!seen[m]++) n++; m = "" } END { print n }' "$f"); [ "$l" = 24 ] || { ((bad++)); echo "BAD ${f#"$P/"}: $l different moods"; }; done; done
Q=$P; P=$T/p; cp -r "$Q" "$P"; for v in 'auto' 'auto 0 cat' 'auto x cat panda' 'auto 5 cat panda' 'auto 5 nosuch' 'dragon' '' 'off' 'cat'; do echo "$v" > "$P/current"; run "current='$v'" "$new" 112; done
for a in cat panda bunny redpanda penguin capybara otter; do echo $a > "$P/current"; : > "$P/pictures"; run "$a pictures" "$new" 112 'Sleeping...'; rm "$P/pictures"; run "$a blocks" "$new" 112 'Sleeping...'; done
# "tested" in the file shows the real pictures only in terminals that passed the test; an empty file shows them everywhere
shows() { # $1 real or drawn, then the terminal's variables
  local want=$1 got=drawn; shift; ((n++))
  printf '%s' "$new" | env -u TERM_PROGRAM -u VTE_VERSION -u ALACRITTY_WINDOW_ID -u KITTY_WINDOW_ID -u KONSOLE_VERSION -u WT_SESSION -u TERMINAL_EMULATOR -u ConEmuPID -u SSH_CONNECTION "$@" COLUMNS=112 STATUSLINE_STATE="$T/st" STATUSLINE_PETS="$P" bash "$X" > "$T/o" 2> "$T/e"
  LC_ALL=C grep -q $'\xf3[\xb2-\xb7]' "$T/o" && got=real; [ "$got" = "$want" ] && [ ! -s "$T/e" ] || { ((bad++)); echo "BAD pictures '$(cat "$P/pictures")' with $*: $got $(head -c 160 "$T/e")"; }; }
echo cat > "$P/current"; echo tested > "$P/pictures"
# Ghostty, kitty and iTerm2 get the image once and placeholders in the text; without a way to the terminal it is the drawing
photo() { # $1 sent, kept (placeholders, nothing sent) or drawn, then the terminal's variables
  local want=$1 got=drawn; shift; ((n++)); : > "$T/tty"
  printf '%s' "$new" | env -u TMUX -u STY -u ZELLIJ -u SSH_CONNECTION -u ITERM_SESSION_ID -u TERM_PROGRAM -u TERM_PROGRAM_VERSION -u VTE_VERSION -u KITTY_WINDOW_ID -u WT_SESSION TERM=xterm-256color PATH="$T/kit:$PATH" STATUSLINE_TTY="$T/tty" "$@" COLUMNS=112 STATUSLINE_STATE="$T/st" STATUSLINE_PETS="$P" bash "$X" > "$T/o" 2> "$T/e"
  LC_ALL=C grep -q $'\xf4\x8e\xbb\xae' "$T/o" && got=kept; grep -q '_Ga=T,U=1' "$T/tty" && got=sent
  [ "$got" = "$want" ] && [ ! -s "$T/e" ] && [ "$(wc -l < "$T/o")" -eq 6 ] || { ((bad++)); echo "BAD image with $*: $got, not $want $(head -c 160 "$T/e")"; }; }
for x in cat panda bunny redpanda penguin capybara otter; do for ((i = 0; i < 24; i++)); do [ -s "$P/images/$x-$i.png" ] || { ((bad++)); echo "BAD no image $x-$i"; }; done; done
mkdir -p "$T/kit"; printf '#!/bin/sh\n' > "$T/kit/kitten"; chmod +x "$T/kit/kitten"; G='TERM_PROGRAM=ghostty TERM=xterm-ghostty'
if [[ $(uname -s) == MINGW* ]]; then photo drawn $G
else
  photo sent $G; photo kept $G; echo panda > "$P/current"; photo sent $G; echo otter > "$P/current"; photo sent $G; echo cat > "$P/current"
  K="TERM=xterm-kitty"; photo sent KITTY_WINDOW_ID=1 $K; photo kept KITTY_WINDOW_ID=1 $K; photo sent KITTY_WINDOW_ID=2 $K; photo kept KITTY_WINDOW_ID=1 $K; photo drawn TERM=xterm-kitty; photo drawn KITTY_WINDOW_ID=1; rm "$T/kit/kitten"
  type -P kitten > /dev/null || photo drawn KITTY_WINDOW_ID=1 TERM=xterm-kitty
  rm -rf "$T/st/statusline-images"; photo sent TERM_PROGRAM=iTerm.app TERM_PROGRAM_VERSION=3.7.9; photo kept TERM_PROGRAM=iTerm.app TERM_PROGRAM_VERSION=3.10.1; photo kept TERM_PROGRAM=iTerm.app TERM_PROGRAM_VERSION=3.7.3; for x in 3.4.23 3.7 3.7.2; do photo drawn TERM_PROGRAM=iTerm.app TERM_PROGRAM_VERSION=$x; done
  photo drawn TERM_PROGRAM=ghostty; photo drawn $G TMUX=x; photo drawn $G ZELLIJ=0; photo drawn $G SSH_CONNECTION=x; photo drawn TERM_PROGRAM=iTerm.app TERM_PROGRAM_VERSION=3.7.9 STY=x; photo drawn TERM_PROGRAM=vscode TERM=xterm-ghostty
  rm -rf "$T/st/statusline-images"; photo drawn $G STATUSLINE_TTY="$T/no/tty"; : > "$P/pictures"; photo sent $G; rm "$P/pictures"; photo drawn $G; echo tested > "$P/pictures"
fi
if [[ $(uname -s) == MINGW* ]]; then
{ : < /c/Windows/System32/config; } 2> /dev/null || shows real A=1      # for an administrator this is the old console
shows real WT_SESSION=x
k=$T/proc/registry/HKEY_CURRENT_USER/Console/%25%25Startup; mkdir -p "$k"; new10='MINGW64_NT-10.0-19045 version 3' new11='MINGW64_NT-10.0-22631 version 3'
echo "$new10" > "$T/proc/version"; shows drawn STATUSLINE_PROC="$T/proc"; shows real STATUSLINE_PROC="$T/proc" WT_SESSION=x; shows drawn STATUSLINE_PROC="$T/none"
echo "$new11" > "$T/proc/version"; { : < /c/Windows/System32/config; } 2> /dev/null || shows real STATUSLINE_PROC="$T/proc"
printf '{B23D10C0-E52E-411E-9D5B-C09FDF709C7D}\0' > "$k/DelegationTerminal"; shows drawn STATUSLINE_PROC="$T/proc"; shows real STATUSLINE_PROC="$T/proc" WT_SESSION=x
for v in TERM_PROGRAM=mintty 'TERM_PROGRAM=mintty WT_SESSION=x' TERM_PROGRAM=WezTerm TERM_PROGRAM=vscode ALACRITTY_WINDOW_ID=1 TERMINAL_EMULATOR=JetBrains-JediTerm ConEmuPID=1 SSH_CONNECTION=x TERM_PROGRAM=never-heard-of-it; do shows drawn $v; done
else
shows real TERM_PROGRAM=Apple_Terminal; ! grep -q '8;2;' "$T/o" || { ((bad++)); echo 'BAD RGB colours in the Terminal of the Mac'; }
for v in KONSOLE_VERSION=251203 VTE_VERSION=7600 ALACRITTY_WINDOW_ID=1 'TERM_PROGRAM=kgx VTE_VERSION=8400' 'TERM_PROGRAM=tmux VTE_VERSION=7600'; do [[ $OSTYPE == linux* || $v == *kgx* ]] && shows real $v || shows drawn $v; done
for v in A=1 TERM=dumb TERM=xterm TERM=rxvt-unicode-256color TERM_PROGRAM=other TERM_PROGRAM=never-heard-of-it TERM_PROGRAM=tmux TERM_PROGRAM=vscode 'TERM_PROGRAM=vscode VTE_VERSION=7600' 'TERM_PROGRAM=ghostty VTE_VERSION=7600' KITTY_WINDOW_ID=1 'KITTY_WINDOW_ID=1 VTE_VERSION=7600' KONSOLE_VERSION=230805 KONSOLE_VERSION=x 'KONSOLE_VERSION=230805 VTE_VERSION=7600'; do shows drawn $v; done
[[ $OSTYPE == linux* ]] && shows real TERM_PROGRAM=WezTerm || shows drawn TERM_PROGRAM=WezTerm; fi
t=$'\e[39m'; [[ $(uname -s) == MINGW* ]] && t=$'\e[38;5;255m'; ((n++)); grep -qF "$t" "$T/o" || { ((bad++)); echo 'BAD the colour of the text'; }
: > "$P/pictures"; shows real WT_SESSION=x; shows real WT_SESSION=x TERM_PROGRAM=other; shows drawn TERM_PROGRAM=vscode; rm "$P/pictures"
# VS Code: only with the file of the installer, and not its relatives, which have their own settings
echo tested > "$P/pictures"; N=VSCODE_GIT_ASKPASS_NODE; shows drawn TERM_PROGRAM=vscode "$N=/usr/share/code/code"; : > "$P/vscode"
for v in /usr/share/code/code /snap/code/170/usr/share/code/code '/Applications/Visual Studio Code.app/Contents/Frameworks/Code Helper (Plugin).app/Contents/MacOS/Code Helper (Plugin)' 'C:\Users\me\AppData\Local\Programs\Microsoft VS Code\Code.exe'; do shows real TERM_PROGRAM=vscode "$N=$v"; done
for v in /usr/share/cursor/cursor /Applications/Cursor.app/Contents/MacOS/Cursor 'C:\Programs\Microsoft VS Code Insiders\Code - Insiders.exe' ''; do shows drawn TERM_PROGRAM=vscode "$N=$v"; done
# VS Code and WezTerm get the letters with the stronger edges, every other terminal the ones that are quick to draw; both have the same pictures
letters() { LC_ALL=C grep -q $'\xf3\xb2[\x80-\x97]' "$T/o" && echo -n quick; LC_ALL=C grep -q $'\xf3\xb2[\x98-\xae]' "$T/o" && echo -n strong; }
shows real TERM_PROGRAM=vscode "$N=/usr/share/code/code"; [ "$(letters)" = strong ] || { ((bad++)); echo "BAD letters in VS Code: $(letters)"; }
: > "$P/pictures"; shows real WT_SESSION=x; [ "$(letters)" = quick ] || { ((bad++)); echo "BAD letters outside VS Code: $(letters)"; }; echo tested > "$P/pictures"
: > "$P/pictures"; shows real TERM_PROGRAM=WezTerm WT_SESSION=x; [ "$(letters)" = strong ] || { ((bad++)); echo "BAD letters in WezTerm: $(letters)"; }; echo tested > "$P/pictures"
I='C:\Users\me\AppData\Local\Programs\Microsoft VS Code Insiders\Code - Insiders.exe'; shows drawn TERM_PROGRAM=vscode "$N=$I"; mv "$P/vscode" "$P/vscode-insiders"; shows drawn TERM_PROGRAM=vscode "$N=/usr/share/code/code"
for v in "$I" /usr/share/code-insiders/code-insiders '/Applications/Visual Studio Code - Insiders.app/Contents/Frameworks/Code - Insiders Helper (Plugin).app/Contents/MacOS/Code - Insiders Helper (Plugin)'; do shows real TERM_PROGRAM=vscode "$N=$v"; [ "$(letters)" = strong ] || { ((bad++)); echo "BAD letters in Insiders"; }; done; mv "$P/vscode-insiders" "$P/vscode"
for x in cat panda bunny redpanda penguin capybara otter; do [ "$(wc -l < "$P/real/$x.txt")" = "$(wc -l < "$P/real/code/$x.txt")" ] && [ "$(wc -m < "$P/real/$x.txt")" = "$(wc -m < "$P/real/code/$x.txt")" ] || { ((bad++)); echo "BAD the two texts of $x differ"; }; done
shows drawn TERM_PROGRAM=vscode "$N=/usr/share/code/code" SSH_CONNECTION=x; rm "$P/pictures"; shows drawn TERM_PROGRAM=vscode "$N=/usr/share/code/code"; rm "$P/vscode"
rm -rf "$P"; run 'no pets folder' "$new" 112; P=$Q; : > "$T/file"; ST=$T/file run 'state folder cannot be made' "$full" 112
echo "cases $n, bad $bad, bash $BASH_VERSION, $(uname -s)"; rm -rf "$T"
exit $((bad > 0))
