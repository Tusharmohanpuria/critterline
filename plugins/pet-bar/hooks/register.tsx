import { atom, read, update } from 'claude-code'
import type { Register } from 'claude-code'

const fresh = atom({ plugin: 'pet-bar', key: 'fresh' } as const, null)

const GREY = '#8a94a6'
const BLUE = '#5fafff'

/** One part of the line under the prompt: its words and its colour. A part it does not know stays as it is, in grey. */
export const part = (text: string): { text: string; color: string; isBold?: boolean } => {
  const mode = /^\W*(.+?) on\b(.*)$/.exec(text)
  if (mode && /mode|edits|permissions|ask/i.test(mode[1]!)) {
    const name = mode[1]!
    const color = /bypass|don.?t ask/i.test(name) ? '#ff5f5f' : /auto/i.test(name) ? '#ffd75f' : /plan/i.test(name) ? '#5fd7af' : '#af87ff'
    return { text: name[0]!.toUpperCase() + name.slice(1) + mode[2], color, isBold: true }
  }
  if (/^esc to interrupt$/i.test(text)) return { text: 'Esc to stop', color: GREY }
  if (/^↓ to manage$/.test(text)) return { text: '↓ Manage', color: GREY }
  if (/^\W*\d+ /.test(text)) return { text, color: BLUE }
  if (text.startsWith('⧉')) return { text: text.slice(1).trim(), color: '#ff87d7' }
  return { text, color: GREY }
}

/** The status line made for one window width, moved to another: the gap before the pet grows or shrinks on every line. */
export const moved = (text: string, by: number): string => {
  if (by === 0) return text
  const lines = text.split('\n').map(line => {
    const gap = (line.match(/\u00a0+/g) ?? []).reduce((a, b) => (b.length > a.length ? b : a), '')
    if (gap.length < 3 || gap.length + by < 1) return null
    return line.replace(gap, '\u00a0'.repeat(gap.length + by))
  })
  return lines.includes(null) ? text : lines.join('\n')
}

const lastNewChat = async ($: any): Promise<ReturnType<typeof kept>> => {
  try {
    const home = (await $.env.get('HOME')) ?? (await $.env.get('USERPROFILE'))
    return kept(await $.fs.read(`${home}/.claude/statusline-state/statusline-new-${(await $.env.get('WT_SESSION')) ? 'tab' : ''}.txt`))
  } catch {
    return null // the first chat ever: nothing kept yet
  }
}

type Tools = {
  bashes: () => Promise<string[]>
  session: () => Promise<string>
  run: (argv: string[]) => Promise<{ exitCode: number; stdout: string; stderr: string }>
  draw: (text: string) => Promise<unknown>
  say: (text: string) => void
}

const SCRIPT = '"$HOME/bin/pet" $2 >&2 && { read -r _; STATUSLINE_REDRAW=1 bash "$HOME/.claude/statusline.sh"; } < "$HOME/.claude/statusline-state/statusline-in/$1.json"'

/** Runs `pet` or `pet back`, then draws the status line again from what Claude Code sent a moment ago. */
export const nextPet = async (t: Tools, way: '' | 'back' = ''): Promise<void> => {
  try {
    const [first, ...others] = await t.bashes()
    const start = async (bash: string) => t.run([bash, '-c', SCRIPT, 'pet-bar', await t.session(), way])
    let going = start(first!)
    for (const bash of others) going = going.catch(() => start(bash)) // not there: the next place
    const ran = await going
    if (ran.exitCode === 0 && ran.stdout) await t.draw(ran.stdout.trimEnd())
    t.say(ran.stderr.trim().split('\n').pop() || 'The pet did not change')
  } catch (err) {
    t.say(`The pet did not change: ${String(err)}`)
  }
}

/** The key as the engine spells it: small letters, one space between the two keys of a pair, `alt` for a Mac's Option. */
export const spelled = (key: unknown): string => String(key ?? '').trim().toLowerCase().replace(/\s+/g, ' ').replace(/ ?\+ ?/g, '+').replace(/\b(option|opt|meta)\+/g, 'alt+').replace(/\bcontrol\+/g, 'ctrl+')

/** Whether a terminal can send it: with Cmd or a typing mistake in front, the key is off, so that it does not count without. */
const usable = (key: string): boolean => key.includes(' ') || (key !== '' && key.split('+').slice(0, -1).every(held => ['ctrl', 'alt', 'shift'].includes(held)))

type Press = { key: string; ctrl?: true; shift?: true; meta?: true }

/** Whether a pressed key is the one in the setting, such as `ctrl+up`, `alt+n`, `f6` or the pair `ctrl+x n`. `anyCase`: a letter counts with Shift or Caps Lock too. */
export const isKey = (setting: string, e: Press, anyCase = false): boolean => {
  if (setting.includes(' ')) return e.key.toLowerCase() === setting
  const held = setting.split('+')
  const key = held.pop()!
  const shift = held.includes('shift')
  return e.key.toLowerCase() === key && !!e.ctrl === held.includes('ctrl') && !!e.meta === held.includes('alt') && (!!e.shift === shift || (anyCase && !shift && /^[a-z]$/.test(key)))
}

/** What a Mac types for Option and a letter, unless its terminal sends Option as Alt. The first Option+N waits for a letter there, the second one types this. */
const SIGNS: Record<string, string> = { '\u02dc': 'alt+n', '\u00ac': 'alt+l' }

