'use strict';
// Fishing NUI. Lua sends: locale, hud, hints, catch, hideCatch, open, close.
// NUI posts: close, sell { species? }, buy { item, amount }.

const isNui = typeof GetParentResourceName === 'function';
const resource = isNui ? GetParentResourceName() : 'croqu3ta_fishing';

const ICONS = {
  journal: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M5 4h11a3 3 0 013 3v13H8a3 3 0 01-3-3z"/><path d="M5 17a3 3 0 013-3h11"/></svg>',
  market: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M3 12c4-5 11-6 15-3l3-3v12l-3-3c-4 3-11 2-15-3z"/><circle cx="8" cy="11" r=".8" fill="currentColor"/></svg>',
  shop: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M4 21L18 3"/><path d="M18 3v9a3 3 0 01-3 3"/><circle cx="15" cy="17" r="1.5"/></svg>',
};

const state = {
  t: {},
  catalog: { fish: [], items: {}, rarities: [] },
  panel: null,
  data: null,
  tab: 'all',
  rarity: null,
  amounts: {},
  busy: false,
};

const $ = (id) => document.getElementById(id);
const t = (key, vars) => {
  let s = state.t[key] || key;
  if (vars) for (const k in vars) s = s.split('{' + k + '}').join(vars[k]);
  return s;
};
const el = (tag, cls, text) => {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  if (text !== undefined) e.textContent = text;
  return e;
};
const money = (n) => '$' + Math.round(n).toLocaleString('en-US');
const kg = (n) => (Math.round(n * 100) / 100).toFixed(n >= 100 ? 1 : 2);
const fishInfo = (id) => state.catalog.fish.find((f) => f.id === id) || { id, name: id, rarity: 'common', zones: [], shape: 'classic' };
const rarityClass = (r) => 'r-' + r;

