// The Bubblop control page. It holds no secrets: the server checks on every
// call that the person signed in is the studio, with a password and a code from
// their phone (see docs/leaderboard/supabase.sql).
(() => {
  'use strict';
  if (window.top !== window.self) return; // Never inside another page.

  const { url, key } = window.STUDIO;
  const ready = Boolean(url && key);
  // Made-up players, only from the folder on a computer: never on the web.
  const practice = !ready && location.protocol === 'file:';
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
  const PATHS = {
    Overview: 'M4 13h6V4H4zM14 20h6v-9h-6zM4 20h6v-3H4zM14 7h6V4h-6z', Players: 'M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM2 21c0-4 3-7 7-7s7 3 7 7M17 4a4 4 0 0 1 0 7M18 14c2.5.7 4 3.3 4 7',
    Messages: 'M3 5h18v14H3zM3 6l9 7 9-7', Game: 'M4 7h9M17 7h3M4 17h3M11 17h9M15 9a2 2 0 1 0 0-4 2 2 0 0 0 0 4zM9 19a2 2 0 1 0 0-4 2 2 0 0 0 0 4z', Security: 'M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6zM9 12l2 2 4-4',
  };
  const NS = 'http://www.w3.org/2000/svg';
  const icon = (name) => {
    const s = document.createElementNS(NS, 'svg'), p = document.createElementNS(NS, 'path');
    s.setAttribute('viewBox', '0 0 24 24');
    s.setAttribute('aria-hidden', 'true');
    p.setAttribute('d', PATHS[name]);
    s.append(p);
    return s;
  };
  /** A closed "How does this work?" with short points. */
  const help = (title, points) => h('details', { className: 'card help' }, h('summary', {}, title), h('ul', { className: 'checks' }, points.map((t) => h('li', {}, t))));
  const on = (ends) => Boolean(ends) && new Date(ends) > new Date();
  const until = (iso) => new Date(iso).toLocaleString('en', { weekday: 'long', day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit' });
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
    bad_name: 'Names are 3 to 14 letters, numbers or _, with no blocked words.', bad_word: 'Words are 2 to 30 letters.', nobody: 'Nobody is in that group right now.',
    bad_build: 'Type the build number of the new version, such as 16.', bad_start: 'Choose a day within the next year.', bad_sale: 'Choose a discount from the list.', bad_group: 'Choose who gets it.',
  };
  class Problem extends Error {}
  class SignedOut extends Error {}

  // Forgotten when the tab is closed.
  const saved = {
    get: () => { try { return JSON.parse(sessionStorage.getItem('studio')); } catch { return null; } },
    set: (s) => (s ? sessionStorage.setItem('studio', JSON.stringify(s)) : sessionStorage.removeItem('studio')),
  };
  let session = practice ? null : saved.get();

  const send = async (path, body, token, method = 'POST') => {
    let res;
    try {
      res = await fetch(url.replace(/\/+$/, '') + path, {
        method, cache: 'no-store', referrerPolicy: 'no-referrer',
        headers: { 'Content-Type': 'application/json', apikey: key, ...(token ? { Authorization: `Bearer ${token}` } : {}) },
        ...(body ? { body: JSON.stringify(body) } : {}),
      });
    } catch { throw new Problem("Can't reach the server. Check your internet and try again."); }
    return { status: res.status, data: await res.json().catch(() => null) };
  };
  const signIn = async (grant, body) => {
    const { status, data } = await send(`/auth/v1/token?grant_type=${grant}`, body);
    if (status === 429) throw new Problem('Too many tries. Wait a few minutes.');
    if (status >= 500) throw new Problem('The server has a problem right now. Try again soon.');
    if (status !== 200 || !data || !data.access_token) return false;
    keep(data);
    return true;
  };
  const keep = (data) => { session = { access: data.access_token, refresh: data.refresh_token }; saved.set(session); };
  /** Whether this sign-in has given the phone code (only decides what to show; the server checks for itself). */
  const full = () => {
    try { return JSON.parse(atob(session.access.split('.')[1].replace(/-/g, '+').replace(/_/g, '/'))).aal === 'aal2'; } catch { return false; }
  };
  /** Calls the sign-in server as the person signed in. */
  const auth = async (path, body, method) => {
    const { status, data } = await send(`/auth/v1${path}`, body, session.access, method);
    if (status === 429) throw new Problem('Too many tries. Wait a few minutes.');
    if (status === 401 || status === 403) { signOut(); throw new SignedOut('Sign in again.'); }
    if (status >= 500) throw new Problem('The server has a problem right now. Try again soon.');
    return status < 300 ? data : null;
  };
  const signOut = (tell) => {
    if (tell && session) send('/auth/v1/logout?scope=local', {}, session.access).catch(() => {});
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

  const TABS = { Overview: overview, Players: people, Messages: messages, Game: game, Security: security };
  const ABOUT = {
    Overview: 'How Bubblop is doing', Players: 'Find a player, send a gift or fix a name', Messages: 'Send news and gifts into the game',
    Game: 'Change the game for everyone', Security: 'Who is signed in, and what was changed',
  };
  let tab = 'Overview', page, heading, about, turn = 0;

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
        await twoStep();
      }, error);
    } }, brand(), h('h1', {}, 'Sign in'), h('p', { className: 'soft' }, 'For Elishakov Studio only.'),
    h('label', {}, 'Email', email), h('label', {}, 'Password', password), button, error));
  };

  const brand = () => h('div', { className: 'brand' }, h('img', { src: 'icon.png', alt: '', width: 36, height: 36 }), h('span', {}, h('b', {}, 'Bubblop'), h('small', {}, 'Studio')));

  /** The second lock: a 6-number code from an authenticator app. The first time, it is set up here. */
  const twoStep = async () => {
    if (full()) return shell();
    const user = await auth('/user', null, 'GET');
    const factors = ((user && user.factors) || []).filter((f) => f.factor_type === 'totp');
    let factor = factors.find((f) => f.status === 'verified'), setup = null;
    if (!factor) {
      for (const f of factors) await auth(`/factors/${f.id}`, null, 'DELETE'); // Ones never finished.
      setup = factor = await auth('/factors', { factor_type: 'totp', friendly_name: `Phone ${Date.now()}` });
      if (!factor) throw new Problem("Two-step sign-in couldn't be set up. Try again.");
    }
    const error = h('p', { className: 'error', role: 'alert' });
    const code = h('input', { inputMode: 'numeric', autocomplete: 'one-time-code', pattern: '[0-9]{6}', maxLength: 6, required: true, className: 'code' });
    const button = h('button', { className: 'main' }, 'Continue');
    const qr = setup && setup.totp.qr_code;
    app.replaceChildren(h('form', { className: 'card login', onsubmit: (e) => {
      e.preventDefault();
      run(button, async () => {
        const c = await auth(`/factors/${factor.id}/challenge`, {});
        const data = c && await auth(`/factors/${factor.id}/verify`, { challenge_id: c.id, code: code.value });
        code.value = '';
        if (!data || !data.access_token) throw new Problem("That code didn't work. Wait for the next one and try again.");
        keep(data);
        shell();
      }, error);
    } }, brand(), h('h1', {}, setup ? 'Protect this page' : 'Enter your code'),
    setup ? [h('p', { className: 'soft' }, 'From now on, signing in also needs a code from your phone. Scan this with an authenticator app, such as Google Authenticator.'),
      h('img', { className: 'qr', alt: 'QR code for your authenticator app', src: qr.startsWith('data:') ? qr : `data:image/svg+xml;charset=utf-8,${encodeURIComponent(qr)}` }),
      h('details', {}, h('summary', {}, "Can't scan it?"), h('p', { className: 'soft small' }, 'Type this key into the app:'), h('p', { className: 'secret' }, setup.totp.secret))]
      : h('p', { className: 'soft' }, 'Open your authenticator app and type the 6 numbers for Bubblop.'),
    h('label', {}, '6-number code', code), h('div', { className: 'row' }, button, h('button', { type: 'button', onclick: () => { signOut(true); showLogin(); } }, 'Cancel')), error));
    code.focus();
  };

  // Signed out after 15 minutes without a click or a key.
  let lastUse = Date.now();
  for (const kind of ['pointerdown', 'keydown']) document.addEventListener(kind, () => { lastUse = Date.now(); }, true);
  const checkIdle = () => {
    if (!session || Date.now() - lastUse < 15 * 60e3) return;
    signOut(true);
    closeDialogs();
    showLogin('Signed out because the page was not used for 15 minutes.');
  };
  setInterval(checkIdle, 20e3);
  document.addEventListener('visibilitychange', checkIdle);

  const shell = () => {
    page = h('div');
    heading = h('h1');
    about = h('p', { className: 'soft' });
    app.replaceChildren(h('div', { className: 'layout' },
      h('aside', {}, brand(),
        h('nav', { 'aria-label': 'Pages' }, Object.keys(TABS).map((name) => h('button', { type: 'button', onclick: () => go(name) }, icon(name), h('span', {}, name)))),
        !practice && h('button', { type: 'button', className: 'out', onclick: () => { signOut(true); showLogin(); } }, 'Sign out')),
      h('main', {}, practice && h('div', { className: 'practice' }, h('strong', {}, 'Practice mode. '), 'These players are made up. Nothing here changes the real game.'),
        h('header', {}, heading, about), page)));
    go(tab);
  };
  const go = (name) => {
    tab = name;
    turn++;
    lastUse = Date.now();
    heading.textContent = name;
    about.textContent = ABOUT[name];
    for (const b of app.querySelectorAll('nav button')) b.textContent === name ? b.setAttribute('aria-current', 'page') : b.removeAttribute('aria-current');
    page.replaceChildren(h('div', { className: 'card soft' }, 'Loading…'));
    run(null, () => TABS[name]());
  };
  /** Puts [kids] on the page, unless another page was opened while loading. */
  const show = (mine, ...kids) => { if (mine === turn) page.replaceChildren(...kids.filter(Boolean)); };

  async function overview() {
    const mine = turn;
    const o = await call('studio_overview');
    const stat = (n, text) => h('div', { className: 'card stat' }, h('span', { className: 'soft' }, text), h('b', {}, num(n)));
    const boost = on(o.settings.boost_ends) && o.settings.coin_boost > 1;
    const row = (k, v) => [h('dt', {}, k), h('dd', {}, v)];
    show(mine,
      h('div', { className: 'quick' }, [
        ['Tell players about an update', () => { kind = 'update'; go('Messages'); }], ['Send everyone a gift', () => { kind = 'gift'; go('Messages'); }],
        ['Start double coins or a sale', () => go('Game')], ['Find a player', () => go('Players')],
      ].map(([t, f]) => h('button', { type: 'button', onclick: f }, t))),
      o.hidden > 0 && h('div', { className: 'notice row between' },
        h('span', {}, o.hidden === 1 ? '1 reported name is waiting for you to check.' : `${num(o.hidden)} reported names are waiting for you to check.`),
        h('button', { type: 'button', className: 'main', onclick: () => { filter = 'reported'; search = ''; go('Players'); } }, 'Check names')),
      h('div', { className: 'stats' }, stat(o.players, 'All players'), stat(o.today, 'Played today'), stat(o.week, 'Played this week'), stat(o.new_week, 'New this week')),
      h('div', { className: 'two' },
        h('div', { className: 'card' }, h('h2', {}, 'New players per day'), h('p', { className: 'soft small' }, 'Last 14 days'), chart(o.days)),
        h('div', { className: 'card' }, h('h2', {}, 'In the game right now'),
          h('dl', {}, row('Level coins', boost ? `${o.settings.coin_boost === 2 ? 'Double' : 'Triple'} until ${new Date(o.settings.boost_ends).toLocaleString('en', { weekday: 'short', hour: 'numeric', minute: '2-digit' })}` : 'Normal'),
            row('Shop', on(o.settings.sale_ends) && o.settings.sale ? `${o.settings.sale}% off` : 'Normal prices'),
            row('Bots on Ranks', o.settings.crew ? 'On' : 'Off'), row('Weekly prizes', o.settings.prizes.map(num).join(' / '))),
          h('button', { type: 'button', onclick: () => go('Game') }, 'Change the game'))),
      h('p', { className: 'soft small' }, 'Looks, sounds and levels are part of the app, so changing those still needs a new version.'));
  }

  /** One bar a day. Point at, tap or tab to a day to read it. */
  const chart = (days) => {
    const top = Math.max(1, ...days.map((d) => d.new));
    const short = (d) => new Date(`${d}T12:00`).toLocaleDateString('en', { day: 'numeric', month: 'short' });
    const all = `${num(days.reduce((n, d) => n + d.new, 0))} new players in 14 days`;
    const says = h('p', { className: 'small says' }, all);
    // Heights are classes in twentieths: the page allows no inline styles.
    return h('div', {}, says, h('div', { className: 'bars', onpointerleave: () => { says.textContent = all; } }, days.map((d) => {
      const tell = () => { says.textContent = `${short(d.day)}: ${d.new === 1 ? '1 new player' : `${num(d.new)} new players`}`; };
      return h('div', { className: 'bar', tabIndex: 0, role: 'img', 'aria-label': `${short(d.day)}: ${d.new}`, onpointerenter: tell, onfocus: tell }, h('i', { className: `h${d.new ? Math.max(1, Math.round(d.new / top * 20)) : 0}` }));
    })), h('div', { className: 'row between soft small' }, h('span', {}, short(days[0].day)), h('span', {}, 'Today')));
  };

  // Players
  let filter = 'all', search = '', sort = 'seen';
  async function people() {
    const mine = turn;
    const list = h('ul', { className: 'list' }), count = h('p', { className: 'soft small' }), more = h('button', { type: 'button', hidden: true }, 'Show more');
    let from = 0, asked = 0;
    const load = async (again) => {
      const id = ++asked;
      if (again) from = 0;
      const r = await call('studio_players', { p_search: search, p_show: filter, p_from: from, p_sort: sort });
      if (id !== asked) return; // A newer search was typed.
      if (again) list.replaceChildren();
      from += r.players.length;
      count.textContent = r.total ? `${num(r.total)} ${r.total === 1 ? 'player' : 'players'}` : 'No players found.';
      more.hidden = from >= r.total;
      list.append(...r.players.map((p) => h('li', {}, h('button', { type: 'button', className: 'person', onclick: () => person(p, () => run(null, () => load(true))) },
        h('span', {}, h('b', {}, p.name), tags(p), h('br'), h('span', { className: 'soft small' }, `${num(p.levels)} levels · ${num(p.stars)} stars${sort === 'best' ? ` · best ${num(p.best)}` : sort === 'week' ? ` · ${num(p.week_points)} points this week` : ''}`)),
        h('span', { className: 'soft small' }, sort === 'joined' ? `joined ${when(p.joined)}` : `played ${when(p.seen)}`)))));
    };
    more.addEventListener('click', () => run(more, () => load(false)));
    let typing;
    const box = h('input', { type: 'search', value: search, placeholder: 'Player name', oninput: () => {
      search = box.value;
      clearTimeout(typing);
      typing = setTimeout(() => run(null, () => load(true)), 300);
    } });
    const pick = h('select', { onchange: () => { filter = pick.value; run(null, () => load(true)); } },
      [['all', 'Everyone'], ['new', 'New this week'], ['away', 'Not played for a week'], ['reported', 'Reported or hidden']].map(([v, t]) => h('option', { value: v, selected: v === filter }, t)));
    const order = h('select', { onchange: () => { sort = order.value; run(null, () => load(true)); } },
      [['seen', 'Last played'], ['joined', 'Newest'], ['stars', 'Most stars'], ['week', 'Most points this week'], ['best', 'Best Classic score']].map(([v, t]) => h('option', { value: v, selected: v === sort }, t)));
    await load(true);
    show(mine, h('div', { className: 'card' }, h('div', { className: 'grid three' }, h('label', {}, 'Search', box), h('label', {}, 'Show', pick), h('label', {}, 'Order', order)),
      count, h('p', { className: 'soft small' }, 'Press a player to see more and to change things.'), list, more),
    help('What do the labels mean?', ['1 or 2 reports: some players think the name is not OK. It still shows on Ranks.',
      'Check name: 3 players reported it, so it is off Ranks until you decide.', 'Hidden by you: you took them off Ranks. They can still play.',
      'A name is not OK if it is rude, mean, about private things (a phone number, a full name) or pretends to be the studio.']));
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
      h('div', { className: 'acts' },
        (p.hidden || p.reports > 0) && h('p', { className: 'soft' }, p.blocked ? 'Everyone can see them on Ranks again.' : 'Nothing wrong with the name: clears the reports and keeps them on Ranks.'),
        (p.hidden || p.reports > 0) && h('button', { type: 'button', onclick: (e) => run(e.currentTarget, act('show', 'Done. They are on Ranks.'), error) }, p.blocked ? 'Show on Ranks' : 'Name is fine'),
        !p.blocked && h('p', { className: 'soft' }, 'Nobody sees them on Ranks. They can still play.'),
        !p.blocked && h('button', { type: 'button', className: 'bad', onclick: (e) => run(e.currentTarget, act('hide', 'Hidden from Ranks.'), error) }, 'Hide from Ranks'),
        h('p', { className: 'soft' }, 'Removes their name and scores for good.'),
        h('button', { type: 'button', className: 'bad', onclick: () => confirmFirst(`Delete ${p.name}?`,
          "This removes their name and scores from the server and can't be undone. If they still play, the game signs them up again. To keep someone off Ranks, use Hide instead.",
          'Delete', act('delete', 'Player deleted.')) }, 'Delete')),
      h('div', { className: 'row end' }, h('button', { type: 'button', onclick: () => d.close() }, 'Close')));
  };

  // Messages
  let compose = null, kind = 'message';
  const KINDS = { message: 'Message', gift: 'Gift', update: 'New version' };
  const IDEAS = {
    message: [['Thank you', 'Thank you!', 'Thank you for playing Bubblop. You are the best!'], ['Sorry', 'Sorry about the bug', 'Something went wrong and we fixed it. Thank you for waiting!'], ['Holidays', 'Happy holidays!', 'Have a wonderful holiday, from all of us.']],
    gift: [['Thank you', 'Thank you!', 'Here is a little gift for playing Bubblop.'], ['Sorry', 'Sorry about the bug', 'We fixed it. Here is a gift for waiting.'], ['Come back', 'We missed you!', 'Welcome back! Here is something to start with.']],
    update: [['Update', 'New version is ready!', 'Update Bubblop to get the newest levels and fixes.']],
  };
  const PEOPLE = { all: 'Everyone', future: 'Everyone, and new players later', new: 'New this week', away: 'Not played for a week', top: "This week's top 10" };
  async function messages() {
    const mine = turn, to = compose;
    compose = null;
    const [letters, o] = await Promise.all([call('studio_letters'), call('studio_overview')]);
    const type = kind;
    kind = 'message';
    const title = h('input', { maxLength: 40, required: true, placeholder: 'Thank you!' });
    const body = h('textarea', { maxLength: 300, placeholder: 'Write something nice' });
    const coins = h('input', { type: 'number', min: 0, max: 10000, step: 1, value: 0 });
    const item = h('select', {}, h('option', { value: '' }, 'None'), Object.entries(ITEMS).map(([v, t]) => h('option', { value: v }, t)));
    const count = h('input', { type: 'number', min: 1, max: 20, step: 1, value: 1 });
    const days = h('select', {}, [[7, '1 week'], [30, '1 month'], [90, '3 months']].map(([v, t]) => h('option', { value: v, selected: v === 30 }, t)));
    const sizes = { all: o.players, future: o.players, new: o.new_week, away: o.away, top: o.top };
    const people = h('select', {}, Object.entries(PEOPLE).map(([v, t]) => h('option', { value: v }, `${t} (${num(sizes[v])})`)));
    const build = h('input', { type: 'number', min: 1, max: 100000, step: 1, required: true, placeholder: '16' });
    const phone = h('select', {}, [['android', 'Android phones'], ['ios', 'iPhones'], ['', 'All phones']].map(([v, t]) => h('option', { value: v }, t)));
    const start = h('input', { type: 'datetime-local' });
    const error = h('p', { className: 'error', role: 'alert' });
    const button = h('button', { className: 'main' }, 'Send');
    const gifts = type === 'gift';
    const letter = () => ({ title: title.value.trim(), body: body.value.trim(), coins: gifts ? +coins.value || 0 : 0, item: gifts ? item.value : '', count: gifts && item.value ? +count.value || 0 : 0 });
    const later = () => (start.value && new Date(start.value) > new Date() ? new Date(start.value) : null);
    const preview = h('div', { className: 'preview' });
    const draw = () => {
      const l = letter(), g = gift(l);
      preview.replaceChildren(h('div', { className: 'soft small' }, type === 'update' ? 'New version' : g ? 'A gift for you' : 'A message for you'), h('h3', {}, l.title || 'Title'),
        h('div', { className: 'body' }, l.body), type === 'update' ? h('div', { className: 'fake' }, 'Update') : '', g ? h('div', { className: 'gift' }, g) : '', h('div', { className: 'soft small' }, 'from Elishakov Studio'));
      button.textContent = later() ? 'Plan it' : 'Send';
    };
    const form = h('form', { className: 'card compose', oninput: draw, onsubmit: (e) => {
      e.preventDefault();
      const l = letter();
      const work = async () => {
        await call('studio_send', { p_player: to && to.id, p_title: l.title, p_body: l.body, p_coins: l.coins, p_item: l.item, p_count: l.count, p_days: +days.value,
          p_group: to || type === 'update' ? 'all' : people.value, p_start: later() && later().toISOString(), p_build: type === 'update' ? +build.value : 0, p_phone: type === 'update' ? phone.value : '' });
        toast(later() ? `Planned for ${until(later())}.` : to ? `Sent to ${to.name}.` : 'Sent.');
        go('Messages');
      };
      error.textContent = '';
      if (!l.title) { error.textContent = PROBLEMS.no_title; return; }
      if (gifts && !gift(l)) { error.textContent = 'Add coins or a booster, or choose Message instead.'; return; }
      if (to) { run(button, work, error); return; }
      const who = type === 'update' ? 'Everyone with an older version' : PEOPLE[people.value];
      confirmFirst(later() ? 'Plan this?' : 'Send this?', h('span', {}, h('b', {}, who), ` will see "${l.title}"${gift(l) ? ` and get ${gift(l)}` : ''}${later() ? `, from ${until(later())}` : ' the next time they open the game'}.`),
        later() ? 'Plan it' : 'Send', work, false);
    } },
    h('div', { className: 'row between' }, h('h2', {}, to ? `Send to ${to.name}` : 'Send something new'),
      to ? h('button', { type: 'button', onclick: () => go('Messages') }, 'Send to more players')
        : h('button', { type: 'button', onclick: () => go('Players') }, 'Choose one player')),
    h('div', { className: 'whole' }, h('div', { className: 'kinds', role: 'group', 'aria-label': 'What to send' }, Object.entries(KINDS).filter(([v]) => !(to && v === 'update')).map(([v, t]) =>
      h('button', { type: 'button', 'aria-pressed': String(v === type), onclick: () => { kind = v; compose = to; go('Messages'); } }, t))),
    h('p', { className: 'soft' }, { message: 'Just words: news, or a thank you.', gift: 'Words with coins or boosters inside.', update: 'Tells players with an older version to update, with a button that opens the store. Send it after the new version is out.' }[type])),
    h('div', { className: 'row ideas' }, h('span', { className: 'soft small' }, 'Fill in for me:'), IDEAS[type].map(([n, t, b]) => h('button', { type: 'button', onclick: () => { title.value = t; body.value = b; draw(); } }, n))),
    h('label', {}, 'Title', title), h('label', {}, 'Message', body),
    gifts && h('div', { className: 'grid three' }, h('label', {}, 'Coins', coins), h('label', {}, 'Booster', item), h('label', {}, 'How many', count)),
    type === 'update' && h('div', { className: 'grid' }, h('label', {}, 'New build number', build), h('label', {}, 'For', phone)),
    type === 'update' && h('p', { className: 'soft small' }, 'The build number is the one in brackets in the store, such as 16. It must be higher than the one players have now: anyone who already has it sees nothing. Your version is at the bottom of Settings in the game.'),
    !to && type !== 'update' && h('label', {}, 'Who gets it', people),
    h('div', { className: 'grid' }, h('label', {}, 'Start (empty means now)', start), h('label', {}, 'Keep it for', days)),
    h('div', { className: 'side' }, h('p', { className: 'soft small' }, 'How it looks in the game'), preview), h('div', { className: 'row end' }, button), error);
    draw();
    show(mine, form, help('Where do players see it?', ['It pops up on the home screen the next time they open the game with internet.', 'After that it stays in their Mailbox: the envelope under the Settings button.',
      'A new version also shows a "New version ready" line on the home screen until they update.', 'It is not a phone notification: players who do not open the game will not see it.', 'Players need a version of the game that has the Mailbox.']),
    h('div', { className: 'card' }, h('h2', {}, 'Sent and planned'),
      letters.length ? h('ul', { className: 'list' }, letters.map((l) => h('li', {},
        h('div', { className: 'row between' }, h('h3', {}, l.title), h('button', { type: 'button', className: 'bad', onclick: () => confirmFirst('Take it back?',
          'Players who already opened it keep what they got. Everyone else will not see it.', 'Take back',
          async () => { await call('studio_unsend', { p_letter: l.id }); toast('Taken back.'); go('Messages'); }) }, 'Take back')),
        l.body && h('p', { className: 'body' }, l.body), gift(l) && h('div', {}, h('b', {}, gift(l))),
        h('div', { className: 'soft small' }, `To ${l.to || (l.build ? `players older than build ${l.build}` : PEOPLE[l.group].toLowerCase())}${l.people ? ` (${num(l.people)})` : ''} · `,
          new Date(l.sent) > new Date() ? `starts ${until(l.sent)}` : `${when(l.sent)} · opened by ${num(l.opened)} · ${new Date(l.ends) > new Date() ? `ends ${day(l.ends)}` : 'ended'}`))))
        : h('p', { className: 'soft' }, 'Nothing sent yet.')));
  }

  // Game
  async function game() {
    const mine = turn;
    const [o, words] = await Promise.all([call('studio_overview'), call('studio_words', { p_add: null, p_remove: null })]);
    const s = o.settings;
    const boost = on(s.boost_ends) && s.coin_boost > 1, sale = on(s.sale_ends) && s.sale > 0;
    const set = (args, note) => async () => {
      await call('studio_set', { p_crew: null, p_boost: null, p_hours: null, p_prizes: null, p_sale: null, p_sale_hours: null, ...args() });
      toast(note);
      go('Game');
    };
    const times = h('select', {}, h('option', { value: 2 }, 'Double'), h('option', { value: 3 }, 'Triple'));
    const LONG = [[1, '1 hour'], [6, '6 hours'], [24, '1 day'], [48, '2 days'], [72, '3 days'], [168, '1 week']];
    const long = () => h('select', {}, LONG.map(([v, t]) => h('option', { value: v, selected: v === 24 }, t)));
    const hours = long(), saleHours = long();
    const off = h('select', {}, [10, 25, 50, 75].map((v) => h('option', { value: v, selected: v === 25 }, `${v}% off`)));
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
        h('p', { className: 'soft' }, 'Everyone gets more coins the first time they finish a level. A line on the home screen tells them.'),
        boost ? h('div', { className: 'row between' }, h('b', {}, `${s.coin_boost === 2 ? 'Double' : 'Triple'} coins until ${until(s.boost_ends)}`),
          h('button', { type: 'button', className: 'bad', onclick: (e) => run(e.currentTarget, set(() => ({ p_boost: 1 }), 'Coins are normal again.')) }, 'Stop now'))
          : h('div', {}, h('div', { className: 'grid' }, h('label', {}, 'Coins', times), h('label', {}, 'For', hours)),
            h('button', { type: 'button', className: 'main', onclick: (e) => run(e.currentTarget, set(() => ({ p_boost: +times.value, p_hours: +hours.value }), 'Started.')) }, 'Start double coins'))),
      h('div', { className: 'card' }, h('h2', {}, 'Shop sale'),
        h('p', { className: 'soft' }, 'Boosters, packs and level skips cost fewer coins. The shop and the home screen show it.'),
        sale ? h('div', { className: 'row between' }, h('b', {}, `${s.sale}% off until ${until(s.sale_ends)}`),
          h('button', { type: 'button', className: 'bad', onclick: (e) => run(e.currentTarget, set(() => ({ p_sale: 0 }), 'Prices are normal again.')) }, 'Stop now'))
          : h('div', {}, h('div', { className: 'grid' }, h('label', {}, 'Discount', off), h('label', {}, 'For', saleHours)),
            h('button', { type: 'button', className: 'main', onclick: (e) => run(e.currentTarget, set(() => ({ p_sale: +off.value, p_sale_hours: +saleHours.value }), 'The sale is on.')) }, 'Start the sale'))),
      h('form', { className: 'card', onsubmit: (e) => { e.preventDefault(); run(e.submitter, set(() => ({ p_prizes: prizes.map((i) => +i.value) }), 'Prizes saved.'), prizeError); } },
        h('h2', {}, 'Weekly prizes'), h('p', { className: 'soft' }, 'Coins for the best players each week, given on Monday. Type 0 for no prize.'),
        h('div', { className: 'grid4' }, ['1st', '2nd', '3rd', '4th to 10th'].map((t, i) => h('label', {}, t, prizes[i]))), h('button', { className: 'main' }, 'Save prizes'), prizeError),
      h('div', { className: 'card' }, h('h2', {}, 'Bots'), h('p', { className: 'soft' }, 'Made-up players that keep Ranks from looking empty. They never win prizes, and leave by themselves when 25 real players have joined.'), h('label', { className: 'switch' }, crew, h('span', {}, 'Bots join Ranks while few people play'))),
      h('form', { className: 'card', onsubmit: (e) => { e.preventDefault(); run(e.submitter, async () => { drawWords(await call('studio_words', { p_add: word.value, p_remove: null })); word.value = ''; }, wordError); } },
        h('h2', {}, 'Blocked words'), h('p', { className: 'soft' }, 'New names with these words are refused. Names people already have stay the same.'),
        h('div', { className: 'row' }, h('label', { className: 'grow' }, 'New word', word), h('button', {}, 'Block word')), wordError,
        h('details', {}, h('summary', {}, 'Show the blocked words'), wordList)),
      h('p', { className: 'small' }, 'Phones pick up changes the next time the game is opened with internet.'));
  }

  // Security
  async function security() {
    const mine = turn;
    const r = await call('studio_security');
    const name = (a) => {
      const system = /iPhone|iPad/.test(a) ? 'iPhone or iPad' : /Android/.test(a) ? 'Android' : /Windows/.test(a) ? 'Windows' : /Mac OS/.test(a) ? 'Mac' : 'Unknown device';
      const browser = /Edg/.test(a) ? 'Edge' : /Firefox/.test(a) ? 'Firefox' : /Chrome|CriOS/.test(a) ? 'Chrome' : /Safari/.test(a) ? 'Safari' : '';
      return browser ? `${system}, ${browser}` : system;
    };
    show(mine,
      h('div', { className: 'card' }, h('h2', {}, 'How this page is locked'), h('ul', { className: 'checks' },
        ['Only the studio account can open it.', 'Signing in needs your password and a code from your phone.', 'It signs out after 15 minutes without use.', 'The server checks all of this on every click.'].map((t) => h('li', {}, t)))),
      h('div', { className: 'card' }, h('div', { className: 'row between' }, h('h2', {}, 'Signed in now'),
        r.devices.length > 1 && h('button', { type: 'button', className: 'bad', onclick: () => confirmFirst('Sign out everywhere else?', 'Only this device stays signed in.', 'Sign out others', async () => {
          if (await auth('/logout?scope=others', {}) === null) throw new Problem('That did not work. Try again.');
          toast('Signed out everywhere else.');
          go('Security');
        }) }, 'Sign out everywhere else')),
      h('ul', { className: 'list' }, r.devices.map((d) => h('li', {}, h('b', {}, name(d.agent)), d.this && h('span', { className: 'tag' }, 'This device'),
        !d.full && h('span', { className: 'tag bad' }, 'No phone code yet'), h('div', { className: 'soft small' }, `Since ${when(d.since)}`)))),
      h('p', { className: 'soft small' }, "See one you don't know? Sign it out, then change your password in Supabase.")),
      h('div', { className: 'card' }, h('h2', {}, 'What was changed'), r.log.length
        ? h('ul', { className: 'list' }, r.log.map((l) => h('li', { className: 'row between' }, h('span', { className: 'body' }, l.what), h('span', { className: 'soft small' }, when(l.at)))))
        : h('p', { className: 'soft' }, 'Nothing yet.')));
  }

  if (practice) shell();
  else if (!ready) app.replaceChildren(h('main', { className: 'card login' }, brand(), h('h1', {}, 'Locked'), h('p', { className: 'soft' }, 'This page is not open yet.')));
  else if (session) run(null, twoStep);
  else showLogin();
})();
