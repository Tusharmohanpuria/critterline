import { expect, test } from 'claude-code/testing'

import { kept, moved, nextPet, isKey, register, spelled, swapped } from './register'

const HINT = '⏵⏵ auto mode on · 1 shell · ⧉ My page · esc to interrupt · ← 4 agents · ↓ to manage'
const hint = (props: object) =>
  ({ plugin: 'pet-bar', requestId: 'hint', component: 'PromptHint', surface: 'terminal', props: { isDraft: false, isWorking: true, hint: HINT, ...props } }) as const
const status = (text: string | null) =>
  ({ plugin: 'pet-bar', requestId: 'status', component: 'StatusLine', surface: 'terminal', props: { text, isManaged: false, isWorking: false, maxRows: 5, columns: 116 } }) as const

const engine = (on: any) =>
  on('ui.render', ($: any, e: any) => {
    const { Text } = $.ui.resolve(e)
    return <Text>engine {e.props.text ?? ''}</Text>
  })

test('the line is drawn in colour, the permission mode first', async ($, on) => {
  engine(on)
  const ui = await $.ui.mount(hint({}))
  const find = async (text: RegExp) => (await ui.find({ type: 'Text', text }))
  for (const [words, color] of [['Auto mode', '#ffd75f'], ['1 shell', '#5fafff'], ['My page', '#ff87d7'], ['Esc to stop', '#8a94a6'], ['← 4 agents', '#5fafff'], ['↓ Manage', '#8a94a6']] as const) {
    const found = await find(new RegExp(`^${words}$`))
    expect(found?.text).toBe(words)
    expect((found as any)?.props?.color).toBe(color)
  }
  await ui.unmount()
})

test('the risky mode is red and unknown parts stay', async ($, on) => {
  engine(on)
  const ui = await $.ui.mount(hint({ hint: '⏵⏵ bypass permissions on (shift+tab to cycle) · something new' }))
  expect(((await ui.find({ type: 'Text', text: /^Bypass permissions \(shift\+tab to cycle\)$/ })) as any)?.props?.color).toBe('#ff5f5f')
  expect((await ui.find({ type: 'Text', text: /^something new$/ }))?.text).toBe('something new')
  await ui.unmount()
})

test('a draft, shell mode and a line of one part are left to the engine', async ($, on) => {
  engine(on)
  for (const props of [{ isDraft: true }, { isShellMode: true }, { hint: '? for shortcuts' }]) {
    const ui = await $.ui.mount(hint(props))
    expect((await ui.find({ type: 'Text' }))?.text).toMatch(/^engine/)
    await ui.unmount()
  }
})

const press = async (run: (bash: string) => Promise<any>, way: '' | 'back' = '', bashes = ['bash']) => {
  const did: string[] = []
  await nextPet({
    bashes: async () => bashes,
    session: async () => 's-1',
    run: argv => { did.push(argv.slice(-2).join(' ').trim()); return run(argv[0]!) },
    draw: async text => did.push(`draw ${text}`),
    say: text => did.push(`say ${text}`),
  }, way)
  return did
}

test('the key changes the pet, draws the line and says which one it is', async () => {
  expect(await press(async () => ({ exitCode: 0, stdout: 'new line\n', stderr: 'Pet: panda\n' }))).toEqual(['s-1', 'draw new line', 'say Pet: panda'])
  expect((await press(async () => ({ exitCode: 0, stdout: 'x', stderr: 'Pet: cat' }), 'back'))[0]).toBe('s-1 back')
})

test('Git Bash is looked for in every usual place', async () => {
  const only = (there: string) => async (bash: string) => { if (bash !== there) throw new Error('ENOENT'); return { exitCode: 0, stdout: 'x', stderr: 'Pet: cat' } }
  expect(await press(only('b'), '', ['a', 'b', 'c'])).toEqual(['s-1', 's-1', 'draw x', 'say Pet: cat'])
  expect((await press(only('d'), '', ['a', 'b'])).pop()).toBe('say The pet did not change: Error: ENOENT')
})

test('a change that fails says so and draws nothing', async () => {
  expect(await press(async () => ({ exitCode: 1, stdout: '', stderr: '' }))).toEqual(['s-1', 'say The pet did not change'])
  expect(await press(async () => { throw new Error('no bash') })).toEqual(['s-1', 'say The pet did not change: Error: no bash'])
})