/** What the engine has to ask for, so that only these presses wait for the plugin and typing does not. */
export const asked = (setting: string) => {
  const held = setting.includes(' ') ? [] : setting.split('+')
  const key = held.pop() ?? setting
  return { component: 'Prompt' as const, key: /^[a-z]$/.test(key) ? [key, key.toUpperCase()] : [key], ...(held.includes('ctrl') && { ctrl: true as const }), ...(held.includes('alt') && { meta: true as const }), ...(held.includes('shift') && { shift: true as const }) }
}

const cells = (text: string): number => [...text.replace(/\x1b\[[0-9;]*m/g, '')].length

/** The line on screen with only the pet taken from a new drawing: the numbers stay as they are. */
export const swapped = (old: string, drawn: string): string => {
  const cut = (line: string) => {
    const gap = (line.match(/\u00a0+/g) ?? []).reduce((a, b) => (b.length > a.length ? b : a), '')
    const at = line.indexOf(gap)
    return gap.length < 3 ? null : { left: line.slice(0, at), right: line.slice(at + gap.length) }
  }
  const before = old.split('\n')
  const lines = drawn.split('\n').map((line, i) => {
    const a = cut(before[i] ?? '')
    const b = cut(line)
    const gap = a && b ? cells(line) - cells(a.left) - cells(b.right) : 0
    return gap < 1 ? null : a!.left + '\u00a0'.repeat(gap) + b!.right
  })
  return lines.includes(null) ? drawn : lines.join('\n')
}

/** What the status line script kept for the next new chat: the window width it was made for, then the lines. */
export const kept = (file: string): { text: string; columns: number } | null => {
  const [first = '', ...lines] = file.trimEnd().split('\n')
  return /^[0-9]+$/.test(first) && lines.length > 1 ? { text: lines.join('\n'), columns: Number(first) - 4 } : null
}

export const register: Register = (on, options) => {
  let shown = ''
  let columns = 0
  let early: ReturnType<typeof kept> | undefined // shown until the first real line is there
  let made = { text: '', columns: 0 } // the line on screen and the window width it was made for

  on('ui.render', { component: 'PromptHint' }, ($, e, next) => {
    const { hint, isDraft, isShellMode } = e.props
    if (e.surface !== 'terminal' || isShellMode || isDraft || !hint.includes(' · ') || hint.startsWith('(')) return next(e) // '(': the engine drew the mode itself
    const { Box, Text } = $.ui.resolve(e)
    return (
      <Box>
        <Text wrap="truncate">
          {hint.split(' · ').map(part).flatMap((p, i) => [
            i > 0 ? <Text color="#4e5a70"> · </Text> : '',
            <Text color={p.color} bold={p.isBold === true}>{p.text}</Text>,
          ])}
        </Text>
      </Box>
    )
  })

  on('ui.render', { component: 'StatusLine' }, async ($, e, next) => {
    const now = await read($, fresh)
    if (!e.props.text && !shown && early === undefined) early = await lastNewChat($)
    shown = e.props.text ?? ''
    columns = e.props.columns
    const text = now && now.instead === shown ? now.text : shown
    if (!text && early) return next({ ...e, props: { ...e.props, text: moved(early.text, columns - early.columns) } })
    if (text !== made.text) made = { text, columns }
    const fitted = moved(text, columns - made.columns)
    return fitted === shown ? next(e) : next({ ...e, props: { ...e.props, text: fitted } })
  })

  // the next pet or the one before: the key is taken at once, the work goes on behind it
  // a Mac and VS Code keep ctrl+up and ctrl+down for themselves, so with those two a letter with Alt works as well; the pair is for a Mac whose Option key types signs
  const [next, back] = [spelled(options.nextPetKey), spelled(options.previousPetKey)]
  const all = (key: string, other: string, usual: string, ...more: string[]) => (key === usual ? [key, ...more.filter(one => one !== other)] : [key]).filter(usable)
  const keys = { '': all(next, back, 'ctrl+up', 'alt+n', 'ctrl+x n'), back: all(back, next, 'ctrl+down', 'alt+l', 'ctrl+x l') }
  const wayOf = (e: Press) => {
    for (const anyCase of [false, true]) for (const way of ['', 'back'] as const) if (keys[way].some(key => isKey(key, e, anyCase))) return way
    return null
  }
  const used = [...new Set(Object.values(keys).flat())]
  const signs = Object.keys(SIGNS).filter(sign => used.includes(SIGNS[sign]!) && !used.includes(sign))
  for (const key of [...used, ...signs]) on('ui.key', asked(key), async ($, e, next) => {
    const sign = signs.includes(key)
    const way = !sign ? wayOf(e) : keys[''].includes(SIGNS[key]!) ? '' : 'back'
    if (way === null || (sign && !(await $.env.get('__CFBundleIdentifier')))) return next(e) // only a Mac sets this: a British keyboard has a key for \u00ac
    const instead = shown
    void nextPet({
      bashes: async () => {
        const own = await $.env.get('CLAUDE_CODE_GIT_BASH_PATH')
        if ((await $.env.get('OS')) !== 'Windows_NT') return [own ?? 'bash']
        const local = await $.env.get('LOCALAPPDATA')
        const git = [await $.env.get('ProgramFiles'), local && `${local}/Programs`, await $.env.get('ProgramFiles(x86)'), 'C:/Program Files']
        return [...(own ? [own] : []), ...git.filter(Boolean).map(dir => `${dir}/Git/bin/bash.exe`)]
      },
      session: () => $.session.id(),
      run: argv => $.process.run(argv, { env: { COLUMNS: String(columns + 4) }, timeoutMs: 8000 }),
      draw: text => update($, fresh, () => ({ instead, text: swapped(instead, text) })),
      say: text => $.ui.toast(text),
    }, way)
    return {}
  })
}
