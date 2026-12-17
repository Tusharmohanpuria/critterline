# critterline: a Claude Code status line with a pet

**A fast Claude Code status line with a small animal that reacts to your chat.**

[![Tests](https://github.com/Tusharmohanpuria/critterline/actions/workflows/test.yml/badge.svg?branch=main)](https://github.com/Tusharmohanpuria/critterline/actions/workflows/test.yml)
[![Release](https://img.shields.io/github/v/release/Tusharmohanpuria/critterline?color=ff9a3d)](https://github.com/Tusharmohanpuria/critterline/releases)
![Windows, Linux, macOS](https://img.shields.io/badge/runs%20on-Windows%20%7C%20Linux%20%7C%20macOS-24122e)
[![MIT licence](https://img.shields.io/badge/licence-MIT-24122e)](LICENSE)
[![Buy me a coffee](https://img.shields.io/badge/buy%20me%20a%20coffee-FFDD00?logo=buymeacoffee&logoColor=000)](https://buymeacoffee.com/tusharmohanpuria)

![The seven pets of critterline: cat, panda, bunny, red panda, penguin, capybara and otter](site/social.png)

On the left: context use, cost of this prompt and the session, your real plan limits, git and what Claude is doing now. On the right: a pet with 24 moods, such as thinking, testing, error, waiting for you and sleeping.

## Demo

![Demo: the cat thinks, searches, writes, tests, trips over an error and celebrates, then the pet changes to a panda, bunny, red panda, penguin, capybara and otter](site/demo.gif)

**[Try all pets and moods in your browser](https://critterline.tushar.cloud)**

## Why

I was getting bored watching the screen while my agents worked. So I put a mascot in the status line that acts and reacts to what is going on: it goes "Hmm..." while Claude thinks, sniffs around during a search, cheers about a commit and takes a nap in a new chat.

Suggestions are welcome: [open an issue](https://github.com/Tusharmohanpuria/critterline/issues). I can't promise updates, but when I have time I will improve it.

## Install

```bash
curl -fsSL https://critterline.tushar.cloud/install.sh | bash
```

In PowerShell on Windows:

```powershell
irm https://critterline.tushar.cloud/install.ps1 | iex
```

That sets up everything. Then open a new terminal window and start Claude Code. It updates itself once a day; in the chat, `! ~/bin/pet update` does it now and `! ~/bin/pet update off` stops it.

If something does not work, [ask Claude](https://critterline.tushar.cloud/#help).

It needs bash 4.3 or newer (a Mac gets it with [Homebrew](https://brew.sh), the installer does that) and on Windows [Git](https://git-scm.com/downloads/win). The installer changes files for your user only: `~/.claude/statusline.sh`, `~/.claude/statusline-pets`, `~/bin/pet`, the `statusLine` setting, seven fonts, the plugin `pet-bar` with the keys, and the font lists of VS Code's terminal and Windows Terminal. Your old status line, `pet` command and settings are copied to `~/.claude/backups` first.

## Change the pet

| In the chat | What it does |
| --- | --- |
| `! ~/bin/pet` | the next one (`back` for the one before) |
| `! ~/bin/pet penguin` | `cat`, `panda`, `bunny`, `redpanda`, `penguin`, `capybara` or `otter` (the otter exists only as a picture) |
| `! ~/bin/pet auto 10 cat panda` | changes by itself every 10 minutes, only these two |
| `! ~/bin/pet blocks` / `pictures` | simple drawings for any terminal, or the real pictures |
| `! ~/bin/pet off` | hides it, the numbers stay |

**With keys:** this Claude Code plugin changes the pet with <kbd>Alt</kbd>+<kbd>N</kbd> (next) and <kbd>Alt</kbd>+<kbd>L</kbd> (the one before), with Caps Lock on or off. On a Mac, use <kbd>Option</kbd>+<kbd>N</kbd> and <kbd>Option</kbd>+<kbd>L</kbd>. Terminal, iTerm2 and VS Code on a Mac need <kbd>Option</kbd>+<kbd>N</kbd> twice, because the first press waits for a letter. If they send Option as Meta ("Use Option as Meta key" in Terminal, "Esc+" in iTerm2, `terminal.integrated.macOptionIsMeta` in VS Code), once is enough; a keyboard that is not US English may need that setting. In Windows Terminal and most Linux terminals, <kbd>Ctrl</kbd>+<kbd>↑</kbd> and <kbd>Ctrl</kbd>+<kbd>↓</kbd> work too. For keys of your own, type `/plugin configure pet-bar@critterline`, for example `f6`.

```
/plugin install pet-bar --marketplace Tusharmohanpuria/critterline
```

## What the numbers mean

- **Context:** how full the context is. Yellow from 40% of your limit, red from 60%: time for a new session.
- **This prompt, last, session:** cost at API list prices. On a subscription it is not a bill.
- **Cache until:** reply before this time and the next step stays cheap.
- **5h, week:** your plan limits, with the time left until each reset. Claude Code gives these only on a Claude subscription, after the first answer.
- **Today 2% of 10%:** how much of your weekly limit you have used today, next to a fair daily share.
- **Empty by:** when you will reach your weekly limit at your current pace. Shown only if that is before the reset.

## Fast and private

- Pure bash. It starts `tail`, now and then a few small tools, and `git` at most every 10 seconds; nothing keeps running between redraws, apart from the download of a new version. On Windows one redraw takes about 0.1 seconds, half of that Git Bash starting. On an Apple M1 it takes about 20 milliseconds, on Linux about 15.
- It uses no tokens, and your chats stay on your computer: the pet reads the end of the chat log there. Once a day it asks critterline.tushar.cloud and GitHub for the newest version, nothing else. `~/bin/pet update off` stops that.
- It saves a few small files in `~/.claude/statusline-state`, readable only by you, and only when a value changed.

## Pictures in the terminal

The real pictures are on by default in Windows Terminal, the Mac's Terminal, iTerm2 3.7.3 or newer, Ghostty and kitty, and on Linux also in GNOME Terminal, Ptyxis, Xfce Terminal, Alacritty, WezTerm and Konsole 25.12 or newer. VS Code and VS Code Insiders show them too: the installer adds the fonts to the font list of their terminals. Ghostty, kitty and iTerm2 get image files, the others colour fonts. Other terminals, such as Cursor and Git Bash's own window, get simple drawings. To try the pictures anyway: `~/bin/pet pictures`. If you see boxes or an empty space instead of a pet: `~/bin/pet blocks`. Inside tmux, screen or zellij, or over SSH, Ghostty, kitty and iTerm2 show the drawings too.

## Remove

Delete the `statusLine` entry in `~/.claude/settings.json`, then `~/.claude/statusline.sh`, `~/.claude/statusline-pets`, `~/.claude/statusline-state`, `~/bin/pet`, the link `~/.local/bin/pet` and the `StatusPet4` fonts. Take the `StatusPet4` names out of the font lists of Windows Terminal (`font.face`) and VS Code (`terminal.integrated.fontFamily`), and remove the plugin with the keys: `/plugin uninstall pet-bar@critterline`.

## Development

`bash test/cases.sh statusline.sh pets` checks the status line with odd input, `bash test/install.sh` the installer. Both run on Windows, Linux and macOS for every change. The plugin: `claude plugin test plugins/pet-bar`.

## Questions

**What is a good status line for Claude Code?** critterline fits if you want context, cost, plan limits and git ready to use, plus a pet that makes waiting nicer. If you would rather arrange your own widgets, look at [ccstatusline](https://github.com/sirmalloc/ccstatusline). The [status line guide](https://critterline.tushar.cloud/claude-code-status-line/) shows how to write your own.

**Does it use tokens?** No. It runs on your own computer, and your chats stay there.

**The status line does not show up.** Accept the trust prompt for the folder and open a new terminal window. The guide has a list of things to check.

## Support

critterline is free. If it makes your waiting time nicer, you can buy me a coffee, star the repository or [send me an idea](https://github.com/Tusharmohanpuria/critterline/issues).

<a href="https://buymeacoffee.com/tusharmohanpuria"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy me a coffee" height="50"></a>

## Licence

[MIT](LICENSE), made by [Tushar Mohanpuria](https://github.com/Tusharmohanpuria). Not affiliated with Anthropic.