async function post(name, data = {}) {
  if (!isNui) return { ok: true };
  try {
    const res = await fetch(`https://${resource}/${name}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json; charset=UTF-8' },
      body: JSON.stringify(data),
    });
    return await res.json();
  } catch (e) {
    return { ok: false };
  }
}

let toastTimer;
function toast(text, error) {
  if (!text) return;
  $('toast-text').textContent = text;
  $('toast').classList.toggle('error', !!error);
  $('toast').classList.remove('hidden');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => $('toast').classList.add('hidden'), 2600);
}

// ---------- HUD ----------
function hud(msg) {
  const mode = msg.mode;
  $('hud-cast').classList.toggle('hidden', mode !== 'cast');
  $('hud-wait').classList.toggle('hidden', mode !== 'wait');
  $('hud-bite').classList.toggle('hidden', mode !== 'bite');
  $('reel').classList.toggle('hidden', mode !== 'reel');
  if (mode === 'cast') {
    $('cast-arc').setAttribute('stroke-dashoffset', String(100 - Math.round(msg.power * 100)));
    $('cast-label').textContent = t('hud_power');
    $('cast-guide').textContent = t('guide_cast');
    $('cast-key').classList.toggle('on', !!msg.held);
  } else if (mode === 'wait') {
    $('wait-label').textContent = t('hud_waiting');
  } else if (mode === 'bite') {
    $('bite-label').textContent = t('hud_bite');
    const bar = $('bite-timer');
    bar.style.transition = 'none';
    bar.style.width = '100%';
    requestAnimationFrame(() => requestAnimationFrame(() => {
      bar.style.transition = `width ${msg.reaction}ms linear`;
      bar.style.width = '0%';
    }));
  } else if (mode === 'reel') {
    const top = (v) => ((1 - v) * 100).toFixed(2) + '%';
    $('reel-zone').style.top = top(msg.high);
    $('reel-zone').style.height = ((msg.high - msg.low) * 100).toFixed(2) + '%';
    $('reel-danger').style.height = ((1 - msg.danger) * 100).toFixed(2) + '%';
    $('reel-needle').style.top = top(msg.t);
    const p = Math.max(0, Math.min(1, msg.progress));
    $('reel-progress').setAttribute('stroke-dashoffset', (150.8 * (1 - p)).toFixed(1));
    $('reel-pct').textContent = Math.round(p * 100) + '%';
    $('reel').classList.toggle('hot', msg.t >= msg.danger);
    $('reel-label').textContent = t('hud_tension');
    $('reel-key').classList.toggle('on', !!msg.held);
    $('g-hold').textContent = t('guide_hold');
    $('g-release').textContent = t('guide_release');
    $('g-zone').textContent = t('guide_zone');
  }
}

function hints(list) {
  const box = $('hints');
  box.textContent = '';
  if (!list || !list.length) return box.classList.add('hidden');
  for (const h of list) {
    const s = el('span', 'hint');
    s.append(el('span', 'key', h.key), el('span', null, h.label));
    box.append(s);
  }
  box.classList.remove('hidden');
}

function showCatch(c) {
  const card = $('catch');
  card.className = 'catch ' + rarityClass(c.fish.rarity);
  if (c.fish.rarity === 'epic' || c.fish.rarity === 'legendary') card.classList.add('reveal');
  $('catch-rarity').querySelector('span').textContent = t('rarity_' + c.fish.rarity);
  const rec = $('catch-record');
  rec.classList.toggle('hidden', !c.record);
  rec.textContent = c.record === 'first' ? t('first_catch') : t('new_record');
  $('catch-art').innerHTML = fishSvg(c.fish.shape);
  $('catch-name').textContent = c.name;
  const sub = [t('zone_' + c.zone)];
  if (c.fish.time !== 'any') sub.push(t('time_' + c.fish.time));
  if (c.fish.rain) sub.push(t('rain'));
  $('catch-sub').textContent = sub.join(' · ');
  $('k-weight').textContent = t('weight');
  $('k-length').textContent = t('length');
  $('k-value').textContent = t('value');
  $('catch-weight').innerHTML = `${kg(c.weight)}<small>KG</small>`;
  $('catch-length').innerHTML = c.size >= 100 ? `${(c.size / 100).toFixed(2)}<small>M</small>` : `${c.size}<small>CM</small>`;
  $('catch-value').textContent = money(c.value);
  const lvl = $('catch-level');
  lvl.textContent = c.levelUp ? t('level_up', { level: c.level }) : t('level_short', { level: c.level });
  lvl.classList.toggle('up', !!c.levelUp);
  $('catch-bar').style.width = '0%';
  requestAnimationFrame(() => { $('catch-bar').style.width = Math.round(c.progress * 100) + '%'; });
  $('catch-xp').textContent = t('xp_gain', { xp: c.xp });
}

// ---------- panels ----------
function tabButton(id, label) {
  const b = el('button', 'tab', label);
  b.setAttribute('role', 'tab');
  b.setAttribute('aria-selected', String(state.tab === id));
  b.onclick = () => { state.tab = id; render(); };
  return b;
}

function chip(label, pressed, onClick, rarity) {
  const c = el('button', 'chip' + (rarity ? ' ' + rarityClass(rarity) : ''));
  if (rarity) c.append(el('i'));
  c.append(document.createTextNode(label));
  c.setAttribute('aria-pressed', String(!!pressed));
  c.onclick = onClick;
  return c;
}

function head(icon, title, caption) {
  $('p-icon').innerHTML = ICONS[icon];
  $('p-title').textContent = title;
  $('p-caption').textContent = caption;
}

function renderJournal() {
  const d = state.data;
  const entries = d.entries || {};
  const all = state.catalog.fish;
  const caught = all.filter((f) => entries[f.id]).length;
  head('journal', t('journal'), t('journal_progress', { caught, total: all.length }));

  const top = $('p-top');
  top.textContent = '';
  const sum = el('div', 'summary');
  const lvl = el('div', 'sum');
  const lvlRow = el('div', 'xp label');
  const bar = el('div', 'bar');
  const fill = el('i');
  fill.style.width = Math.round(d.progress * 100) + '%';
  bar.append(fill);
  lvlRow.append(bar, el('span', null, d.xp + ' XP'));
  lvl.append(el('span', 'sum-k label', t('level')), el('span', 'sum-v', String(d.level)), lvlRow);
  const tot = el('div', 'sum');
  tot.append(el('span', 'sum-k label', t('total_catches')), el('span', 'sum-v', String(d.total)));
  const pct = el('div', 'sum');
  pct.append(el('span', 'sum-k label', t('completion')), el('span', 'sum-v', Math.round((caught / all.length) * 100) + '%'));
  sum.append(lvl, tot, pct);
  top.append(sum);

  const tabs = $('tabs');
  tabs.textContent = '';
  tabs.append(tabButton('all', t('filter_all')));
  for (const z of ['sea', 'lake']) tabs.append(tabButton(z, t('zone_' + z)));

  const chips = $('chips');
  chips.textContent = '';
  for (const r of state.catalog.rarities) {
    chips.append(chip(t('rarity_' + r), state.rarity === r, () => { state.rarity = state.rarity === r ? null : r; render(); }, r));
  }

  const list = $('list');
  list.className = 'list grid';
  list.textContent = '';
  const shown = all.filter((f) => (state.tab === 'all' || f.zones.includes(state.tab)) && (!state.rarity || f.rarity === state.rarity));
  if (!shown.length) list.append(el('div', 'empty', t('not_caught')));
  for (const f of shown) {
    const e = entries[f.id];
    const tile = el('div', 'spec ' + rarityClass(f.rarity) + (e ? '' : ' missing'));
    const art = el('div', 'spec-art');
    art.innerHTML = fishSvg(f.shape, 96, 38);
    tile.append(art, el('span', 'spec-rar label', t('rarity_' + f.rarity)));
    tile.append(el('span', 'card-title', e ? f.name : '? ? ?'));
    if (e) {
      tile.append(el('span', 'card-sub', `${t('record')} ${kg(e.record)} KG · ×${e.count}`));
      if (e.first) tile.append(el('span', 'card-sub', `${t('first_caught')} ${new Date(e.first * 1000).toLocaleDateString()}`));
    } else {
      const where = f.zones.map((z) => t('zone_' + z));
      if (f.time !== 'any') where.push(t('time_' + f.time));
      if (f.rain) where.push(t('rain'));
      tile.append(el('span', 'card-sub', where.join(' · ')));
    }
    list.append(tile);
  }

  const foot = $('p-foot');
  foot.textContent = '';
  foot.append(el('div', 'foot-note', t('pro_line')));
}

function renderMarket() {
  const d = state.data;
  head('market', t('market'), t('market_caption', { date: d.date }));
  const top = $('p-top');
  top.textContent = '';
  if (d.fod) {
    const f = fishInfo(d.fod);
    const c = el('div', 'chips');
    const tag = el('span', 'chip static warn', `${t('fish_of_day')} · ${f.name} +${Math.round((state.data.fodBonus || 0.5) * 100)}%`);
    c.append(tag);
    top.append(c);
  }
  $('tabs').textContent = '';
  $('chips').textContent = '';
  const list = $('list');
  list.className = 'list cols2';
  list.textContent = '';
  let total = 0;
  if (!d.rows.length) list.append(el('div', 'empty', t('no_fish')));
  for (const r of d.rows) {
    const f = fishInfo(r.id);
    total += r.total;
    const row = el('div', 'row ' + rarityClass(r.rarity));
    const tile = el('div', 'tile');
    tile.innerHTML = fishSvg(f.shape, 22, 12);
    const text = el('div', 'row-text');
    const titleRow = el('div', 'row-title');
    titleRow.append(el('span', 'card-title', f.name), el('span', 'chip static', '×' + r.count));
    const unit = el('span', 'price');
    const arrow = el('span', 'trend ' + (r.trend > 0 ? 'up' : r.trend < 0 ? 'down' : ''), r.trend > 0 ? '▲' : r.trend < 0 ? '▼' : '–');
    unit.append(arrow, document.createTextNode(`${money(r.unit)} ${t('each')}`));
    text.append(titleRow, unit);
    const end = el('div', 'row-end');
    const price = el('span', 'price');
    price.append(el('b', null, money(r.total)));
    const btn = el('button', 'btn small secondary', t('sell'));
    btn.onclick = () => action('sell', { species: r.id });
    end.append(price, btn);
    row.append(tile, text, end);
    list.append(row);
  }
  const foot = $('p-foot');
  foot.textContent = '';
  if (d.rows.length) {
    const all = el('button', 'btn', t('sell_all_total', { total: Math.round(total).toLocaleString('en-US') }));
    all.onclick = () => action('sell', {});
    foot.append(all);
  }
}

function statBar(label, value, text) {
  const s = el('div', 'pstat');
  const bar = el('div', 'bar');
  const fill = el('i');
  fill.style.width = Math.round(Math.max(0.04, Math.min(1, value)) * 100) + '%';
  bar.append(fill);
  s.append(el('span', 'pstat-k label', label), bar, el('span', 'pstat-v label', text));
  return s;
}

function renderShop() {
  const d = state.data;
  head('shop', t('shop'), t('shop_caption'));
  $('p-top').textContent = '';
  if (state.tab !== 'baits') state.tab = 'rods';
  const tabs = $('tabs');
  tabs.textContent = '';
  tabs.append(tabButton('rods', t('rods')), tabButton('baits', t('baits')));
  $('chips').textContent = '';
  const list = $('list');
  list.className = 'list products';
  list.textContent = '';
  const rows = state.tab === 'rods' ? d.rods : d.baits;
  for (const it of rows) {
    const card = el('div', 'product' + (it.locked ? ' locked' : ''));
    const art = el('div', 'product-art');
    art.innerHTML = itemSvg(it.item, 84);
    if (it.locked) {
      const lock = el('span', 'chip static product-lock', t('requires_level', { level: it.level }));
      art.append(lock);
    }
    card.append(art, el('span', 'card-title', state.catalog.items[it.item] || it.item));
    const stats = el('div', 'pstats');
    if (it.kind === 'rod') {
      stats.append(statBar(t('tolerance'), (it.tolerance - 0.8) / 0.6, '×' + it.tolerance.toFixed(2)));
    } else {
      stats.append(statBar(t('bite_speed'), (1 / it.bite - 0.8) / 0.8, '×' + (1 / it.bite).toFixed(2)));
    }
    stats.append(statBar(t('rare_bonus'), it.rare / 0.35, '+' + Math.round(it.rare * 100) + '%'));
    card.append(stats);
    const amount = state.amounts[it.item] || 1;
    const buyRow = el('div', 'product-buy');
    const price = el('span', 'price');
    price.append(el('b', null, money(it.price * amount)));
    if (it.kind === 'bait') price.append(document.createTextNode(' · ' + money(it.price) + ' ' + t('each')));
    buyRow.append(price);
    if (it.kind === 'bait') {
      const qty = el('div', 'qty');
      for (const n of [1, 10, 25]) qty.append(chip('×' + n, amount === n, () => { state.amounts[it.item] = n; render(); }));
      buyRow.append(qty);
    }
    const btn = el('button', 'btn', t('buy'));
    btn.disabled = it.locked;
    btn.onclick = () => action('buy', { item: it.item, amount });
    card.append(buyRow, btn);
    list.append(card);
  }
  $('p-foot').textContent = '';
}

function render() {
  if (state.panel === 'journal') renderJournal();
  else if (state.panel === 'market') renderMarket();
  else if (state.panel === 'shop') renderShop();
}

async function action(name, data) {
  if (state.busy) return;
  state.busy = true;
  const res = await post(name, data);
  state.busy = false;
  if (!res || !res.ok) return toast(res && res.message, true);
  state.data = res;
  toast(res.message);
  render();
}

function open(msg) {
  state.t = msg.locale || state.t;
  state.catalog = msg.catalog || state.catalog;
  state.panel = msg.panel;
  state.data = msg.data;
  state.tab = msg.panel === 'shop' ? 'rods' : 'all';
  state.rarity = null;
  $('close').setAttribute('aria-label', t('close'));
  $('sb-time').textContent = msg.clock || '';
  $('tablet').classList.remove('hidden');
  render();
}

function close() {
  state.panel = null;
  $('tablet').classList.add('hidden');
  $('toast').classList.add('hidden');
}

$('close').onclick = () => { close(); post('close'); };
document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape' && state.panel) { close(); post('close'); }
});

window.addEventListener('message', (e) => {
  const msg = e.data || {};
  switch (msg.action) {
    case 'locale': state.t = msg.locale || state.t; break;
    case 'hud': hud(msg); break;
    case 'hints': hints(msg.hints); break;
    case 'catch': showCatch(msg.catch); break;
    case 'hideCatch': $('catch').classList.add('hidden'); break;
    case 'open': open(msg); break;
    case 'close': close(); break;
  }
});