test('the fresh line stands in for the old one only', async ($, on) => {
  engine(on)
  on('state.get', () => ({ value: { value: { instead: 'old line', text: 'new line' }, version: 1 } }))
  for (const [text, drawn] of [['old line', 'engine new line'], ['newer line', 'engine newer line'], [null, 'engine ']] as const) {
    const ui = await $.ui.mount(status(text))
    expect((await ui.find({ type: 'Text' }))?.text).toBe(drawn)
    await ui.unmount()
  }
})

const hooks = (nextPetKey: string, previousPetKey = '') => {
  const found: { matcher: any; hook: any }[] = []
  register(((event: string, matcher: any, hook: any) => { if (event === 'ui.key') found.push({ matcher, hook }) }) as any, { nextPetKey, previousPetKey } as any)
  return found
}

test('the keys come from the settings, and an empty one is off', () => {
  const keys = (next: string, previous?: string) => hooks(next, previous).map(h => [h.matcher.ctrl && 'ctrl', h.matcher.meta && 'alt', h.matcher.shift && 'shift', h.matcher.key.join('/')].filter(Boolean).join('+'))
  expect(keys('Ctrl + Up', 'ctrl+down')).toEqual(['ctrl+up', 'alt+n/N', 'ctrl+x n', 'ctrl+down', 'alt+l/L', 'ctrl+x l', '\u02dc', '\u00ac'])
  expect(keys('ctrl+up', 'alt+up')).toEqual(['ctrl+up', 'alt+n/N', 'ctrl+x n', 'alt+up', '\u02dc'])
  expect(keys('Alt+N', 'alt+b')).toEqual(['alt+n/N', 'alt+b/B', '\u02dc'])
  expect(keys('ctrl+x n', 'f6')).toEqual(['ctrl+x n', 'f6'])
  expect(keys('  ')).toEqual([])
  expect(keys('Option + J', 'control+shift+k')).toEqual(['alt+j/J', 'ctrl+shift+k/K'])
  expect(keys('opt+j', 'meta+k')).toEqual(['alt+j/J', 'alt+k/K'])
  expect(keys('cmd+j', 'atl+k')).toEqual([]) // never the plain letter
  expect(keys('ctrl+up', 'alt+n')).toEqual(['ctrl+up', 'ctrl+x n', 'alt+n/N', '\u02dc'])
  expect(hooks('ctrl+up', 'shift+f6').every(h => h.matcher.component === 'Prompt')).toBe(true)
  expect(spelled(undefined)).toBe('')
})

test('a key is taken in capitals too, and every other key goes on', async () => {
  const ways: string[] = []
  let mac = ''
  const $: any = { env: { get: async (name: string) => (name === '__CFBundleIdentifier' && mac) || undefined }, session: { id: async () => 's' }, process: { run: async (argv: string[]) => (ways.push(argv[5]!), { exitCode: 1, stdout: '', stderr: '' }) }, ui: { toast: () => {} } }
  const press = async (next: string, previous: string, e: object) => {
    ways.length = 0
    const asks = (m: any, e: any) => m.key.includes(e.key) && (!m.ctrl || e.ctrl) && (!m.meta || e.meta) && (!m.shift || e.shift)
    const gone = (await Promise.all(hooks(next, previous).filter(h => asks(h.matcher, e)).map(h => h.hook($, e, () => 'on')))).every(r => r === 'on')
    for (let i = 0; i < 20; i++) await Promise.resolve()
    return gone ? 'on' : ways[0]
  }
  const usual = ['ctrl+up', 'ctrl+down'] as const
  for (const e of [{ key: 'up', ctrl: true }, { key: 'n', meta: true }, { key: 'N', meta: true, shift: true }, { key: 'N', meta: true }, { key: 'ctrl+x n' }]) expect(await press(...usual, e)).toBe('')
  for (const e of [{ key: 'down', ctrl: true }, { key: 'l', meta: true }, { key: 'L', meta: true, shift: true }, { key: 'ctrl+x l' }]) expect(await press(...usual, e)).toBe('back')
  for (const e of [{ key: 'n' }, { key: 'N', shift: true }, { key: 'n', ctrl: true, meta: true }, { key: 'up', meta: true }]) expect(await press(...usual, e)).toBe('on')
  expect(await press('alt+n', 'alt+shift+n', { key: 'N', meta: true, shift: true })).toBe('back')
  expect(await press('alt+n', 'alt+shift+n', { key: 'n', meta: true })).toBe('')
  // what a Mac types for Option+N and Option+L
  for (const key of ['\u02dc', '\u00ac']) expect(await press(...usual, { key })).toBe('on')
  mac = 'com.apple.Terminal'
  expect(await press(...usual, { key: '\u02dc' })).toBe('')
  expect(await press(...usual, { key: '\u00ac' })).toBe('back')
  expect(await press('alt+l', 'alt+n', { key: '\u00ac' })).toBe('')
  expect(await press('f6', 'f7', { key: '\u00ac' })).toBe('on')
  // the key that somebody chose wins over the ones that come with it
  expect(await press('ctrl+up', 'alt+n', { key: 'n', meta: true })).toBe('back')
  expect(await press('ctrl+up', 'alt+n', { key: '\u02dc' })).toBe('back')
  expect(await press('\u00ac', 'ctrl+down', { key: '\u00ac' })).toBe('')
  mac = ''
  expect(await press('\u00ac', 'ctrl+down', { key: '\u00ac' })).toBe('')
  expect(await press('option+j', 'cmd+k', { key: 'j' })).toBe('on')
  expect(await press('option+j', 'cmd+k', { key: 'k' })).toBe('on')
  expect(await press('option+j', 'cmd+k', { key: 'J', meta: true, shift: true })).toBe('')
})

