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

/** The key as the engine spells it: small letters, one space between the two keys of a pair. */
export const spelled = (key: unknown): string => String(key ?? '').trim().toLowerCase().replace(/\s+/g, ' ').replace(/ ?\+ ?/g, '+')

type Press = { key: string; ctrl?: true; shift?: true; meta?: true }

/** Whether a pressed key is the one in the setting, such as `ctrl+up`, `alt+n`, `f6` or the pair `ctrl+x n`. */
export const isKey = (setting: string, e: Press): boolean => {
  if (setting.includes(' ')) return e.key === setting
  const held = setting.split('+')
  const key = held.pop()
  return e.key === key && !!e.ctrl === held.includes('ctrl') && !!e.shift === held.includes('shift') && !!e.meta === (held.includes('alt') || held.includes('meta'))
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
  // a Mac keeps ctrl+up and ctrl+down for itself, so with those two a pair works as well
  const both = (key: string, usual: string, pair: string) => (key === usual ? [key, pair] : [key])
  const keys = { '': both(spelled(options.nextPetKey), 'ctrl+up', 'ctrl+x n'), back: both(spelled(options.previousPetKey), 'ctrl+down', 'ctrl+x l') }
  const last = (key: string) => (key.includes(' ') ? key : key.split('+').pop()!)
  for (const key of new Set(Object.values(keys).flat().filter(Boolean).map(last))) on('ui.key', { component: 'Prompt', key }, ($, e, next) => {
    const way = keys[''].some(key => isKey(key, e)) ? '' : keys.back.some(key => isKey(key, e)) ? 'back' : null
    if (way === null) return next(e)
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
