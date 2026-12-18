// DEMO (demo.js): real output of statusline.sh. PETS: where each mood sits in pics/<pet>.webp
const $ = s => document.querySelector(s), $$ = s => [...document.querySelectorAll(s)];
const calm = matchMedia('(prefers-reduced-motion: reduce)');
let pet = 'cat', step = 0, timer = 0, held = 0, rest = 0;

// one mood of the picked pet on one picture
const draw = (el, mood) => { const [x, w] = PETS[pet][mood]; el.dataset.m = mood; el.style.setProperty('--x', x); el.style.setProperty('--w', w); };
const hop = el => { el.classList.remove('hop'); void el.offsetWidth; el.classList.add('hop'); };

// the page's own status line: the pet reacts to the visitor
const line = $('.line .pic'), said = $('.line .say');
function react(mood, hold = 0) {
  if (Date.now() < held && !hold) return;
  held = Date.now() + hold;
  if (+line.dataset.m !== mood) { draw(line, mood); hop(line); }
  said.textContent = SAYS[mood];
  clearTimeout(rest);
  rest = setTimeout(() => { held = 0; react(13); clearTimeout(rest); rest = setTimeout(() => { react(20); clearTimeout(rest); }, 20000); }, Math.max(hold, 5000));
}
function read() {
  const all = document.documentElement.scrollHeight - innerHeight, p = all > 0 ? Math.round(Math.max(0, Math.min(1, scrollY / all)) * 100) : 100, n = Math.round(p / 5);
  $('#read').innerHTML = `Page <span class="c7">${'█'.repeat(n)}</span><span class="c2">${'░'.repeat(20 - n)}</span> <span class="c7">${p}%</span> read`;
  const here = $$('[data-name]').filter(s => s.getBoundingClientRect().top < innerHeight / 2).pop();
  $('#here').textContent = here ? here.dataset.name : '';
}
addEventListener('scroll', () => { read(); react(7); }, { passive: true });
addEventListener('resize', read);

// the demo in the terminal
function play(i) {
  step = i; const [, mood, say, ms, wide, narrow] = DEMO[i], chat = DEMO.slice(0, i + 1).map(s => s[0]).slice(-5);
  $('.chat').replaceChildren(...chat.map(t => Object.assign(document.createElement('div'), { textContent: t, className: t[0] === '>' ? 'u' : t.includes('failed') ? 'e' : '' })));
  $('.row .w').innerHTML = wide; $('.row .n').innerHTML = narrow;
  draw($('.pet .pic'), mood); $('.pet .say').textContent = say; if (timer) hop($('.pet .pic'));
  clearTimeout(timer); timer = 0;
  if ($('#play').dataset.on) timer = setTimeout(() => play((i + 1) % DEMO.length), ms * 1.5);
}
$('#play').onclick = e => { const b = e.currentTarget, on = !b.dataset.on; b.dataset.on = on ? '1' : ''; b.textContent = on ? 'Pause' : 'Play'; on ? play((step + 1) % DEMO.length) : clearTimeout(timer); };

// another pet, everywhere on the page
let want;
async function pick(name) {
  want = name; const img = new Image(); img.src = `pics/${name}.webp`; try { await img.decode(); } catch { return; }
  if (want !== name) return; // a later click wins
  pet = name; document.documentElement.style.setProperty('--pic', `url(pics/${name}.webp)`);
  $$('[data-m]').forEach(el => draw(el, +el.dataset.m));
  $$('.cast button').forEach(b => b.setAttribute('aria-pressed', b.dataset.pet === name));
  react(19, 2500); hop(line);
  try { localStorage.pet = name; } catch {}
}
$$('.cast button').forEach(b => b.onclick = () => pick(b.dataset.pet));
$('.line button').onclick = () => { const all = Object.keys(PETS); pick(all[(all.indexOf(pet) + 1) % all.length]); };

const GET = {
  unix: ['curl -fsSL https://critterline.tushar.cloud/install.sh | bash', 'For macOS, Linux and Git Bash.', 'Show the Windows command', 'win'],
  win: ['irm https://critterline.tushar.cloud/install.ps1 | iex', 'For PowerShell on Windows.', 'Show the macOS and Linux command', 'unix'],
};
function show(os) {
  const [code, note, swap, other] = GET[os], p = $('#get .small'), b = document.createElement('button');
  $('#get code').textContent = code;
  b.type = 'button'; b.textContent = swap; b.onclick = () => { show(other); $('#get .small button').focus(); };
  p.replaceChildren(note + ' ', b);
}
show(/^win/i.test(navigator.userAgentData?.platform || navigator.platform || '') ? 'win' : 'unix');

$$('.copy').forEach(b => b.onclick = async () => {
  const code = b.parentElement.querySelector('code');
  try { await navigator.clipboard.writeText(code.textContent); b.textContent = 'Copied'; react(4, 3000); }
  catch { getSelection().selectAllChildren(code); b.textContent = 'Selected'; }
  setTimeout(() => b.textContent = 'Copy', 2500);
});
const on = (sel, mood) => $$(sel).forEach(el => ['pointerenter', 'focus'].forEach(t => el.addEventListener(t, () => react(mood, 1800))));
on('a[href*="buymeacoffee"]', 17); on('a[href*="github.com"]', 11);
$$('.moods li').forEach(li => li.addEventListener('pointerenter', () => react(+li.firstElementChild.dataset.m, 1500)));
$$('details').forEach(d => d.addEventListener('toggle', () => d.open && react(8, 2000)));

const rested = () => { if (calm.matches) { $('#play').dataset.on = ''; $('#play').textContent = 'Play'; clearTimeout(timer); } };
rested(); calm.addEventListener('change', rested);
play(0); read(); react(19, 2500);
let saved; try { saved = localStorage.pet; } catch {}
if (saved && saved !== 'cat' && PETS[saved]) pick(saved);