const N = '\u00a0'

test('only the key of the setting counts: a plain arrow stays an arrow', () => {
  expect(isKey('ctrl+up', { key: 'up', ctrl: true })).toBe(true)
  for (const e of [{ key: 'up' }, { key: 'up', meta: true }, { key: 'up', ctrl: true, shift: true }, { key: 'down', ctrl: true }] as const) expect(isKey('ctrl+up', e)).toBe(false)
  expect(isKey('alt+shift+n', { key: 'n', meta: true, shift: true })).toBe(true)
  expect(isKey('alt+n', { key: 'N', meta: true, shift: true })).toBe(false)
  expect(isKey('alt+n', { key: 'N', meta: true, shift: true }, true)).toBe(true)
  expect(isKey('ctrl+up', { key: 'up', ctrl: true, shift: true }, true)).toBe(false)
  expect(isKey('ctrl+x n', { key: 'ctrl+x n' })).toBe(true)
  expect(isKey('', { key: 'up' })).toBe(false)
})

test('a new pet leaves the numbers on screen as they are', () => {
  const gap = (n: number) => '\u00a0'.repeat(n)
  const old = `\x1b[1mcost $10.50\x1b[0m${gap(10)}cat`
  expect(swapped(old, `cost $9${gap(14)}panda`)).toBe(`\x1b[1mcost $10.50\x1b[0m${gap(10)}panda`)
  expect(swapped('', `cost $9${gap(14)}panda`)).toBe(`cost $9${gap(14)}panda`)
})

test('a new chat shows the line kept from the last one, if there is one', () => {
  expect(kept('112\none\ntwo\n')).toEqual({ text: 'one\ntwo', columns: 108 })
  expect(kept('')).toBe(null)
  expect(kept('one\ntwo')).toBe(null)
})

test('the pet moves with the window: only the widest gap changes, on every line or on none', () => {
  const line = `a${N}b${N.repeat(10)}pet${N.repeat(3)}`
  expect(moved(line, 0)).toBe(line)
  expect(moved(`${line}\n${line}`, 5)).toBe(Array(2).fill(`a${N}b${N.repeat(15)}pet${N.repeat(3)}`).join('\n'))
  expect(moved(line, -8)).toBe(`a${N}b${N.repeat(2)}pet${N.repeat(3)}`)
  expect(moved(line, -10)).toBe(line)
  expect(moved(`${line}\nno pet`, 5)).toBe(`${line}\nno pet`)
})

test('a wider window moves the pet before the next line comes', async ($, on) => {
  engine(on)
  const line = `left${N.repeat(6)}pet`
  const at = async (text: string, columns: number) => {
    const e = status(text)
    const ui = await $.ui.mount({ ...e, props: { ...e.props, columns } })
    const drawn = (await ui.find({ type: 'Text' }))?.text
    await ui.unmount()
    return drawn
  }
  expect(await at(line, 100)).toBe(`engine ${line}`)
  expect(await at(line, 104)).toBe(`engine left${N.repeat(10)}pet`)
  expect(await at(line, 100)).toBe(`engine ${line}`)
  expect(await at(`new ${line}`, 104)).toBe(`engine new ${line}`)
})
