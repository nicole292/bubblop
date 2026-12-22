// Practice mode: made-up players kept in this page's memory, answering the
// same calls as the real server (docs/leaderboard/supabase.sql).
window.practiceServer = () => {
  'use strict';
  const ago = (hours) => new Date(Date.now() - hours * 3600e3).toISOString();
  const names = ['BubblyFox', 'StarPopper', 'MangoTiger', 'Dropster', 'LunaPops', 'FizzyOtter27', 'ColorKing', 'PopRocket',
    'JellyBean88', 'CloudNine', 'TinyComet', 'Rainbow_Ray', 'ZigZag', 'BouncyBee'];
  let players = names.map((name, i) => ({
    id: 'p' + i, name, levels: 34 - i * 2, stars: 90 - i * 6, best: 21400 - i * 1300, week_points: 48000 - i * 3100,
    medals: 20 - i, hidden: i === 6, blocked: false, reports: i === 6 ? 3 : i === 9 ? 1 : 0,
    joined: ago(30 + i * 37), seen: ago(i * 7 + 1),
  }));
  let letters = [{ id: 1, to: null, title: 'Welcome!', body: 'Thank you for playing Bubblop.', coins: 100, item: 'bomb', count: 1,
    sent: ago(50), ends: ago(-600), opened: 9 }];
  let settings = { crew: true, coin_boost: 1, boost_ends: null, prizes: [500, 300, 200, 100] };
  let words = ['badword', 'example'];
  const joins = [0, 1, 1, 0, 2, 1, 0, 3, 1, 2, 1, 0, 2, 2];
  let log = [{ at: ago(50), what: 'Sent "Welcome!" to everyone' }];
  const note = (what) => log.unshift({ at: ago(0), what });
  const within = (iso, days) => Date.now() - new Date(iso) < days * 864e5;

  const calls = {
    studio_overview: () => ({
      players: players.length, today: players.filter((p) => within(p.seen, 1)).length,
      week: players.filter((p) => within(p.seen, 7)).length, new_week: players.filter((p) => within(p.joined, 7)).length,
      hidden: players.filter((p) => p.hidden && !p.blocked).length, settings,
      days: joins.map((n, i) => ({ day: ago((13 - i) * 24).slice(0, 10), new: n })),
    }),
    studio_players: ({ p_search, p_show, p_from }) => {
      const found = players.filter((p) => p.name.toLowerCase().includes(p_search.trim().toLowerCase()) &&
        (p_show !== 'reported' || p.hidden || p.reports) && (p_show !== 'new' || within(p.joined, 7)));
      return { total: found.length, players: found.slice(p_from, p_from + 50) };
    },
    studio_player: ({ p_player, p_do, p_name }) => {
      const p = players.find((x) => x.id === p_player);
      if (p_do === 'delete') players = players.filter((x) => x !== p);
      if (p_do === 'hide') p.hidden = p.blocked = true;
      if (p_do === 'show') { p.hidden = p.blocked = false; p.reports = 0; }
      if (p_do === 'rename') {
        if (!/^[A-Za-z0-9_]{3,14}$/.test(p_name)) return { error: 'bad_name' };
        if (players.some((x) => x !== p && x.name.toLowerCase() === p_name.toLowerCase())) return { error: 'taken' };
        p.name = p_name; p.hidden = p.blocked; p.reports = 0;
      }
      note(`${{ hide: 'Hid', show: 'Put back', rename: 'Renamed', delete: 'Deleted' }[p_do]} ${p.name}`);
      return { ok: true };
    },
    studio_send: (a) => {
      if (!a.p_title.trim()) return { error: 'no_title' };
      const to = a.p_player && players.find((p) => p.id === a.p_player).name;
      letters = [{ id: Date.now(), to, title: a.p_title, body: a.p_body, coins: a.p_coins, item: a.p_count ? a.p_item : '',
        count: a.p_item ? a.p_count : 0, sent: ago(0), ends: ago(-24 * a.p_days), opened: 0 }, ...letters];
      note(`Sent "${a.p_title}" to ${to || 'everyone'}`);
      return { ok: true };
    },
    studio_letters: () => letters,
    studio_unsend: ({ p_letter }) => { letters = letters.filter((l) => l.id !== p_letter); return { ok: true }; },
    studio_set: (a) => {
      if (a.p_crew != null) settings.crew = a.p_crew;
      if (a.p_prizes) settings.prizes = a.p_prizes;
      if (a.p_boost) { settings.coin_boost = a.p_boost; settings.boost_ends = a.p_boost > 1 ? ago(-a.p_hours) : null; }
      note('Changed the game settings');
      return settings;
    },
    studio_security: () => ({ log, devices: [{ since: ago(0.2), agent: navigator.userAgent, full: true, this: true }] }),
    studio_words: ({ p_add, p_remove }) => {
      const w = (p_add || '').trim().toLowerCase();
      if (w.length === 1) return { error: 'bad_word' };
      if (w && !words.includes(w)) words = [...words, w].sort();
      words = words.filter((x) => x !== p_remove);
      return words;
    },
  };
  return async (fn, args) => JSON.parse(JSON.stringify(calls[fn](args)));
};
