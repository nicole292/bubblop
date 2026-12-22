// The Bubblop control page. It holds no secrets: the server checks on every
// call that the person signed in is the studio (see docs/leaderboard/supabase.sql).
(() => {
  'use strict';
  if (window.top !== window.self) return; // Never inside another page.

  const { url, key } = window.STUDIO;
  const practice = !url || !key;
  const app = document.getElementById('app');
  const ITEMS = { bomb: 'Bomb', rainbow: 'Rainbow pop', freeze: 'Freeze', drops: '+5 drops', lightning: 'Lightning', swap: 'Swap', fever: 'Fever boost' };

  // --- Small helpers -----------------------------------------------------------

  /** Makes an element. Text is always set as text, so a player's name can never run code. */
  const h = (tag, props = {}, ...kids) => {
    const el = document.createElement(tag);
    for (const [k, v] of Object.entries(props)) {
      if (k.startsWith('on')) el.addEventListener(k.slice(2), v);
      else if (k in el && k !== 'list') el[k] = v;
      else el.setAttribute(k, v);
    }
    el.append(...kids.flat().filter((x) => x != null && x !== false));
    return el;
  };
  const num = (n) => Number(n).toLocaleString('en');
  const day = (iso) => new Date(iso).toLocaleDateString('en', { day: 'numeric', month: 'short', year: 'numeric' });
  const when = (iso) => {
    const m = Math.round((Date.now() - new Date(iso)) / 60000);
    if (m < 2) return 'just now';
    if (m < 60) return `${m} minutes ago`;
    if (m < 48 * 60) { const x = Math.round(m / 60); return x === 1 ? '1 hour ago' : `${x} hours ago`; }
    return m < 30 * 1440 ? `${Math.round(m / 1440)} days ago` : day(iso);
  };
  const gift = (l) => [l.coins ? `${num(l.coins)} coins` : '', l.item && l.count ? `${ITEMS[l.item] || l.item} ×${l.count}` : ''].filter(Boolean).join(' + ');
  let toastTimer;
  const toast = (text) => {
    const t = document.getElementById('toast');
    t.textContent = text;
    t.classList.add('on');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => t.classList.remove('on'), 3500);
  };

  // --- The server ----------------------------------------------------------------

  const PROBLEMS = {
    no_title: 'Write a title first.', bad_item: 'Choose a booster from the list.', no_player: 'That player is gone.',
    bad_prizes: 'Prizes must be between 0 and 5,000.', bad_boost: 'Choose double or triple.', taken: 'Someone already has that name.',
    bad_name: 'Names are 3 to 14 letters, numbers or _, with no blocked words.', bad_word: 'Words are 2 to 30 letters.',
  };
  class Problem extends Error {}
  class SignedOut extends Error {}

  // Forgotten when the tab is closed.
  const saved = {
    get: () => { try { return JSON.parse(sessionStorage.getItem('studio')); } catch { return null; } },
    set: (s) => (s ? sessionStorage.setItem('studio', JSON.stringify(s)) : sessionStorage.removeItem('studio')),
  };
  let session = practice ? null : saved.get();

  const send = async (path, body, token) => {
    let res;
    try {
      res = await fetch(url.replace(/\/+$/, '') + path, {
        method: 'POST', cache: 'no-store', referrerPolicy: 'no-referrer',
        headers: { 'Content-Type': 'application/json', apikey: key, ...(token ? { Authorization: `Bearer ${token}` } : {}) },
        body: JSON.stringify(body),
      });
    } catch { throw new Problem("Can't reach the server. Check your internet and try again."); }
    return { status: res.status, data: await res.json().catch(() => null) };
  };
  const signIn = async (grant, body) => {
    const { status, data } = await send(`/auth/v1/token?grant_type=${grant}`, body);
    if (status === 429) throw new Problem('Too many tries. Wait a few minutes.');
    if (status >= 500) throw new Problem('The server has a problem right now. Try again soon.');
    if (status !== 200 || !data || !data.access_token) return false;
    session = { access: data.access_token, refresh: data.refresh_token };
    saved.set(session);
    return true;
  };
  const signOut = (tell) => {
    if (tell && session) send('/auth/v1/logout', {}, session.access).catch(() => {});
    session = null;
    saved.set(null);
  };

  let refreshing = null;
  const refresh = () => (refreshing ??= signIn('refresh_token', { refresh_token: session.refresh }).finally(() => { refreshing = null; }));

  const real = async (fn, args) => {
    if (!session) throw new SignedOut();
    let { status, data } = await send(`/rest/v1/rpc/${fn}`, args, session.access);
    if (status === 401) {
      if (!(await refresh())) { signOut(); throw new SignedOut('You were signed out. Sign in again.'); }
      ({ status, data } = await send(`/rest/v1/rpc/${fn}`, args, session.access));
    }
    if (status === 401 || status === 403) { signOut(true); throw new SignedOut("This account can't open the control page."); }
    if (status !== 200) throw new Problem('The server has a problem right now. Try again soon.');
    return data;
  };
  const ask = practice ? window.practiceServer() : real;
  const call = async (fn, args = {}) => {
    const data = await ask(fn, args);
    if (data && data.error) throw new Problem(PROBLEMS[data.error] || 'That did not work.');
    return data;
  };

  /** Runs [work] with [button] off meanwhile; problems show in [error] or as a note. */
  const run = async (button, work, error) => {
    if (button) button.disabled = true;
    if (error) error.textContent = '';
    try { await work(); } catch (e) {
      if (e instanceof SignedOut) { closeDialogs(); return showLogin(e.message); }
      if (!(e instanceof Problem)) console.error(e);
      const text = e instanceof Problem ? e.message : 'Something went wrong. Reload the page and try again.';
      if (error) error.textContent = text; else toast(text);
    } finally { if (button) button.disabled = false; }
  };

  // --- Windows -------------------------------------------------------------------

  const closeDialogs = () => document.querySelectorAll('dialog').forEach((d) => d.close());
  const open = (...kids) => {
    const d = h('dialog', { onclose: () => d.remove() }, ...kids);
    document.body.append(d);
    d.showModal();
    return d;
  };
  const confirmFirst = (title, text, yes, work, bad = true) => {
    const error = h('p', { className: 'error', role: 'alert' });
    const d = open(h('h2', {}, title), h('p', { className: 'soft' }, text), error,
      h('div', { className: 'row end' },
        h('button', { type: 'button', onclick: () => d.close() }, 'Cancel'),
        h('button', { type: 'button', className: bad ? 'bad' : 'main', onclick: (e) => run(e.currentTarget, async () => { await work(); d.close(); }, error) }, yes)));
  };

  // --- Pages ---------------------------------------------------------------------

  const TABS = { Overview: overview, Players: people, Messages: messages, Game: game };
  let tab = 'Overview', page, turn = 0;

  const showLogin = (note = '') => {
    const error = h('p', { className: 'error', role: 'alert' }, note);
    const email = h('input', { type: 'email', autocomplete: 'username', required: true });
    const password = h('input', { type: 'password', autocomplete: 'current-password', required: true });
    const button = h('button', { className: 'main' }, 'Sign in');
    app.replaceChildren(h('form', { className: 'card login', onsubmit: (e) => {
      e.preventDefault();
      run(button, async () => {
        const ok = await signIn('password', { email: email.value.trim(), password: password.value });
        password.value = '';
        if (!ok) throw new Problem('Wrong email or password.');
        tab = 'Overview';
        shell();
      }, error);
    } }, h('h1', {}, 'Bubblop control page'), h('p', { className: 'soft' }, 'Only for Elishakov Studio.'),
    h('label', {}, 'Email', email), h('label', {}, 'Password', password), button, error));
  };

  const shell = () => {
    page = h('div');
    app.replaceChildren(
      h('header', {}, h('h1', {}, 'Bubblop control page'),
        !practice && h('button', { type: 'button', className: 'plain', onclick: () => { signOut(true); showLogin(); } }, 'Sign out')),
      practice ? h('div', { className: 'practice' }, h('strong', {}, 'Practice mode'), 'These players are made up. Try anything: nothing here changes the real game.') : '',
      h('nav', { 'aria-label': 'Pages' }, Object.keys(TABS).map((name) => h('button', { type: 'button', onclick: () => go(name) }, name))),
      page);
    go(tab);
  };
  const go = (name) => {
    tab = name;
    turn++;
    for (const b of app.querySelectorAll('nav button')) b.textContent === name ? b.setAttribute('aria-current', 'page') : b.removeAttribute('aria-current');
    page.replaceChildren(h('div', { className: 'card soft' }, 'Loading…'));
    run(null, () => TABS[name]());
  };
  /** Puts [kids] on the page, unless another page was opened while loading. */
  const show = (mine, ...kids) => { if (mine === turn) page.replaceChildren(...kids.filter(Boolean)); };

  async function overview() {
    const mine = turn;
    const o = await call('studio_overview');
    const stat = (n, text) => h('div', {}, h('b', {}, num(n)), h('span', { className: 'soft' }, text));
    const on = o.settings.boost_ends && new Date(o.settings.boost_ends) > new Date() && o.settings.coin_boost > 1;
    show(mine,
      h('div', { className: 'card stats' }, stat(o.players, 'players in all'), stat(o.today, 'played today'), stat(o.week, 'played this week'), stat(o.new_week, 'new this week')),
      o.hidden > 0 && h('div', { className: 'card row between' },
        h('span', {}, o.hidden === 1 ? '1 reported name is waiting for you to check.' : `${num(o.hidden)} reported names are waiting for you to check.`),
        h('button', { type: 'button', className: 'main', onclick: () => { filter = 'reported'; search = ''; go('Players'); } }, 'Check names')),
      h('div', { className: 'card' }, h('h2', {}, 'In the game right now'),
        h('p', { className: 'soft' }, on ? `Coins are ${o.settings.coin_boost === 2 ? 'doubled' : 'tripled'} until ${new Date(o.settings.boost_ends).toLocaleString('en', { weekday: 'long', hour: 'numeric', minute: '2-digit' })}.` : 'Coins are normal.',
          ' ', o.settings.crew ? 'Bots join Ranks while few people play.' : 'Bots are off.'),
        h('div', { className: 'row' }, h('button', { type: 'button', onclick: () => go('Messages') }, 'Send a message or gift'), h('button', { type: 'button', onclick: () => go('Game') }, 'Change the game'))),
      h('p', { className: 'small' }, 'Looks, sounds and levels are part of the app, so changing those still needs a new version.'));
  }

  // Players
  let filter = 'all', search = '';
  async function people() {
    const mine = turn;
    const list = h('ul', { className: 'list' }), count = h('p', { className: 'soft small' }), more = h('button', { type: 'button', hidden: true }, 'Show more');
    let from = 0, asked = 0;
    const load = async (again) => {
      const id = ++asked;
      if (again) from = 0;
      const r = await call('studio_players', { p_search: search, p_show: filter, p_from: from });
      if (id !== asked) return; // A newer search was typed.
      if (again) list.replaceChildren();
      from += r.players.length;
      count.textContent = r.total ? `${num(r.total)} ${r.total === 1 ? 'player' : 'players'}` : 'No players found.';
      more.hidden = from >= r.total;
      list.append(...r.players.map((p) => h('li', {}, h('button', { type: 'button', className: 'person', onclick: () => person(p, () => run(null, () => load(true))) },
        h('span', {}, h('b', {}, p.name), tags(p), h('br'), h('span', { className: 'soft small' }, `Level ${num(p.levels)} · ${num(p.stars)} stars`)),
        h('span', { className: 'soft small' }, when(p.seen))))));
    };
    more.addEventListener('click', () => run(more, () => load(false)));
    let typing;
    const box = h('input', { type: 'search', value: search, placeholder: 'Player name', oninput: () => {
      search = box.value;
      clearTimeout(typing);
      typing = setTimeout(() => run(null, () => load(true)), 300);
    } });
    const pick = h('select', { onchange: () => { filter = pick.value; run(null, () => load(true)); } },
      [['all', 'Everyone'], ['new', 'New this week'], ['reported', 'Reported or hidden']].map(([v, t]) => h('option', { value: v, selected: v === filter }, t)));
    await load(true);
    show(mine, h('div', { className: 'card' }, h('div', { className: 'grid' }, h('label', {}, 'Search', box), h('label', {}, 'Show', pick)), count, list, more));
  }
  const tags = (p) => [
    p.blocked ? h('span', { className: 'tag bad' }, 'Hidden by you') : p.hidden ? h('span', { className: 'tag bad' }, 'Check name') : null,
    p.reports > 0 && h('span', { className: 'tag' }, p.reports === 1 ? '1 report' : `${p.reports} reports`)];

  const person = (p, changed) => {
    const error = h('p', { className: 'error', role: 'alert' });
    const act = (what, note, name = null) => async () => {
      await call('studio_player', { p_player: p.id, p_do: what, p_name: name });
      closeDialogs();
      toast(note);
      changed();
    };
    const row = (k, v) => [h('dt', {}, k), h('dd', {}, v)];
    const name = h('input', { value: p.name, maxLength: 14 });
    const d = open(h('h2', {}, p.name, tags(p)),
      h('dl', {}, row('Levels', num(p.levels)), row('Stars', num(p.stars)), row('Classic best', num(p.best)), row('Points this week', num(p.week_points)),
        row('Last played', when(p.seen)), row('Joined', day(p.joined))),
      h('button', { type: 'button', className: 'main', onclick: () => { d.close(); compose = { id: p.id, name: p.name }; go('Messages'); } }, 'Send a message or gift'),
      h('form', { className: 'row', onsubmit: (e) => { e.preventDefault(); run(e.submitter, act('rename', 'Name changed.', name.value.trim()), error); } },
        h('label', { className: 'grow' }, 'Name', name), h('button', {}, 'Change name')),
      error,
      h('div', { className: 'row' },
        p.hidden && h('button', { type: 'button', onclick: (e) => run(e.currentTarget, act('show', 'Back on Ranks.'), error) }, p.blocked ? 'Show on Ranks again' : 'Name is fine'),
        !p.blocked && h('button', { type: 'button', className: 'bad', onclick: (e) => run(e.currentTarget, act('hide', 'Hidden from Ranks.'), error) }, 'Hide from Ranks'),
        h('button', { type: 'button', className: 'bad', onclick: () => confirmFirst(`Delete ${p.name}?`,
          "This removes their name and scores from the server and can't be undone. If they still play, the game signs them up again. To keep someone off Ranks, use Hide instead.",
          'Delete', act('delete', 'Player deleted.')) }, 'Delete')),
      h('div', { className: 'row end' }, h('button', { type: 'button', onclick: () => d.close() }, 'Close')));
  };

  // Messages
  let compose = null;
  async function messages() {
    const mine = turn, to = compose;
    compose = null;
    const [letters, o] = await Promise.all([call('studio_letters'), call('studio_overview')]);
    const title = h('input', { maxLength: 40, required: true, placeholder: 'Thank you!' });
    const body = h('textarea', { maxLength: 300, placeholder: 'Write something nice' });
    const coins = h('input', { type: 'number', min: 0, max: 10000, step: 1, value: 0 });
    const item = h('select', {}, h('option', { value: '' }, 'None'), Object.entries(ITEMS).map(([v, t]) => h('option', { value: v }, t)));
    const count = h('input', { type: 'number', min: 1, max: 20, step: 1, value: 1 });
    const days = h('select', {}, [[7, '1 week'], [30, '1 month'], [90, '3 months']].map(([v, t]) => h('option', { value: v, selected: v === 30 }, t)));
    const error = h('p', { className: 'error', role: 'alert' });
    const button = h('button', { className: 'main' }, 'Send');
    const letter = () => ({ title: title.value.trim(), body: body.value.trim(), coins: +coins.value || 0, item: item.value, count: item.value ? +count.value || 0 : 0 });
    const preview = h('div', { className: 'preview' });
    const draw = () => {
      const l = letter(), g = gift(l);
      preview.replaceChildren(h('div', { className: 'soft small' }, g ? 'A gift for you' : 'A message for you'), h('h3', {}, l.title || 'Title'),
        h('div', { className: 'body' }, l.body), g ? h('div', { className: 'gift' }, g) : '', h('div', { className: 'soft small' }, 'from Elishakov Studio'));
    };
    const form = h('form', { className: 'card', oninput: draw, onsubmit: (e) => {
      e.preventDefault();
      const l = letter();
      const work = async () => {
        await call('studio_send', { p_player: to && to.id, p_title: l.title, p_body: l.body, p_coins: l.coins, p_item: l.item, p_count: l.count, p_days: +days.value });
        toast(to ? `Sent to ${to.name}.` : 'Sent to everyone.');
        go('Messages');
      };
      error.textContent = '';
      if (!l.title) { error.textContent = PROBLEMS.no_title; return; }
      if (to) run(button, work, error);
      else confirmFirst(`Send to all ${num(o.players)} players?`, gift(l) ? `Everyone gets ${gift(l)}.` : 'Everyone gets this message, with no gift.', 'Send to everyone', work, false);
    } },
    h('div', { className: 'row between' }, h('h2', {}, to ? `To ${to.name}` : 'To everyone'),
      to ? h('button', { type: 'button', onclick: () => go('Messages') }, 'Send to everyone instead')
        : h('button', { type: 'button', onclick: () => go('Players') }, 'Choose one player')),
    h('label', {}, 'Title', title), h('label', {}, 'Message', body),
    h('div', { className: 'grid' }, h('label', {}, 'Coins', coins), h('label', {}, 'Booster', item), h('label', {}, 'How many', count), h('label', {}, 'Can be opened for', days)),
    h('p', { className: 'soft small' }, 'How it looks in the game:'), preview, h('div', { className: 'row end' }, button), error);
    draw();
    show(mine, form, h('div', { className: 'card' }, h('h2', {}, 'Sent'),
      letters.length ? h('ul', { className: 'list' }, letters.map((l) => h('li', {},
        h('div', { className: 'row between' }, h('h3', {}, l.title), h('button', { type: 'button', className: 'bad', onclick: () => confirmFirst('Take it back?',
          'Players who already opened it keep what they got. Everyone else will not see it.', 'Take back',
          async () => { await call('studio_unsend', { p_letter: l.id }); toast('Taken back.'); go('Messages'); }) }, 'Take back')),
        l.body && h('p', { className: 'body' }, l.body), gift(l) && h('div', {}, h('b', {}, gift(l))),
        h('div', { className: 'soft small' }, `To ${l.to || 'everyone'} · ${when(l.sent)} · opened by ${num(l.opened)} · `, new Date(l.ends) > new Date() ? `ends ${day(l.ends)}` : 'ended'))))
        : h('p', { className: 'soft' }, 'Nothing sent yet.')));
  }

  // Game
  async function game() {
    const mine = turn;
    const [o, words] = await Promise.all([call('studio_overview'), call('studio_words', { p_add: null, p_remove: null })]);
    const s = o.settings;
    const on = s.boost_ends && new Date(s.boost_ends) > new Date() && s.coin_boost > 1;
    const set = (args, note) => async () => {
      await call('studio_set', { p_crew: null, p_boost: null, p_hours: null, p_prizes: null, ...args() });
      toast(note);
      go('Game');
    };
    const times = h('select', {}, h('option', { value: 2 }, 'Double'), h('option', { value: 3 }, 'Triple'));
    const hours = h('select', {}, [[1, '1 hour'], [6, '6 hours'], [24, '1 day'], [48, '2 days'], [72, '3 days'], [168, '1 week']].map(([v, t]) => h('option', { value: v, selected: v === 24 }, t)));
    const crew = h('input', { type: 'checkbox', checked: s.crew, onchange: () => run(crew, set(() => ({ p_crew: crew.checked }), crew.checked ? 'Bots are on.' : 'Bots are off.')) });
    const prizes = s.prizes.map((v) => h('input', { type: 'number', min: 0, max: 5000, step: 1, required: true, value: v }));
    const prizeError = h('p', { className: 'error', role: 'alert' }), wordError = h('p', { className: 'error', role: 'alert' });
    const word = h('input', { maxLength: 30, required: true });
    const wordList = h('ul', { className: 'words' });
    const drawWords = (all) => wordList.replaceChildren(...all.map((w) => h('li', {}, h('button', { type: 'button', 'aria-label': `Remove ${w}`,
      onclick: () => confirmFirst(`Allow "${w}" again?`, 'New names may contain this word.', 'Remove word', async () => drawWords(await call('studio_words', { p_add: null, p_remove: w }))) }, w, ' ×'))));
    drawWords(words);
    show(mine,
      h('div', { className: 'card' }, h('h2', {}, 'Double coins'),
        h('p', { className: 'soft' }, 'Everyone gets more coins the first time they finish a level.'),
        on ? h('div', { className: 'row between' }, h('b', {}, `${s.coin_boost === 2 ? 'Double' : 'Triple'} coins until ${new Date(s.boost_ends).toLocaleString('en', { weekday: 'long', day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit' })}`),
          h('button', { type: 'button', className: 'bad', onclick: (e) => run(e.currentTarget, set(() => ({ p_boost: 1 }), 'Coins are normal again.')) }, 'Stop now'))
          : h('div', {}, h('div', { className: 'grid' }, h('label', {}, 'Coins', times), h('label', {}, 'For', hours)),
            h('button', { type: 'button', className: 'main', onclick: (e) => run(e.currentTarget, set(() => ({ p_boost: +times.value, p_hours: +hours.value }), 'Started.')) }, 'Start'))),
      h('form', { className: 'card', onsubmit: (e) => { e.preventDefault(); run(e.submitter, set(() => ({ p_prizes: prizes.map((i) => +i.value) }), 'Prizes saved.'), prizeError); } },
        h('h2', {}, 'Weekly prizes'), h('p', { className: 'soft' }, 'Coins for the best players each week.'),
        h('div', { className: 'grid4' }, ['1st', '2nd', '3rd', '4th to 10th'].map((t, i) => h('label', {}, t, prizes[i]))), h('button', { className: 'main' }, 'Save prizes'), prizeError),
      h('div', { className: 'card' }, h('h2', {}, 'Bots'), h('label', { className: 'switch' }, crew, h('span', {}, 'Bots join Ranks while few people play'))),
      h('form', { className: 'card', onsubmit: (e) => { e.preventDefault(); run(e.submitter, async () => { drawWords(await call('studio_words', { p_add: word.value, p_remove: null })); word.value = ''; }, wordError); } },
        h('h2', {}, 'Blocked words'), h('p', { className: 'soft' }, 'Names with these words are refused.'),
        h('div', { className: 'row' }, h('label', { className: 'grow' }, 'New word', word), h('button', {}, 'Block word')), wordError,
        h('details', {}, h('summary', {}, 'Show the blocked words'), wordList)),
      h('p', { className: 'small' }, 'Phones pick up changes the next time the game is opened with internet.'));
  }

  practice || session ? shell() : showLogin();
})();
