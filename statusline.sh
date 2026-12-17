#!/usr/bin/env bash
# Status line for Claude Code with a pet that reacts to the chat. Needs bash 4.3+.
# The command `pet` changes the animal, `pet off` hides it. Every program start costs about 150 ms on Windows, so this starts only tail,
# and git at most every 10 s.
# Everything else is bash builtins. STATUSLINE_STATE moves the state files (for tests).
if ((BASH_VERSINFO[0] * 100 + BASH_VERSINFO[1] < 403)); then
  for b in /opt/homebrew/bin/bash /usr/local/bin/bash; do [ -x "$b" ] && [ -z "$STATUSLINE_AGAIN" ] && STATUSLINE_AGAIN=1 exec "$b" "$0"; done
  echo 'The status line needs bash 4.3 or newer (macOS: brew install bash)'; exit 0; fi
ST=${STATUSLINE_STATE:-$HOME/.claude/statusline-state}
x='▎'; for l in C.UTF-8 en_US.UTF-8; do ((${#x} == 1)) || { LC_ALL=$l; } 2>/dev/null; done     # widths are counted in characters
NOW=${EPOCHSECONDS:-$(date +%s)}
umask 077      # what it keeps is for this user only
[ -d "$ST" ] || mkdir -p "$ST" 2>/dev/null
# put FILE NEW OLD: writes a file only when its text changed; with STATUSLINE_REDRAW (the pet-bar mod's key) nothing is written
put() { [ -n "$STATUSLINE_REDRAW" ] || [ "$2" = "$3" ] || { [ -d "${1%/*}" ] || mkdir -p "${1%/*}"; printf '%s\n' "$2" > "$1"; } 2>/dev/null; }
printf -v TODAY '%(%F)T' "$NOW"
IFS= read -r -d '' IN
PETS=${STATUSLINE_PETS:-$HOME/.claude/statusline-pets}; PET=${STATUSLINE_PET:-}                # pictures, one file per animal
[ -z "$PET" ] && [ -f "$PETS/current" ] && read -r PET EVERY POOL < "$PETS/current"; PET=${PET:-cat}
[ "$PET" != auto ] || [[ $EVERY =~ ^[1-9][0-9]{0,3}$ && -n $POOL ]] || EVERY=30 POOL='cat panda bunny redpanda penguin capybara'
if [ "$PET" = auto ]; then   # another one every EVERY minutes: each of them once, in a random order, then a new order
  printf -v SLOT '%(%s)T' -1; read -ra POOL <<< "$POOL"; n=${#POOL[@]}; ((SLOT /= EVERY * 60, RANDOM = SLOT / n))
  for ((i = n - 1; i > 0; i--)); do ((j = RANDOM % (i + 1))); x=${POOL[i]}; POOL[i]=${POOL[j]}; POOL[j]=$x; done
  PET=${POOL[SLOT % n]}; fi
# An administrator window outside Windows Terminal is the old console, which cannot show the picture fonts. Only an
# administrator can read that folder.
OLD=; [ -z "$WT_SESSION" ] && { : < /c/Windows/System32/config; } 2>/dev/null && OLD=1
# The file "pictures" turns the real pictures on. With the word "tested" in it (the installer's choice) only terminals that
# passed the test show them: kitty and Konsole before 25.12 draw the colour fonts as grey shapes, Git Bash's own window and WezTerm on a Mac
# as boxes. Windows Terminal has no name in TERM_PROGRAM, and WT_SESSION is missing when Windows opens it for another program.
WIN=; [[ $OSTYPE == msys* || $OSTYPE == cygwin* ]] && WIN=1      # Git Bash says msys, from bash 5.3 on cygwin
REAL=; [ -f "$PETS/pictures" ] && { read -r REAL < "$PETS/pictures"; REAL=${REAL:-on}; }
# Ghostty, kitty and iTerm2 show image files, without the fonts, but not through tmux, screen or zellij, and not files of another computer. The kitten command came with the kitty version that can do it
IMG=; if [ -n "$REAL" ] && [ -z "$WIN$TMUX$STY$ZELLIJ$SSH_CONNECTION" ] && [ -f "$PETS/images/$PET-0.png" ]; then case $TERM_PROGRAM:$TERM in
  ghostty:xterm-ghostty) IMG=1 ;;
  iTerm.app:*) [[ $TERM_PROGRAM_VERSION =~ ^([0-9]{1,3})\.([0-9]{1,2})(\.([0-9]{1,2}))? ]] && ((BASH_REMATCH[1] * 10000 + 10#${BASH_REMATCH[2]} * 100 + 10#0${BASH_REMATCH[4]} >= 30703)) && IMG=1 ;;      # 3.7.3 repaired the placeholders
  :xterm-kitty | kitty:xterm-kitty) [ -n "$KITTY_WINDOW_ID" ] && type -P kitten > /dev/null && IMG=1 ;; esac; fi
# VS Code shows the fonts after the installer has put them into its settings; then the file "vscode" is there, or "vscode-insiders". Cursor and others also say vscode, but have their own settings
CODE=; if [ "$TERM_PROGRAM" = vscode ] && [ -z "$SSH_CONNECTION" ]; then case $VSCODE_GIT_ASKPASS_NODE in
  *"/Visual Studio Code.app/"* | *[\\/]"Microsoft VS Code"[\\/]* | */share/code/code) CODE=vscode ;;
  *"/Visual Studio Code - Insiders.app/"* | *[\\/]"Microsoft VS Code Insiders"[\\/]* | */share/code-insiders/code-insiders) CODE=vscode-insiders ;; esac
  if [ -n "$CODE" ] && [ -f "$PETS/$CODE" ]; then OLD=; else CODE=; fi; fi
if [ -n "$IMG$CODE" ]; then :
elif [ "$REAL" = tested ] && [ -n "$WIN" ]; then
  if [ -n "$TERM_PROGRAM$ALACRITTY_WINDOW_ID$TERMINAL_EMULATOR$ConEmuPID" ]; then REAL=
  elif [ -z "$WT_SESSION" ]; then [ -z "$SSH_CONNECTION" ] || REAL=   # a window without any name: Windows Terminal from Windows 11 22H2 on, unless the old console is chosen
    { read -r x < "${STATUSLINE_PROC:-/proc}/version"; } 2>/dev/null; [[ $x =~ NT-10\.0-([0-9]+) ]] && ((BASH_REMATCH[1] >= 22621)) || REAL=
    { read -r -d '' x < "${STATUSLINE_PROC:-/proc}/registry/HKEY_CURRENT_USER/Console/%25%25Startup/DelegationTerminal"; } 2>/dev/null
    [[ $x != *[Bb]23[Dd]10[Cc]0-* ]] || REAL=; fi
elif [ "$REAL" = tested ]; then
  case $TERM_PROGRAM in Apple_Terminal | kgx) ;; WezTerm) [[ $OSTYPE == linux* ]] || REAL= ;; '' | tmux) [[ $OSTYPE == linux* && -n $VTE_VERSION$ALACRITTY_WINDOW_ID$KONSOLE_VERSION ]] || REAL= ;; *) REAL= ;; esac
  [ -z "$KITTY_WINDOW_ID" ] && [[ ${KONSOLE_VERSION:-251200} =~ ^[0-9]{6}$ ]] && ((10#${KONSOLE_VERSION:-251200} >= 251200)) || REAL=; fi
PICS=$PETS/$PET.txt; [ -z "$OLD" ] && [ "$TERM_PROGRAM${CODE:+-}" != vscode ] && [ -n "$REAL" ] && [ ! -f "$PETS/blocks-$WT_SESSION" ] && [ -f "$PETS/real/$PET.txt" ] && PICS=$PETS/real/$PET.txt      # real pictures need the StatusPet fonts
# VS Code and WezTerm show the background where a tile ends between two pixels: the same pictures from letters with stronger edges, which cost more to draw
[[ -z $CODE && $TERM_PROGRAM != WezTerm || $PICS != */real/* ]] || [ ! -f "$PETS/real/code/$PET.txt" ] || PICS=$PETS/real/code/$PET.txt
[[ $PICS == */real/* ]] || IMG=
[ "$PET" = off ] || [ -f "$PICS" ] || PICS=$PETS/cat.txt
LOG=; [ -f "$PICS" ] && [[ $IN =~ \"transcript_path\":\ *\"([^\"]+)\" ]] && LOG=${BASH_REMATCH[1]//\\\\/\\}
[ -n "$LOG" ] && [ -f "$LOG" ] && exec 3< <(tail -c 24000 "$LOG" 2>/dev/null) || LOG=
# Claude Code sends compact JSON. A quote inside a text is always escaped, so "key": can only match a real key.
# text from outside must not send commands to the terminal: control characters become blanks, byte by byte in every locale
clean() { local LC_ALL=C; REPLY=${1//[$'\001'-$'\037'$'\177']/ }; REPLY=${REPLY//$'\302'[$'\200'-$'\237']/ }; }
str() { # $1 pattern up to a text value -> REPLY, the text without escapes and control characters
  REPLY=; [[ $IN =~ $1\"(([^\"\\]|\\.)*)\" ]] || return 0
  REPLY=${BASH_REMATCH[1]}; [[ $REPLY == *\\* ]] && printf -v REPLY '%b' "${REPLY//\\\"/\"}"; clean "$REPLY"; }
num() { # $1 pattern up to a number -> REPLY, rounded; with $2 = 100 in hundredths
  REPLY=; [[ $IN =~ $1([0-9]+)(\.([0-9]+))?([eE]-)? ]] || return 0
  local a=${BASH_REMATCH[1]} f=${BASH_REMATCH[3]}000; [ -n "${BASH_REMATCH[4]}" ] && { REPLY=0; return 0; }
  if [ "$2" = 100 ]; then REPLY=$((10#$a * 100 + 10#${f:0:2} + (${f:2:1} >= 5))); else REPLY=$((10#$a + (${f:0:1} >= 5))); fi; }
str '"model":\{[^}]*"display_name":'; MODEL=$REPLY
str '"current_dir":'; DIR=$REPLY
str '"session_name":'; SESSION=$REPLY
str '"session_id":'; SID=$REPLY
if [ -d "$ST/statusline-in" ] && [ -n "$SID" ]; then      # the pet-bar mod draws another pet from this; once a minute is enough
  F="$ST/statusline-in/${SID//[^A-Za-z0-9-]/_}.json"; at=0; [ -f "$F" ] && read -r at < "$F"
  [[ $at =~ ^[0-9]{1,12}$ ]] && ((NOW - at < 60 && NOW >= at)) || put "$F" "$NOW"$'\n'"$IN"
fi
str '"prompt_id":'; PID=$REPLY
str '"effort":\{"level":'; EFFORT=$REPLY
str '"vim":\{"mode":'; VIM=$REPLY
THINK=; [[ $IN == *'"thinking":{"enabled":false'* ]] && THINK=false
num '"context_window_size":'; SIZE=$REPLY
num '"total_input_tokens":'; TOK=$REPLY
num '"five_hour":\{[^}]*"used_percentage":'; W5=$REPLY
num '"five_hour":\{[^}]*"resets_at":'; R5=$REPLY
num '"seven_day":\{[^}]*"used_percentage":'; W7=$REPLY
num '"seven_day":\{[^}]*"resets_at":'; R7=$REPLY
num '"total_cost_usd":' 100; COST=$REPLY
num '"misses":'; MISS=$REPLY
num '"total_lines_added":'; ADDED=$REPLY
num '"total_lines_removed":'; GONE=$REPLY
num '"total_duration_ms":'; SPENT=$REPLY
WARM=; [[ $IN == *'"warm":true'* ]] && { num '"expires_at":'; WARM=$REPLY; }
num '"pr":\{[^}]*"number":'; PR=${REPLY:+#$REPLY}
str '"pr":\{[^}]*"review_state":'; [ -n "$PR" ] && [ -n "$REPLY" ] && PR+=" ${REPLY//_/ }"
: "${MODEL:=?}" "${DIR:=$PWD}" "${SIZE:=0}" "${TOK:=0}" "${COST:=0}" "${MISS:=0}" "${ADDED:=0}" "${GONE:=0}" "${SPENT:=0}"
# a new chat has no limits yet: show the ones another session saw last
SEEN=; if ((TOK == 0)) && [ -z "$W7" ] && [ -f "$ST/usage-now.txt" ]; then
  read -r x a b c < "$ST/usage-now.txt"
  [[ "$x $a $b $c" =~ ^[0-9]+\ [0-9]+\ [0-9]+\ [0-9]+$ ]] && ((c > NOW)) && { W7=$b R7=$c SEEN=1; ((NOW - x < 1800)) && W5=$a; }; fi
# Claude Code compacts at this limit, so the percentage counts against it, not against the model's full window
W=${CLAUDE_CODE_AUTO_COMPACT_WINDOW:-}; [[ $W =~ ^[0-9]+$ ]] && ((W > 0 && W < SIZE)) && SIZE=$W
PCT=0; ((SIZE > 0)) && PCT=$((TOK * 100 / SIZE))

E=$'\033['; RESET="${E}0m"; LABEL="${E}38;5;255m"; CYAN="${E}38;5;39m"; PINK="${E}38;5;213m"; GREY="${E}38;5;240m"
BLUE="${E}38;5;75m"; GITC="${E}1;38;5;51m"; GREEN="${E}38;5;42m"; YELLOW="${E}38;5;221m"; RED="${E}38;5;203m"
# Linux and the Mac often have white terminals: the terminal's own text colour, and a darker yellow and git colour
[ -n "$WIN" ] || LABEL="${E}39m" YELLOW="${E}38;5;172m" GITC="${E}1;38;5;31m"
SEP="$GREY · $RESET"; GUTTER='▎'

short() { # $1 number -> REPLY, like 340k or 1.0m
  if (($1 >= 1000000)); then REPLY="$(($1 / 1000000)).$(($1 % 1000000 / 100000))m"
  elif (($1 >= 1000)); then REPLY="$((($1 + 500) / 1000))k"; else REPLY=$1; fi; }
left() { # $1 time of the reset -> REPLY, like 6d 0h
  local d=$(($1 - NOW)); ((d < 0)) && d=0
  if ((d >= 86400)); then REPLY="$((d / 86400))d $((d % 86400 / 3600))h"
  elif ((d >= 3600)); then REPLY="$((d / 3600))h $((d % 3600 / 60))m"; else REPLY="$((d / 60))m"; fi; }
bar() { # $1 percent, $2 colour, $3 width -> REPLY
  local i n=$(($1 * $3 / 100)) b=$2; ((n > $3)) && n=$3
  for ((i = 0; i < $3; i++)); do ((i == n)) && b+=$GREY; ((i < n)) && b+=█ || b+=░; done; REPLY=$b$RESET; }
level() { if (($1 >= $3)); then REPLY=$RED; elif (($1 >= $2)); then REPLY=$YELLOW; else REPLY=$GREEN; fi; }
money() { # $1 cents -> REPLY, like $1.25 or $840
  if (($1 >= 10000)); then REPLY="\$$(($1 / 100))"; else printf -v REPLY '$%d.%02d' $(($1 / 100)) $(($1 % 100)); fi; }

# cost of this prompt and of the one before: the session's total when the prompt began is kept per session
MONEY=()
if ((COST > 0)); then
  F="$ST/statusline-cost/${SID//[^A-Za-z0-9-]/_}"; p= c0= c1= prev=
  [ -n "$SID" ] && [ -f "$F" ] && read -r p c0 c1 prev < "$F"
  old="$p $c0 $c1 $prev"
  [[ "$c0 $c1 $prev" =~ ^[0-9]+\ [0-9]+\ [0-9]+$ ]] || { p=$PID c0=$COST c1=$COST prev=0; }
  ((COST < c1)) && c0=0 c1=0 prev=0                         # /clear starts the total again
  [ "$p" != "$PID" ] && { prev=$((c1 - c0)); p=$PID c0=$c1; }
  if [ -n "$SID$PID" ]; then
    put "$F" "${p:--} $c0 $COST $prev" "$old"
    money $((COST - c0)); x="${LABEL}This prompt $YELLOW$REPLY$RESET"
    ((prev > 0)) && { money "$prev"; x+="$LABEL, last $REPLY$RESET"; }; MONEY+=("$x")
  fi
  money "$COST"; MONEY+=("${LABEL}session $REPLY$RESET")
else MONEY=("${LABEL}This prompt $YELLOW\$0.00$RESET" "${LABEL}session \$0.00$RESET"); fi

# git, kept for 10 seconds per folder
GIT=; CACHE="$ST/statusline-git/${DIR//[^A-Za-z0-9]/_}"; at=0
[ -f "$CACHE" ] && { read -r at; read -r GIT; } < "$CACHE"
if [[ ! $at =~ ^[0-9]+$ ]] || ((NOW - at >= 10)); then
  b= s=0 m=0 u=0 GIT= safe=1 end= off=()
  # a repository must not start a program: no file watcher, no fetching, and every filter program of the user (like
  # git-lfs) is off for this call; with filters of its own, or when the settings can't be read, only the branch is shown
  while IFS= read -r -d '' x; do
    [ "$x" = end ] && { end=1; break; }
    IFS= read -r -d '' rest || break
    [[ $rest == filter.* ]] || continue
    if [[ $x == local || $x == worktree || $rest == *=* ]]; then safe=
    elif [[ $rest == *.required ]]; then off+=(-c "$rest=false"); else off+=(-c "$rest="); fi
  done < <(git -C "$DIR" config -z --show-scope --name-only --list 2>/dev/null && printf 'end\0')
  [ -n "$end" ] || safe=
  while read -r a x rest; do case $a in
    '#') [ "$x" = branch.head ] && clean "$rest" && b=$REPLY ;;
    1 | 2 | u) [ "${x:0:1}" != . ] && ((s++)); [ "${x:1:1}" != . ] && ((m++)) ;;
    '?') ((u++)) ;; esac
  done < <(if [ -n "$safe" ]; then GIT_NO_LAZY_FETCH=1 GIT_ALLOW_PROTOCOL=none git "${off[@]}" -c core.fsmonitor=false -c safe.bareRepository=explicit --no-optional-locks -C "$DIR" status --porcelain=v2 --branch --ignore-submodules=dirty
    else echo "# branch.head $(git -C "$DIR" symbolic-ref --short HEAD)"; fi 2>/dev/null)
  if [ -n "$b" ]; then GIT=$b; ((s)) && GIT+=" +$s"; ((m)) && GIT+=" ~$m"; ((u)) && GIT+=" ?$u"; fi
  put "$CACHE" "$NOW"$'\n'"$GIT"
fi

# weekly use: an idle session can show an old number, so the highest of this week counts; also what today used
DAY=()
if [ -n "$W7" ] && [ -n "$R7" ]; then
  day= rs=0 from= last=
  [ -f "$ST/usage-day.txt" ] && read -r day rs from last < "$ST/usage-day.txt"
  old="$day $rs $from $last"
  [[ "$rs $from $last" =~ ^[0-9]+\ [0-9]+\ [0-9]+$ ]] || { day=$TODAY rs=$R7 from=$W7 last=$W7 old=; }
  if ((R7 > rs + 3600)); then day=$TODAY rs=$R7 from=0 last=$W7      # a new week
  elif ((R7 < rs - 3600 || W7 < last)); then W7=$last R7=$rs; fi     # an old number
  if [ "$day" != "$TODAY" ] && [ -z "$STATUSLINE_REDRAW" ]; then day=$TODAY from=$last      # once a day: forget sessions older than two weeks
    find "$ST/statusline-in" "$ST/statusline-images" "$ST/statusline-cost" "$ST/statusline-git" "$ST/statusline-bg" -type f -mtime +14 -delete > /dev/null 2>&1 &
  fi
  last=$W7
  put "$ST/usage-day.txt" "$day $rs $from $last" "$old"
  # the last known limits: a new chat shows these (time, 5-hour %, weekly %, weekly reset)
  if [ -z "$SEEN" ]; then at=0 old=; [ -f "$ST/usage-now.txt" ] && read -r at old < "$ST/usage-now.txt"
    [[ $at =~ ^[0-9]{1,12}$ ]] && ((NOW - at < 60 && NOW >= at)) && [ "$old" = "${W5:-0} $W7 $R7" ] || put "$ST/usage-now.txt" "$NOW ${W5:-0} $W7 $R7"; fi
  used=$((W7 - from)); days=$(((R7 - NOW + 86399) / 86400)); ((days < 1)) && days=1
  share=$(((100 - from) / days)); ((share < 1)) && share=1
  OVER=0; ((used >= share)) && OVER=1
  level $used $((share * 7 / 10 + 1)) $share; DAY=("${LABEL}Today $REPLY$used%$RESET$LABEL of $share%$RESET")
  # at the pace since the week began: the day and hour the limit runs out, if that is before the reset
  gone=$((604800 - R7 + NOW))
  if ((gone >= 21600 && W7 > 0)); then
    end=$((NOW + gone * (100 - W7) / W7)); ((end < R7)) && { printf -v x '%(%a %H:%M)T' "$end"; DAY+=("${YELLOW}empty by $x$RESET"); }
  fi
fi

# the pet: the last lines of the chat log say what Claude does, what went wrong and what the user wrote last.
# Line by line from the end: one search through the whole text takes bash most of a second.
read_chat() {
  local LC_ALL=C IFS=$'\n' T= line i; local -a lines; state= tool= cmd= said= failed= doing=
  IFS= read -r -N 24000 -u 3 T; exec 3<&-
  # a task in the background leaves its number in the log; from then on it is worth looking for at the end of a turn
  [ "$bg" = 1 ] || [[ $T != *'"backgroundTaskId":"'* && $T != *'"status":"async_launched"'* ]] || { put "$BG" 1; bg=1; }
  set -f; lines=($T); set +f
  # the last line with a time: as long as it is the same one, the number of tasks is the same as well
  [ "$bg" = 1 ] && for ((i = ${#lines[@]} - 1; i >= 0; i--)); do [[ ${lines[i]} =~ \"timestamp\":\"([0-9TZ:.-]+)\" ]] && { last=${#lines[i]}:${BASH_REMATCH[1]}; break; }; done
  for ((i = ${#lines[@]} - 1; i >= 0; i--)); do line=${lines[i]}
    # copies of earlier steps, which newer versions of Claude Code write down too; the first line can be the end of one
    [[ $line == '{"type":"api-request'* ]] || { ((i == 0)) && [[ $line != "{"* && $line == *'"type":"tool_'* ]]; } && continue
    if [[ $line == *'"type":"tool_use"'* ]]; then
      [ -n "$state" ] && [ "$state" != work ] && break
      [ -z "$state" ] && { state=work
        [[ $line =~ \"type\":\"tool_use\",[^{]*\"name\":\"([^\"]+)\" ]] && tool=${BASH_REMATCH[1]}
        [[ $line =~ \"command\":\"([^\"]*) ]] && cmd=${BASH_REMATCH[1]}
        [[ $line =~ \"description\":\"([^\"\\]*) ]] && doing=${BASH_REMATCH[1]}; }
    elif [[ $line == *'"type":"tool_result"'* ]]; then
      [ -z "$failed" ] && { failed=0; [[ $line == *'"is_error":true'* ]] && failed=1; }
      [ "$state" = work ] && break
    elif [[ $line == *'"stop_reason":"end_turn"'* ]]; then state=${state:-rest}; break
    elif [[ $line == *'"type":"user","message"'* ]]; then state=${state:-think}
    elif [ -z "$said" ] && [[ $line =~ \"lastPrompt\":\"([^\"]*) ]]; then said=${BASH_REMATCH[1],,}; fi
  done; }
# how many tasks in the background have started and not ended -> TASKS
count_tasks() {
  local x; local -A open=()
  while IFS= read -r x; do case $x in
    '"backgroundTaskId":"'* | '"async_launched","agentId":"'*) x=${x%\"}; open[${x##*\"}]=1 ;;
    *) x=${x%%</*}; x=${x##*[> ]}; unset "open[$x]" ;; esac
  done < <(tail -c 4000000 "$LOG" 2>/dev/null | LC_ALL=C grep -oE '"backgroundTaskId":"[A-Za-z0-9_-]+"|"async_launched","agentId":"[A-Za-z0-9_-]+"|<task-id>[A-Za-z0-9_-]+</task-id>|stopped task: [A-Za-z0-9_-]+')
  TASKS=${#open[@]}; }
CAT=
if [ -f "$PICS" ]; then
  TASKS=0 bg= seen= n= last= BG=$ST/statusline-bg/${SID//[^A-Za-z0-9-]/_}; [ -f "$BG" ] && read -r bg n seen < "$BG"
  [ -n "$LOG" ] && read_chat; [ "$state" = rest ] && [ "$bg" = 1 ] && {
    if [ -n "$last" ] && [ "$seen" = "$last" ] && [[ $n =~ ^[0-9]{1,4}$ ]]; then TASKS=$n; else count_tasks; ((TASKS)) && put "$BG" "1 $TASKS $last" || put "$BG" 0; fi; }
  feel() { MOOD=$1 CATC=$2 SAY=${3^}; }                                  # which picture, colour, words
  feel 0 $CYAN 'hmm...'; [ -z "$state" ] && ((TOK == 0)) && feel 20 $BLUE 'sleeping...'      # a new chat
  case $state in
    rest) # what the user wrote comes first, then the warnings
      if [[ $said =~ thank|great|awesome|perfect|love|nice|good\ job ]]; then feel 17 $PINK 'yay! <3'
      elif [[ $said =~ good\ night|(go|going)\ to\ sleep ]]; then feel 20 $BLUE 'good night, zzz'
      elif [[ $said =~ wrong|not\ work|broken|\ bad|ugly|shit|still\ (not|fail) ]]; then feel 18 $YELLOW 'sorry! better now?'
      elif [[ $said =~ ^(hi|hey|hello|good\ morning)($|[^a-z]) ]]; then feel 19 $GREEN 'hello!'
      elif ((TASKS)); then feel 13 $CYAN "$TASKS still running"
      elif ((${OVER:-0})); then feel 23 $RED "over today's share"
      elif ((PCT >= 60)); then feel 22 $YELLOW 'so full... new session?'
      elif ((COST - ${c0:-$COST} >= 500)); then feel 21 $YELLOW 'that was pricey!'
      else feel 16 $GREEN 'done!'; fi ;;
    work) if ((${failed:-0})); then feel 15 $YELLOW 'oops, trying again'; else
      case $tool in
        Bash | PowerShell)
          if [[ $cmd =~ git\ push|pr\ merge|deploy ]]; then feel 5 $CYAN 'shipping it!'
          elif [[ $cmd =~ git\ [^\;\&]*commit ]]; then feel 4 $CYAN 'saved it!'
          elif [[ $cmd =~ test|coverage ]]; then feel 2 $CYAN 'testing...'
          elif [[ $cmd =~ build|install|docker ]]; then feel 3 $CYAN 'building...'
          elif [[ $cmd =~ ssh|curl ]]; then feel 6 $CYAN 'calling the server'
          else feel 1 $CYAN 'running...'; fi ;;
        Read | LSP) feel 7 $CYAN 'reading...' ;;
        Grep | Glob | ToolSearch) feel 8 $CYAN 'sniffing around...' ;;
        Edit | Write | NotebookEdit) feel 9 $CYAN 'writing...' ;;
        Agent | Workflow | SendMessage) feel 10 $CYAN 'calling helpers' ;;
        Skill | Todo* | Task[CUGL]* | *PlanMode) feel 12 $CYAN 'planning...' ;;
        Monitor | ScheduleWakeup | Cron* | TaskOutput) feel 13 $CYAN 'waiting...' ;;
        AskUserQuestion) feel 14 $PINK 'I need you!' ;;
        Web* | mcp__*) feel 11 $CYAN 'exploring...' ;;
        *) feel 1 $CYAN 'working...' ;;
      esac; fi ;;
  esac
  CAT=1
fi

NBSP=$'\xc2\xa0'
# pieces of the six lines, the most important first: what doesn't fit in the window is left out from the end
NAME=${DIR##*[/\\]}; NAME=${NAME:-$DIR}
A1=("${E}1m${CYAN}[$MODEL]$RESET")                                                    # which Claude
[ -n "$EFFORT" ] && A1+=("${LABEL}effort$RESET $PINK$EFFORT$RESET")
[ -n "$SESSION" ] && A1+=("$BLUE$SESSION$RESET")
((SPENT >= 60000)) && left $((NOW + SPENT / 1000)) && A1+=("${LABEL}open for $REPLY$RESET")
[ "$THINK" = false ] && A1+=("${LABEL}think off$RESET")
[ -n "$VIM" ] && A1+=("${LABEL}mode $VIM$RESET")

A2=("$LABEL$NAME$RESET")                                                              # where
[ -n "$GIT" ] && A2+=("$GITC$GIT$RESET")
[ -n "$PR" ] && A2+=("${BLUE}PR $PR$RESET")
((ADDED + GONE > 0)) && A2+=("${LABEL}lines $GREEN+$ADDED $RED-$GONE$RESET")

# what each step reads again; yellow from 40% of your limit, red from 60%
level $PCT 40 60; C=$REPLY; bar $PCT $C 20; BAR=$REPLY
short "$TOK"; x=$REPLY; short "$SIZE"
A3=("${LABEL}Context$RESET $BAR $C$PCT%$RESET $LABEL$x of $REPLY$RESET")
if ((PCT >= 60)); then A3+=("${RED}big: start a new session soon$RESET")
elif ((SIZE > 0)); then short $((SIZE * 60 / 100 - TOK)); A3+=("${LABEL}good for $REPLY more$RESET"); fi

A4=("${MONEY[@]}")                                                                          # money and the cache
# after this time the next step stores the whole conversation again, which costs more
[ -n "$WARM" ] && { printf -v x '%(%H:%M)T' "$WARM"; A4+=("${LABEL}cache until $x$RESET"); }
((MISS > 0)) && A4+=("${YELLOW}cache misses $MISS$RESET")

A5=() A6=()                                                                                 # limits
[ -n "$W5" ] && { level "$W5" 70 90; x=$REPLY; bar "$W5" $x 10; x="${LABEL}5h$RESET $REPLY $x$W5%$RESET"
  [ -n "$R5" ] && left "$R5" && x+="$LABEL, $REPLY left$RESET"; A5+=("$x"); }
[ -n "$W7" ] && { level "$W7" 70 90; x=$REPLY; bar "$W7" $x 10; x="${LABEL}week$RESET $REPLY $x$W7%$RESET"
  [ -n "$R7" ] && left "$R7" && x+="$LABEL, $REPLY left$RESET"; A5+=("$x"); A6+=("${DAY[@]}"); }
N6=${#A6[@]}
[ -n "$doing" ] && { clean "$doing"; x=$REPLY; ((${#x} > 60)) && x="${x:0:57}..."; A6+=("${LABEL}now: $x$RESET"); }

shopt -s extglob
fit() { # $1 width, $2 how many pieces must stay, pieces... -> REPLY, its width in LEN; fails if those don't fit
  local max=$1 must=$2 x i=0; shift 2; REPLY= LEN=2
  for x; do local bare=${x//"$E"*([0-9;])m/}; local w=$((${#bare} + (i ? 3 : 0)))
    ((LEN + w > max)) && { ((i >= must)); return; }
    REPLY+="${REPLY:+$SEP}$x"; ((LEN += w, ++i)); done; }
# Claude Code uses 4 columns itself, and drops the lower lines if one is too wide
WIDE=$((${COLUMNS:-0} - 4)); ((WIDE > 0)) || WIDE=150
C1=$CYAN C2=$BLUE C3=$C C4=$YELLOW C5=$PINK C6=$PINK
MUST=(0 1 1 1 1 ${#A5[@]} $N6)
lines() { # $1 width, $2 what the words take from line ROW, $3 = 0 if pieces may go missing -> T, W: the lines and their widths
  local i w; T=() W=()
  for i in 1 2 3 4 5 6; do local -n A=A$i CB=C$i
    ((${#A[@]})) || { [ "$3" = 0 ] && continue; }
    w=$1; ((i == ROW)) && w=$(($1 - $2))
    fit $w $((${#A[@]} && $3 ? MUST[i] : 0)) "${A[@]}" || return 1
    T+=("$CB$GUTTER$RESET $REPLY") W+=($LEN); done; }
if [ -n "$CAT" ] && [ -n "$IMG" ]; then      # send the image to the terminal itself, because Claude Code lets only text through
  i=0; for x in cat panda bunny redpanda penguin capybara otter; do [ "$x" = "$PET" ] && break; ((++i)); done; PICID=$((80 + i * 24 + MOOD))
  # one chat can be open in two windows, and each needs the image: without a number for the window, the process of Claude Code counts.
  # On Linux that is one step further up, behind a shell without a terminal
  PANE=$KITTY_WINDOW_ID$ITERM_SESSION_ID
  [ -n "$PANE" ] || { PANE=$PPID; { read -r x < "/proc/$PPID/stat"; } 2> /dev/null && [[ ${x##*') '} =~ ^[A-Za-z]\ ([0-9]+)\ -?[0-9]+\ -?[0-9]+\ 0\  ]] && PANE=${BASH_REMATCH[1]}; }
  F=$SID-$PANE F=$ST/statusline-images/${F//[^A-Za-z0-9-]/_}; x= at=0; [ -f "$F" ] && read -r x at < "$F"
  if [ -z "$SID" ] || [ "$x" != "$PICID" ] || ((NOW - ${at:-0} >= 10)); then      # again after 10 s, in case the terminal was cleared
    mapfile -t -s $((MOOD * 7)) -n 1 PIC < "$PICS"; TTY=${STATUSLINE_TTY:-} p=$PPID
    for i in 1 2 3 4; do [ -z "$TTY" ] && [ -n "$p" ] || break; read -r p x <<< "$(ps -o ppid= -o tty= -p "$p" 2> /dev/null)"; [[ ${x:-?} == '?'* ]] || TTY=/dev/$x; done
    x=$(printf %s "$PETS/images/$PET-$MOOD.png" | base64 2> /dev/null); x=${x//$'\n'/}
    if [ -n "$TTY" ] && [ -n "$x" ] && { printf '%s_Ga=T,U=1,i=%d,f=100,t=f,c=%d,r=5,q=2;%s%s\\' $'\e' "$PICID" "${PIC[0]}" "$x" $'\e' > "$TTY"; } 2> /dev/null; then [ -z "$SID" ] || put "$F" "$PICID $NOW"
    else IMG= PICS=$PETS/$PET.txt; [ -f "$PICS" ] || PICS=$PETS/cat.txt; fi
  fi
fi
if [ -n "$CAT" ]; then   # each mood in the file: its width, then 6 lines
  mapfile -t -s $((MOOD * 7)) -n 7 PIC < "$PICS"; PW=${PIC[0]}
  if [ -n "$IMG" ]; then      # placeholders: a character with marks for its row and column, the image's number is the colour
    MARK=($'\xcc\x85' $'\xcc\x8d' $'\xcc\x8e' $'\xcc\x90' $'\xcc\x92' $'\xcc\xbd' $'\xcc\xbe' $'\xcc\xbf' $'\xcd\x86' $'\xcd\x8a' $'\xcd\x8b' $'\xcd\x8c' $'\xcd\x90' $'\xcd\x91' $'\xcd\x92' $'\xcd\x97' $'\xcd\x9b' $'\xcd\xa3' $'\xcd\xa4' $'\xcd\xa5' $'\xcd\xa6' $'\xcd\xa7' $'\xcd\xa8' $'\xcd\xa9')
    for i in 0 1 2 3 4; do x="${E}38;5;${PICID}m"; for ((j = 0; j < PW; j++)); do x+=$'\xf4\x8e\xbb\xae'${MARK[i]}${MARK[j]}; done; PIC[i + 1]=$x; done; PIC[6]="$NBSP $NBSP"; fi
  LW=$((${#SAY} + 4)) ROW=1 SIDE=0 ENDS=${PIC[6]}                              # simple drawings: the words stand left of line 1
  [[ $ENDS == "~"* ]] || { ROW=6 SIDE=$((LW > PW ? (LW - PW) / 2 : 0)) LW=$((LW > PW ? LW - PW - SIDE : 0)); }      # real pictures: 5 lines high, the words centred below
  lines $((WIDE - PW - SIDE - 2)) $LW 1 || CAT=                                # only if the important pieces leave room
fi
# Once a day `pet update` looks for a new version, in the background. The file "version" is only there after an installation from the website
if [ -f "$PETS/version" ] && [ -z "$STATUSLINE_REDRAW" ]; then
  x=; { read -r x < "$PETS/update"; } 2>/dev/null
  if [ "$x" != off ] && ! { [[ $x =~ ^[0-9]{1,11}$ ]] && ((10#$x > NOW && 10#$x < NOW + 172800)); } && { echo $((NOW + 86400)) > "$PETS/update"; } 2>/dev/null; then
    bash "$HOME/bin/pet" update auto < /dev/null > "$PETS/update.log" 2>&1 & fi
fi
if [ -z "$CAT" ]; then lines $WIDE 0 0; printf '%s\n' "${T[@]}"; exit 0; fi

# a line of the picture is made of parts: ~, the letter of the colour, the letter of the one behind (. is none), the characters
declare -A K=([a]=231 [b]=208 [c]=234 [d]=240 [e]=250 [f]=217 [g]=245 [h]=167 [i]=209 [j]=179 [k]=214 [l]=211 [m]=220 [n]=130 [o]=68 [p]=94 [q]=71 [r]=80 [s]=111 [t]=66 [u]=255 [v]=203 [w]=222 [x]=236 [y]=25 [z]=173 [A]=239)
((NOW % 6 == 0)) && PIC=("${PIC[@]//●/-}")                              # a blink
at=$((WIDE - PW - SIDE)) PAD=; ((at > 0)) && printf -v PAD '%*s' "$at" '' && PAD=${PAD// /$NBSP}                                                  # at the right edge of the window
for i in 0 1 2 3 4 5; do
  [[ ${PIC[i + 1]} == "~"* ]] || { CAT[i]=$RESET${PIC[i + 1]// /$NBSP}; continue; }      # letters of the picture font
  IFS='~' read -r -a parts <<< "${PIC[i + 1]}"; x=
  for p in "${parts[@]:1}"; do a=${p:0:1} b=${p:1:1} c="${E}0"
    [ "$a" = . ] || c+=";1;38;5;${K[$a]}"; [ "$b" = . ] || c+=";48;5;${K[$b]}"
    x+="${c}m${p:2}"; done
  CAT[i]=${x// /$NBSP}$RESET; done
if ((ROW == 1)); then T+=("") W+=(0); T[0]+=${PAD:W + ${#SAY} + 4}$CATC\"$SAY\"$RESET$NBSP$NBSP W[0]=$at
else   # a label like the ones on the sticker sheets: dark brown on cream, round ends, centred below the picture
  x='2;253;231;196' p='2;58;34;24'; [ "$TERM_PROGRAM" != Apple_Terminal ] || x='5;223' p='5;235'      # the Mac's Terminal knows only 256 colours
  CAT[5]="${E}38;${x}m${ENDS% *}${E}1;38;$p;48;${x}m$NBSP${SAY// /$NBSP}$NBSP$RESET${E}38;${x}m${ENDS#* }$RESET"
  W[5]=$((W[5] + LW)); ((LW)) || CAT[5]=${PAD:0:(PW - ${#SAY} - 4) / 2}${CAT[5]}
fi
OUT=; for i in 0 1 2 3 4 5; do OUT+=${T[i]}${PAD:W[i]}${CAT[i]}$'\n'; done
printf %s "$OUT"
# the pet-bar mod shows this at once when the next chat opens, until the first real line is there. Without WT_SESSION the
# next window may be the old console, so there only the simple drawings are kept.
((TOK == 0)) && [[ -n $WT_SESSION || $PICS != */real/* ]] && put "$ST/statusline-new-${WT_SESSION:+tab}.txt" "$COLUMNS"$'\n'"${OUT%$'\n'}"
exit 0
