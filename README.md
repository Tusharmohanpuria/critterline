# critterline: a Claude Code status line with a pet

**A fast Claude Code status line with a small animal that reacts to your chat.** See it move: **[critterline.tushar.cloud](https://critterline.tushar.cloud)**

![The seven pets of critterline: cat, panda, bunny, red panda, penguin, capybara and otter](site/social.png)

On the left: context use, cost of this prompt and the session, your real plan limits, git and what Claude is doing now. On the right: a pet with 24 moods, such as thinking, testing, error, waiting for you and sleeping.

## Why

I was getting bored watching the screen while my agents worked. So I put a mascot in the status line that acts and reacts to what is going on: it goes "Hmm..." while Claude thinks, sniffs around during a search, cheers about a commit and takes a nap in a new chat.

Suggestions are welcome: [open an issue](https://github.com/Tusharmohanpuria/critterline/issues). I can't promise updates, but when I have time I will improve it.

## Install

```bash
curl -fsSL https://critterline.tushar.cloud/install.sh | bash
```

On Windows run it in Git Bash. If it ends with "One step left", do that step. Then open a new terminal window and start Claude Code. Run it again to update.

It needs bash 4.3 or newer (on a Mac: `brew install bash`). The installer changes files for your user only: `~/.claude/statusline.sh`, `~/.claude/statusline-pets`, `~/bin/pet`, the `statusLine` setting, seven fonts and, on Windows, the font list of Windows Terminal. Your old status line, `pet` command and settings are copied to `~/.claude/backups` first.

## Change the pet

| In the chat | What it does |
| --- | --- |
| `! ~/bin/pet` | the next one (`back` for the one before) |
| `! ~/bin/pet penguin` | `cat`, `panda`, `bunny`, `redpanda`, `penguin`, `capybara` or `otter` (the otter exists only as a picture) |
| `! ~/bin/pet auto 10 cat panda` | changes by itself every 10 minutes, only these two |
| `! ~/bin/pet blocks` / `pictures` | simple drawings for any terminal, or the real pictures |
| `! ~/bin/pet off` | hides it, the numbers stay |

**With keys:** this Claude Code plugin changes the pet with <kbd>Ctrl</kbd>+<kbd>↑</kbd> and <kbd>Ctrl</kbd>+<kbd>↓</kbd>. The keys can be changed in its settings.

```
/plugin install pet-bar --marketplace Tusharmohanpuria/critterline
```

## What the numbers mean

- **Context:** how much each step reads again. Yellow from 40% of your limit, red from 60%: time for a new session.
- **This prompt, last, session:** cost at API list prices. On a subscription it is not a bill.
- **Cache until:** reply before this time and the next step stays cheap.
- **5h, week:** your plan limits, with the time left until each reset.
- **Today 2% of 10%:** what today used of the weekly limit, next to a fair daily share.
- **Empty by:** when the week runs out at the pace so far. Shown only if that is before the reset.

## Fast and private

- Pure bash. It starts `tail`, now and then a few small tools, and `git` at most every 10 seconds; nothing keeps running between redraws. On a Windows laptop one redraw takes about 0.1 seconds, half of that Git Bash starting. On a Linux server it took about 15 milliseconds.
- It uses no tokens and sends nothing anywhere. The pet reads the end of the chat log on your own computer.
- It saves a few small files in `~/.claude/statusline-state`, readable only by you, and only when a value changed.

## Pictures in the terminal

The pets are colour fonts. They are tested in Windows Terminal 1.25. Linux and macOS start with the simple drawings; try `~/bin/pet pictures` if your terminal shows colour fonts. The VS Code terminal always shows the drawings.

## Remove

Delete the `statusLine` entry in `~/.claude/settings.json`, then `~/.claude/statusline.sh`, `~/.claude/statusline-pets`, `~/.claude/statusline-state`, `~/bin/pet` and the `StatusPet3` fonts.

## Development

`bash test/cases.sh statusline.sh pets` checks the status line with odd input, `bash test/install.sh` the installer. Both run on Windows, Linux and macOS for every change. The plugin: `claude plugin test plugins/pet-bar`.

Do you like it? [Buy me a coffee](https://buymeacoffee.com/tusharmohanpuria).

[MIT licence](LICENSE). Not affiliated with Anthropic.
