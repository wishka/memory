// Memory в браузере: лента, записи с фото, комментарии, люди, переписки,
// «Мгновения» и статистика автора. Тот же аккаунт и тот же API, что у
// приложения; секретные переписки читаются только на телефоне (ключи там).

import { Api, ApiError } from './api.js';
import { h, mount, linkify, avatar, toast, dialog } from './dom.js';
import { t, tf, ago, compact, lang, setLang } from './i18n.js';

const api = new Api();
const root = document.getElementById('app');

const MAX_TEXT = 2000;
const MAX_PHOTOS = 10;
/** Фото, видео и гифок в одном комментарии — как на сервере. */
const MAX_COMMENT_FILES = 4;
const MAX_MOMENT = 60;

const state = {
  feeds: {}, // kind → { items, next, loading, done }
  posts: new Map(), // id → запись (последняя известная)
  people: new Map(), // id → authorInfo
  chats: null,
  openChat: null, // { id, messages, el }
  unread: new Set(),
  rt: null,
};

// ==================== Ошибки ====================

function explain(e) {
  if (e instanceof ApiError) {
    if (e.status === 0) return t('Нет связи с сервером');
    if (e.status === 429) return t('Слишком много попыток — подождите 15 минут');
    return e.message || t('Не получилось');
  }
  return t('Не получилось');
}

function remember(info) {
  if (info && info.id) state.people.set(info.id, { ...state.people.get(info.id), ...info });
}

function person(id) {
  return state.people.get(id) || { id, name: '#' + id, handle: '', hue: 0 };
}

// ==================== Вход ====================

function loginScreen(mode = 'login') {
  let twoFactor = false;
  const login = h('input', { name: 'login', autocomplete: 'username', required: true, autocapitalize: 'none', spellcheck: 'false' });
  const password = h('input', { name: 'password', type: 'password', autocomplete: mode === 'login' ? 'current-password' : 'new-password', required: true, minlength: 6 });
  const name = h('input', { name: 'name', autocomplete: 'name', maxlength: 60 });
  const code = h('input', { name: 'code', inputmode: 'numeric', autocomplete: 'one-time-code', maxlength: 20 });
  const rememberBox = h('input', { type: 'checkbox', name: 'remember' });
  const error = h('p.error', { role: 'alert' });
  const codeRow = h('label.field', { hidden: true }, h('span', t('Код из приложения-аутентификатора или резервный код')), code);
  const submit = h('button.primary', { type: 'submit' }, mode === 'login' ? t('Войти') : t('Завести аккаунт'));

  const form = h('form.auth', {
    onsubmit: async (e) => {
      e.preventDefault();
      error.textContent = '';
      submit.disabled = true;
      try {
        if (mode === 'login') await api.login(login.value.trim(), password.value, twoFactor ? code.value.trim() : '', rememberBox.checked);
        else await api.register(login.value.trim(), password.value, name.value.trim(), rememberBox.checked);
        start();
      } catch (err) {
        if (err instanceof ApiError && err.data && err.data.twoFactor) {
          // Пароль верный — нужен второй фактор
          twoFactor = true;
          codeRow.hidden = false;
          submit.textContent = t('Подтвердить');
          if (code.value) error.textContent = explain(err);
          code.focus();
        } else {
          error.textContent = explain(err);
        }
      } finally {
        submit.disabled = false;
      }
    },
  },
  h('label.field', h('span', t('Логин')), login),
  mode === 'register' ? h('label.field', h('span', t('Имя')), name) : null,
  h('label.field', h('span', t('Пароль')), password),
  codeRow,
  h('label.check', rememberBox, h('span', t('Запомнить на этом компьютере'))),
  error,
  submit,
  h('button.link', { type: 'button', onclick: () => loginScreen(mode === 'login' ? 'register' : 'login') },
    mode === 'login' ? t('Нет аккаунта? Завести') : t('Уже есть аккаунт? Войти')));

  mount(root, h('main.auth-page',
    h('div.auth-card',
      h('div.brand', h('img', { src: '/web/icon.svg', alt: '', width: 56, height: 56 }), h('h1', 'Memory')),
      h('p.muted', t('Тот же аккаунт, что в приложении на телефоне.')),
      h('h2', mode === 'login' ? t('Вход') : t('Регистрация')),
      form,
      langSwitch())));
  login.focus();
}

function langSwitch() {
  return h('div.lang', { role: 'group', 'aria-label': t('Язык') },
    ['ru', 'en'].map((l) => h('button.chip' + (l === lang ? '.on' : ''), {
      type: 'button',
      'aria-pressed': String(l === lang),
      onclick: () => { setLang(l); api.signedIn ? shell() : loginScreen(); },
    }, l.toUpperCase())));
}

// ==================== Оболочка ====================

const NAV = [
  ['#/feed', '🏠', 'Лента'],
  ['#/explore', '✨', 'Интересное'],
  ['#/search', '🔎', 'Поиск'],
  ['#/chats', '💬', 'Переписки'],
  ['#/me', '👤', 'Профиль'],
  ['#/stats', '📈', 'Статистика'],
];

let main;

function shell() {
  main = h('main.content', { id: 'content', tabindex: '-1' });
  const me = api.me || {};
  remember(me);
  const nav = h('nav.side', { 'aria-label': 'Memory' },
    h('a.brand', { href: '#/feed' }, h('img', { src: '/web/icon.svg', alt: '', width: 32, height: 32 }), h('span', 'Memory')),
    NAV.map(([href, icon, label]) => h('a.nav', { href, dataset: { route: href } }, h('span.ic', { 'aria-hidden': 'true' }, icon), h('span.lbl', t(label)),
      href === '#/chats' ? h('span.badge', { hidden: true, id: 'chat-badge' }) : null)),
    h('a.primary.new', { href: '#/new' }, '＋ ', h('span.lbl', t('Новая запись'))),
    h('div.side-foot',
      h('div.me', avatar(me, 32), h('div', h('b', me.name || ''), h('div.muted', '@' + (me.handle || me.login || '')))),
      langSwitch(),
      h('button.link', { type: 'button', onclick: signOut }, t('Выйти'))));
  mount(root, h('div.layout', nav, main));
  route();
}

async function signOut() {
  if (state.rt) state.rt.stop();
  flushViews(true);
  await api.logout();
  location.hash = '';
  loginScreen();
}

function markNav(hash) {
  for (const a of root.querySelectorAll('a.nav')) {
    const on = hash.startsWith(a.dataset.route) || (a.dataset.route === '#/feed' && (hash === '' || hash === '#/'));
    a.classList.toggle('on', on);
    if (on) a.setAttribute('aria-current', 'page'); else a.removeAttribute('aria-current');
  }
}

function route() {
  if (!api.signedIn) { loginScreen(); return; }
  if (!main || !root.contains(main)) { shell(); return; }
  const hash = location.hash || '#/feed';
  markNav(hash);
  const [, section, id] = hash.split('/');
  state.openChat = null;
  window.scrollTo(0, 0);
  switch (section) {
    case 'explore': return feedPage('explore');
    case 'post': return postPage(Number(id));
    case 'u': return userPage(Number(id));
    case 'me': return userPage(api.me.id);
    case 'stats': return statsPage(7);
    case 'new': return composerPage();
    case 'search': return searchPage();
    case 'chats': return chatsPage();
    case 'chat': return chatPage(Number(id));
    default: return feedPage('feed');
  }
}

function page(title, ...children) {
  mount(main, h('header.page-head', h('h1', title)), children);
  document.title = title + ' · Memory';
  return main;
}

// ==================== Лента ====================

function feedPage(kind) {
  const list = h('div.list');
  const more = h('div.more');
  page(kind === 'feed' ? t('Лента') : t('Интересное'),
    h('div.tabs', { role: 'tablist' },
      h('a.chip' + (kind === 'feed' ? '.on' : ''), { href: '#/feed', role: 'tab', 'aria-selected': String(kind === 'feed') }, t('Друзья')),
      h('a.chip' + (kind === 'explore' ? '.on' : ''), { href: '#/explore', role: 'tab', 'aria-selected': String(kind === 'explore') }, t('Интересное'))),
    list, more);
  // Свежая лента при каждом открытии
  state.feeds[kind] = { items: [], next: null, done: false, loading: false };
  loadMore(kind, list, more);
}

async function loadMore(kind, list, more) {
  const f = state.feeds[kind];
  if (f.loading || f.done) return;
  f.loading = true;
  mount(more, h('p.muted', t('Загружаем…')));
  try {
    const page = await api.get('/v1/' + kind, { limit: 20, cursor: f.next });
    for (const p of page.items) {
      keepPost(p);
      f.items.push(p.id);
      list.append(postCard(p));
    }
    f.next = page.next;
    f.done = !page.next;
    if (!f.items.length) {
      mount(more, h('p.empty', kind === 'feed' ? t('Здесь будут записи тех, на кого вы подписаны. Найти людей — в «Поиске».') : t('Пока пусто.')));
    } else if (f.done) {
      mount(more, h('p.muted.center', '✦ ' + t('Вы всё посмотрели')));
    } else {
      const btn = h('button.ghost', { type: 'button', onclick: () => loadMore(kind, list, more) }, t('Ещё'));
      mount(more, btn);
      // Докрутили до низа — следующая страница сама
      const io = new IntersectionObserver((entries) => {
        if (entries.some((e) => e.isIntersecting)) { io.disconnect(); loadMore(kind, list, more); }
      }, { rootMargin: '600px' });
      io.observe(btn);
    }
  } catch (e) {
    mount(more, h('p.error', explain(e)), h('button.ghost', { type: 'button', onclick: () => loadMore(kind, list, more) }, t('Ещё')));
  } finally {
    f.loading = false;
  }
}

function keepPost(p) {
  remember(p.authorInfo);
  for (const c of p.commentList || []) remember(c.authorInfo);
  for (const w of p.withInfo || []) remember(w);
  state.posts.set(p.id, p);
}

// ==================== Карточка записи ====================

function postCard(p, { full = false } = {}) {
  const author = p.authorInfo || person(p.author);
  const mine = p.author === api.me.id;
  const likeBtn = h('button.act', { type: 'button', 'aria-pressed': String(!!p.liked) });
  const paintLike = () => {
    likeBtn.replaceChildren(h('span', { 'aria-hidden': 'true' }, p.liked ? '♥' : '♡'), ' ', compact(p.likes), h('span.sr', ' ' + t('Нравится')));
    likeBtn.classList.toggle('on', !!p.liked);
    likeBtn.setAttribute('aria-pressed', String(!!p.liked));
  };
  paintLike();
  likeBtn.addEventListener('click', async () => {
    const was = p.liked;
    p.liked = !was;
    p.likes = Math.max(0, p.likes + (was ? -1 : 1));
    paintLike();
    try {
      await api.call(was ? 'DELETE' : 'PUT', `/v1/posts/${p.id}/like`);
    } catch (e) {
      p.liked = was;
      p.likes = Math.max(0, p.likes + (was ? 1 : -1));
      paintLike();
      toast(explain(e), 'bad');
    }
  });

  const card = h('article.card.post', { dataset: { id: String(p.id) }, 'aria-label': author.name },
    h('header.post-head',
      h('a.who', { href: '#/u/' + p.author }, avatar(author, 40),
        h('div', h('b', author.name), h('div.muted', '@' + (author.handle || ''), ' · ',
          h('time', { datetime: new Date(p.createdAt || Date.now()).toISOString(), title: new Date(p.createdAt || Date.now()).toLocaleString() },
            p.publishAt ? '⏰ ' + new Date(p.publishAt).toLocaleString() : ago(p.createdAt || Date.now())),
          p.editedAt ? ' · ' + t('изменено') : ''))),
      menu(p, mine)),
    p.series && p.series.title ? h('div.series', '📖 ', p.series.title, p.series.part ? ' · ' + tf('часть %s', p.series.part) : '') : null,
    p.checkIn ? checkInLine(p) : null,
    p.text ? h('div.text' + (full ? '' : '.clamp'), linkify(p.text)) : null,
    p.media && p.media.length ? mediaBlock(p.media) : null,
    p.poll ? pollBlock(p.poll) : null,
    p.place && p.place.title ? h('div.muted', '📍 ', p.place.title) : null,
    p.note ? noteCard(p) : null,
    h('footer.actions',
      likeBtn,
      h('a.act', { href: '#/post/' + p.id }, h('span', { 'aria-hidden': 'true' }, '💬'), ' ', compact(p.comments || 0), h('span.sr', ' ' + t('Комментарии')))),
    !full && p.commentList && p.commentList.length
      ? h('a.peek', { href: '#/post/' + p.id }, p.commentList.map((c) => h('div', h('b', (c.authorInfo || person(c.author)).name), ' ', c.text)))
      : null);
  if (!mine) watchView(card, p.id);
  return card;
}

function menu(p, mine) {
  const items = [
    h('button', { type: 'button', role: 'menuitem', onclick: async () => {
      try { await navigator.clipboard.writeText(location.origin + '/#/post/' + p.id); toast(t('Ссылка скопирована')); } catch (_) { toast(t('Не получилось'), 'bad'); }
    } }, t('Скопировать ссылку')),
  ];
  if (!p.publishAt) {
    items.push(h('button', { type: 'button', role: 'menuitem', onclick: () => notesDialog(p) }, mine ? t('Заметки читателей') : t('Добавить контекст')));
  }
  if (mine) {
    items.push(h('button.danger-text', { type: 'button', role: 'menuitem', onclick: (e) => {
      const card = e.target.closest('article');
      const close = dialog(t('Удалить запись?'), h('div.row.end',
        h('button.ghost', { type: 'button', onclick: () => close() }, t('Отмена')),
        h('button.danger', { type: 'button', onclick: async () => {
          try {
            await api.call('DELETE', '/v1/posts/' + p.id);
            state.posts.delete(p.id);
            close();
            toast(t('Запись удалена'));
            if (location.hash.startsWith('#/post/')) history.back(); else if (card) card.remove();
          } catch (err) { toast(explain(err), 'bad'); }
        } }, t('Удалить'))));
    } }, t('Удалить')));
  }
  const list = h('div.menu-list', { role: 'menu', hidden: true }, items);
  const btn = h('button.icon', { type: 'button', 'aria-haspopup': 'menu', 'aria-expanded': 'false', 'aria-label': '⋯' }, '⋯');
  const hide = (e) => {
    if (e && list.contains(e.target) && e.type !== 'click') return;
    list.hidden = true;
    btn.setAttribute('aria-expanded', 'false');
    document.removeEventListener('click', hide, true);
  };
  btn.addEventListener('click', (e) => {
    e.stopPropagation();
    const open = list.hidden;
    list.hidden = !open;
    btn.setAttribute('aria-expanded', String(open));
    if (open) setTimeout(() => document.addEventListener('click', hide, true));
  });
  return h('div.menu', btn, list);
}

// ==================== Заметки читателей ====================

const NOTE_MIN = 10;
const NOTE_MAX = 500;

function host(url) {
  try { return new URL(url).hostname.replace(/^www\./, ''); } catch (_) { return ''; }
}

function safeUrl(url) {
  return /^https?:\/\/\S+$/.test(url || '') ? url : null;
}

/** Под записью: контекст, который читатели отметили полезным. */
function noteCard(p) {
  const n = p.note;
  const src = safeUrl(n.source);
  return h('div.note', { role: 'button', tabindex: '0', onclick: (e) => { if (e.target.tagName !== 'A') notesDialog(p); }, onkeydown: (e) => { if (e.key === 'Enter') notesDialog(p); } },
    h('div.note-head', '📝 ', t('Читатели добавили контекст')),
    h('div.text', n.text),
    src ? h('a.small', { href: src, target: '_blank', rel: 'noopener noreferrer nofollow' }, '↗ ', host(src)) : null);
}

/** Все заметки к записи: оценить, написать свою, удалить свою. */
function notesDialog(p) {
  const mine = p.author === api.me.id;
  const list = h('div.notes', h('p.muted', t('Загружаем…')));
  const writeBox = h('div');
  const body = h('div',
    h('p.muted.small', mine
      ? t('Читатели могут добавить к вашей записи контекст. Его покажут, когда достаточно людей отметят его полезным; кто написал — не видно.')
      : t('Добавьте контекст, если в записи чего-то не хватает или есть ошибка. Заметку покажут, когда её отметят полезной хотя бы трое; ваше имя не видно.')),
    list, writeBox);
  dialog(t('Заметки читателей'), body);
  let items = [];
  let canWrite = false;

  const refreshPost = async () => {
    try {
      const fresh = await api.get('/v1/posts/' + p.id);
      p.note = fresh.note || null;
      for (const card of document.querySelectorAll(`article.post[data-id="${p.id}"]`)) {
        const old = card.querySelector('.note');
        const next = p.note ? noteCard(p) : null;
        if (old && next) old.replaceWith(next);
        else if (old) old.remove();
        else if (next) card.querySelector('footer.actions').before(next);
      }
    } catch (_) { /* не страшно */ }
  };

  const paint = () => {
    mount(list, items.length ? items.map(row) : h('p.muted', t('Заметок пока нет.')));
    paintWrite();
  };

  const rate = async (n, helpful) => {
    const next = n.rating === (helpful ? 'helpful' : 'unhelpful') ? null : helpful;
    try {
      const fresh = next === null
        ? await api.call('DELETE', `/v1/notes/${n.id}/rating`)
        : await api.call('PUT', `/v1/notes/${n.id}/rating`, { helpful: next });
      items = items.map((x) => (x.id === n.id ? fresh : x));
      paint();
      if (fresh.shown !== n.shown) refreshPost();
    } catch (e) { toast(explain(e), 'bad'); }
  };

  function row(n) {
    const src = safeUrl(n.source);
    return h('div.note-row' + (n.shown ? '.shown' : ''),
      h('div.small' + (n.shown ? '.accent' : '.muted'), n.shown ? '✓ ' + t('Показывается под записью') : n.mine ? t('Ваша заметка · ждёт оценок') : t('Ждёт оценок')),
      h('div.text', n.text),
      src ? h('a.small', { href: src, target: '_blank', rel: 'noopener noreferrer nofollow' }, '↗ ', host(src)) : null,
      h('div.row',
        n.canRate ? [
          h('button.chip' + (n.rating === 'helpful' ? '.on' : ''), { type: 'button', 'aria-pressed': String(n.rating === 'helpful'), onclick: () => rate(n, true) }, '👍 ', t('Полезно'), ' ', n.helpful),
          h('button.chip' + (n.rating === 'unhelpful' ? '.on' : ''), { type: 'button', 'aria-pressed': String(n.rating === 'unhelpful'), onclick: () => rate(n, false) }, '👎 ', t('Бесполезно'), ' ', n.unhelpful),
        ] : h('span.muted.small', `👍 ${n.helpful} · 👎 ${n.unhelpful}`),
        n.mine ? h('button.link.danger-text', { type: 'button', onclick: async () => {
          try {
            await api.call('DELETE', '/v1/notes/' + n.id);
            items = items.filter((x) => x.id !== n.id);
            canWrite = true;
            paint();
            refreshPost();
          } catch (e) { toast(explain(e), 'bad'); }
        } }, t('Удалить')) : null));
  }

  function paintWrite() {
    if (!canWrite) { mount(writeBox); return; }
    const text = h('textarea', { rows: 4, maxlength: NOTE_MAX, placeholder: t('Что важно знать о записи? Факты, без оценок'), 'aria-label': t('Заметка') });
    const source = h('input', { type: 'url', maxlength: 500, placeholder: t('Источник: https://…'), 'aria-label': t('Источник') });
    const error = h('p.error', { role: 'alert' });
    const send = h('button.primary', { type: 'submit' }, t('Отправить'));
    mount(writeBox, h('form.note-form', {
      onsubmit: async (e) => {
        e.preventDefault();
        const tx = text.value.trim();
        const src = source.value.trim();
        if (tx.length < NOTE_MIN) { error.textContent = tf('Хотя бы %s знаков', NOTE_MIN); return; }
        if (src && !safeUrl(src)) { error.textContent = t('Источник — ссылка, начинается с https://'); return; }
        send.disabled = true;
        try {
          const n = await api.call('POST', `/v1/posts/${p.id}/notes`, { text: tx, source: src }, { idempotent: true });
          items.push(n);
          canWrite = false;
          paint();
        } catch (err) {
          error.textContent = explain(err);
          send.disabled = false;
        }
      },
    }, h('h3', t('Написать заметку')), text, source, error, h('div.row.end', send)));
  }

  api.get(`/v1/posts/${p.id}/notes`).then((r) => {
    items = r.items;
    canWrite = r.canWrite;
    paint();
  }).catch((e) => mount(list, h('p.error', explain(e))));
}

function checkInLine(p) {
  const c = p.checkIn;
  const withNames = (c.with || []).map((id) => person(id).name);
  const witnessed = new Set(c.witnessed || []);
  return h('div.checkin',
    h('span', { 'aria-hidden': 'true' }, c.emoji || '📍'), ' ',
    h('b', c.title || ''), c.subject ? ' · ' + c.subject : '',
    withNames.length ? h('span.muted', ' · ', withNames.map((n, i) => (witnessed.has((c.with || [])[i]) ? '✓ ' : '') + n).join(', ')) : null);
}

function pollBlock(poll) {
  const opts = poll.options || [];
  const total = opts.reduce((s, o) => s + (o.votes || 0), 0);
  return h('div.poll', h('b', poll.question || t('Опрос')),
    opts.map((o) => {
      const share = total ? Math.round(((o.votes || 0) * 100) / total) : 0;
      return h('div.poll-opt', h('div.poll-bar', { style: { width: share + '%' } }), h('span', o.text || ''), h('span.muted', share + '%'));
    }),
    h('div.muted.small', t('Голосовать — в приложении')));
}

/** Фото — каруселью с подписями; видео — плеером; документы — ссылкой. */
function mediaBlock(media) {
  const visual = media.filter((m) => m.kind === 'Photo' || m.kind === 'Video');
  const docs = media.filter((m) => m.kind === 'Document');
  let index = 0;
  const frame = h('div.frame');
  const caption = h('div.caption');
  const counter = h('div.counter', { 'aria-live': 'polite' });
  const show = async () => {
    const m = visual[index];
    counter.textContent = visual.length > 1 ? `${index + 1} / ${visual.length}` : '';
    caption.textContent = m.caption || '';
    caption.hidden = !m.caption;
    const holder = h('div.ph', { 'aria-busy': 'true' });
    mount(frame, holder);
    try {
      const url = m.sticker && !m.path.startsWith('/v1/') ? null : await api.mediaUrl(m.path);
      if (visual[index] !== m) return;
      if (!url) { mount(frame, h('div.ph', m.kind === 'Video' ? '🎬' : '🖼')); return; }
      mount(frame, m.kind === 'Video'
        ? h('video', { src: url, controls: true, playsinline: true, preload: 'metadata' })
        : h('img', { src: url, alt: m.caption || t('Фото'), loading: 'lazy' }));
    } catch (_) {
      mount(frame, h('div.ph', '⚠︎'));
    }
  };
  const step = (d) => { index = (index + d + visual.length) % visual.length; show(); };
  const out = h('div.media');
  if (visual.length) {
    out.append(h('div.carousel', frame,
      visual.length > 1 ? [
        h('button.nav-btn.prev', { type: 'button', 'aria-label': '←', onclick: () => step(-1) }, '‹'),
        h('button.nav-btn.next', { type: 'button', 'aria-label': '→', onclick: () => step(1) }, '›'),
        counter,
      ] : null), caption);
    show();
  }
  for (const d of docs) {
    const link = h('a.doc', { href: '#', onclick: async (e) => {
      e.preventDefault();
      try {
        const url = await api.mediaUrl(d.path);
        const a = h('a', { href: url, download: d.name || 'file' });
        document.body.append(a);
        a.click();
        a.remove();
      } catch (err) { toast(explain(err), 'bad'); }
    } }, '📄 ', d.name || t('Документ'));
    out.append(link);
  }
  return out;
}

// ==================== Просмотры для статистики автора ====================

const seenSent = new Set();
let seenQueue = [];
let seenTimer = null;
const viewObserver = 'IntersectionObserver' in window ? new IntersectionObserver((entries) => {
  for (const e of entries) {
    if (!e.isIntersecting) continue;
    const id = Number(e.target.dataset.id);
    viewObserver.unobserve(e.target);
    if (!id || seenSent.has(id)) continue;
    seenSent.add(id);
    seenQueue.push(id);
  }
  if (seenQueue.length >= 50) flushViews();
  else if (seenQueue.length && !seenTimer) seenTimer = setTimeout(() => flushViews(), 60000);
}, { threshold: 0.5 }) : null;

function watchView(card, id) {
  if (viewObserver && !seenSent.has(id)) viewObserver.observe(card);
}

function flushViews(keepalive = false) {
  clearTimeout(seenTimer);
  seenTimer = null;
  const ids = seenQueue;
  seenQueue = [];
  api.sendViews(ids, keepalive);
}

document.addEventListener('visibilitychange', () => { if (document.visibilityState === 'hidden') flushViews(true); });

// ==================== Одна запись и обсуждение ====================

async function postPage(id) {
  const box = h('div');
  page(t('Запись'), h('button.link.back', { type: 'button', onclick: () => history.back() }, '← ' + t('Назад')), box);
  mount(box, h('p.muted', t('Загружаем…')));
  let p;
  try {
    p = await api.get('/v1/posts/' + id);
    keepPost(p);
  } catch (e) {
    mount(box, h('p.error', e.status === 404 ? t('Запись не найдена') : explain(e)));
    return;
  }
  const list = h('div.comments');
  const more = h('div');
  const input = h('textarea', { rows: 2, maxlength: 1000, placeholder: t('Написать комментарий…'), 'aria-label': t('Комментарий') });
  const send = h('button.primary', { type: 'submit' }, t('Отправить'));
  // Фото, видео и гифки к комментарию — до четырёх
  const files = []; // { file, url }
  const strip = h('div.cstrip');
  const fileInput = h('input', { type: 'file', accept: 'image/*,video/*', multiple: true, hidden: true });
  const attach = h('button.icon', { type: 'button', 'aria-label': t('Фото, видео или GIF'), title: t('Фото, видео или GIF'), onclick: () => fileInput.click() }, '🖼');
  const paintFiles = () => {
    mount(strip, files.map((f, i) => h('figure.cthumb',
      f.file.type.startsWith('video/') ? h('video', { src: f.url, muted: true, preload: 'metadata' }) : h('img', { src: f.url, alt: '' }),
      h('button.icon.small', { type: 'button', 'aria-label': t('Убрать'), onclick: () => { URL.revokeObjectURL(f.url); files.splice(i, 1); paintFiles(); } }, '×'))));
    attach.disabled = files.length >= MAX_COMMENT_FILES;
  };
  fileInput.addEventListener('change', () => {
    for (const f of fileInput.files) {
      if (files.length >= MAX_COMMENT_FILES) { toast(tf('В комментарий — до %s фото или видео', MAX_COMMENT_FILES), 'bad'); break; }
      if (f.type.startsWith('image/') || f.type.startsWith('video/')) files.push({ file: f, url: URL.createObjectURL(f) });
    }
    fileInput.value = '';
    paintFiles();
  });
  const status = h('span.muted.small', { 'aria-live': 'polite' });
  const closed = p.commentsOff && p.author !== api.me.id;
  const form = closed ? h('p.muted', t('Автор выключил комментарии')) : h('form.comment-form', {
    onsubmit: async (e) => {
      e.preventDefault();
      const text = input.value.trim();
      if (!text && !files.length) return;
      send.disabled = true;
      attach.disabled = true;
      try {
        const body = { text };
        if (files.length) {
          body.media = [];
          for (let i = 0; i < files.length; i++) {
            const f = files[i].file;
            const video = f.type.startsWith('video/');
            const blob = video ? f : await shrink(f);
            const path = await api.upload(blob, f.name, (share) => {
              status.textContent = tf('Загружаем фото %s из %s · %s%', i + 1, files.length, Math.round(share * 100));
            });
            body.media.push({ id: 'w' + Date.now().toString(36) + i, kind: video ? 'Video' : 'Photo', path, name: f.name, size: blob.size, mime: blob.type || f.type });
          }
        }
        const c = await api.call('POST', `/v1/posts/${id}/comments`, body, { idempotent: true });
        remember(c.authorInfo);
        list.append(commentRow(c, p));
        input.value = '';
        for (const f of files) URL.revokeObjectURL(f.url);
        files.length = 0;
        paintFiles();
        p.comments = (p.comments || 0) + 1;
      } catch (err) {
        toast(explain(err), 'bad');
      } finally {
        status.textContent = '';
        send.disabled = false;
        attach.disabled = files.length >= MAX_COMMENT_FILES;
      }
    },
  }, attach, fileInput, input, send);
  input.addEventListener('keydown', (e) => { if (e.key === 'Enter' && (e.metaKey || e.ctrlKey)) form.requestSubmit(); });
  mount(box, postCard(p, { full: true }), h('section.card', { 'aria-label': t('Комментарии') }, h('h2', t('Комментарии')), list, more, closed ? null : strip, closed ? null : status, form));
  let cursor = null;
  const load = async () => {
    try {
      const pageData = await api.get(`/v1/posts/${id}/comments`, { cursor, limit: 50 });
      for (const c of pageData.items) { remember(c.authorInfo); list.append(commentRow(c, p)); }
      cursor = pageData.next;
      mount(more, cursor ? h('button.ghost', { type: 'button', onclick: load }, t('Ещё')) : null);
    } catch (e) {
      mount(more, h('p.error', explain(e)));
    }
  };
  load();
}

function commentRow(c, post) {
  const who = c.authorInfo || person(c.author);
  const canDelete = c.author === api.me.id || post.author === api.me.id;
  const row = h('div.comment',
    h('a', { href: '#/u/' + c.author }, avatar(who, 32)),
    h('div.body',
      h('div', h('a.name', { href: '#/u/' + c.author }, who.name), ' ', h('span.muted', ago(c.createdAt || Date.now()))),
      c.text ? h('div.text', linkify(c.text)) : null,
      c.sticker ? h('div.muted', '🏷') : null,
      c.media && c.media.length ? commentMedia(c.media) : null),
    canDelete ? h('button.icon.small', { type: 'button', 'aria-label': t('Удалить'), title: t('Удалить'), onclick: async () => {
      try { await api.call('DELETE', '/v1/comments/' + c.id); row.remove(); } catch (e) { toast(explain(e), 'bad'); }
    } }, '×') : null);
  return row;
}

/** Фото, видео и гифки комментария: целиком, без обрезки; нажатие — оригинал в новой вкладке. */
function commentMedia(media) {
  const grid = h('div.cmedia' + (media.length === 1 ? '.one' : ''));
  for (const m of media) {
    const cell = h('div.ph', m.kind === 'Video' ? '🎬' : '🖼');
    grid.append(cell);
    api.mediaUrl(m.path).then((url) => {
      if (!url) return;
      cell.replaceWith(m.kind === 'Video'
        ? h('video', { src: url, controls: true, playsinline: true, preload: 'metadata' })
        : h('a', { href: url, target: '_blank', rel: 'noopener' }, h('img', { src: url, alt: t('Фото'), loading: 'lazy' })));
    }).catch(() => { cell.textContent = '⚠︎'; });
  }
  return grid;
}

// ==================== Новая запись ====================

function composerPage() {
  const photos = []; // { file, url, caption }
  const text = h('textarea.big', { rows: 6, maxlength: MAX_TEXT, placeholder: t('Что нового?'), 'aria-label': t('Новая запись') });
  const counter = h('span.muted.small');
  const strip = h('div.strip');
  const fileInput = h('input', { type: 'file', accept: 'image/*', multiple: true, hidden: true });
  const later = h('input', { type: 'checkbox' });
  const when = h('input', { type: 'datetime-local', disabled: true, 'aria-label': t('Когда') });
  const status = h('p.muted', { 'aria-live': 'polite' });
  const publish = h('button.primary', { type: 'submit' }, t('Опубликовать'));

  const localValue = (d) => new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 16);
  when.min = localValue(new Date(Date.now() + 5 * 60000));
  when.max = localValue(new Date(Date.now() + 60 * 86400000));
  when.value = localValue(new Date(Date.now() + 3600000));
  later.addEventListener('change', () => { when.disabled = !later.checked; });
  const count = () => { counter.textContent = `${text.value.length} / ${MAX_TEXT}`; };
  text.addEventListener('input', count);
  count();

  const paint = () => {
    mount(strip, photos.map((ph, i) => h('figure.thumb',
      h('img', { src: ph.url, alt: '' }),
      h('input', { type: 'text', maxlength: 200, placeholder: t('Фото') + ' ' + (i + 1), value: ph.caption, 'aria-label': t('Фото') + ' ' + (i + 1), oninput: (e) => { ph.caption = e.target.value; } }),
      h('button.icon.small', { type: 'button', 'aria-label': t('Убрать'), onclick: () => { URL.revokeObjectURL(ph.url); photos.splice(i, 1); paint(); } }, '×'))));
  };
  fileInput.addEventListener('change', () => {
    for (const f of fileInput.files) {
      if (photos.length >= MAX_PHOTOS) { toast(t('Не больше 10 фото'), 'bad'); break; }
      if (f.type.startsWith('image/')) photos.push({ file: f, url: URL.createObjectURL(f), caption: '' });
    }
    fileInput.value = '';
    paint();
  });

  const form = h('form.card.composer', {
    onsubmit: async (e) => {
      e.preventDefault();
      const body = { text: text.value.trim() };
      if (!body.text && !photos.length) { status.textContent = t('Напишите что-нибудь или добавьте фото'); return; }
      if (later.checked) {
        const at = new Date(when.value).getTime();
        if (!(at > Date.now())) { when.focus(); return; }
        body.publishAt = at;
      }
      publish.disabled = true;
      try {
        body.media = [];
        for (let i = 0; i < photos.length; i++) {
          const ph = photos[i];
          const blob = await shrink(ph.file);
          const path = await api.upload(blob, ph.file.name, (share) => {
            status.textContent = tf('Загружаем фото %s из %s · %s%', i + 1, photos.length, Math.round(share * 100));
          });
          const m = { id: 'w' + Date.now().toString(36) + i, kind: 'Photo', path, name: ph.file.name, size: blob.size, mime: blob.type };
          if (ph.caption.trim()) m.caption = ph.caption.trim();
          body.media.push(m);
        }
        const p = await api.call('POST', '/v1/posts', body, { idempotent: true });
        keepPost(p);
        for (const ph of photos) URL.revokeObjectURL(ph.url);
        toast(body.publishAt ? tf('Запись выйдет %s', new Date(body.publishAt).toLocaleString()) : t('Запись опубликована'));
        location.hash = body.publishAt ? '#/me' : '#/feed';
      } catch (err) {
        status.textContent = explain(err);
      } finally {
        publish.disabled = false;
      }
    },
  },
  text,
  h('div.row.between', h('button.ghost', { type: 'button', onclick: () => fileInput.click() }, '🖼 ', t('Фото')), counter),
  fileInput, strip,
  h('div.row', h('label.check', later, h('span', t('Опубликовать позже'))), when),
  status,
  h('div.row.end', publish));
  page(t('Новая запись'), form);
  text.focus();
}

/** Фото до 2048 точек, JPEG 82 % — как «Стандартное» в приложении; гифки и мелкие — как есть. */
async function shrink(file) {
  if (file.type === 'image/gif' || !('createImageBitmap' in window)) return file;
  try {
    const bmp = await createImageBitmap(file);
    const scale = Math.min(1, 2048 / Math.max(bmp.width, bmp.height));
    if (scale === 1 && file.size < 1.5 * 1024 * 1024 && file.type === 'image/jpeg') return file;
    const canvas = document.createElement('canvas');
    canvas.width = Math.round(bmp.width * scale);
    canvas.height = Math.round(bmp.height * scale);
    canvas.getContext('2d').drawImage(bmp, 0, 0, canvas.width, canvas.height);
    const blob = await new Promise((ok) => canvas.toBlob(ok, 'image/jpeg', 0.82));
    return blob && blob.size < file.size ? blob : file;
  } catch (_) {
    return file;
  }
}

// ==================== Люди ====================

async function userPage(id) {
  const box = h('div');
  page(t('Профиль'), box);
  mount(box, h('p.muted', t('Загружаем…')));
  let u;
  try {
    u = await api.get('/v1/users/' + id);
  } catch (e) {
    mount(box, h('p.error', explain(e)));
    return;
  }
  remember({ id: u.id, name: u.name, handle: u.handle, hue: u.hue });
  const self = u.id === api.me.id;
  document.title = u.name + ' · Memory';
  const actions = h('div.row');
  const paintFollow = () => {
    if (self) {
      mount(actions, h('a.ghost.button', { href: '#/stats' }, '📈 ', t('Статистика')), h('a.primary.button', { href: '#/new' }, '＋ ', t('Новая запись')));
      return;
    }
    const label = u.followState === 'following' ? t('Вы подписаны') : u.followState === 'requested' ? t('Заявка отправлена') : t('Подписаться');
    const followBtn = h('button' + (u.followState === 'none' ? '.primary' : '.ghost'), { type: 'button', title: u.followState === 'none' ? '' : t('Отписаться'), onclick: async () => {
      const was = u.followState;
      followBtn.disabled = true;
      try {
        const r = await api.call(was === 'none' ? 'PUT' : 'DELETE', `/v1/users/${u.id}/follow`);
        u.followState = (r && r.state) || (was === 'none' ? 'following' : 'none');
        paintFollow();
      } catch (e) { toast(explain(e), 'bad'); followBtn.disabled = false; }
    } }, label);
    const write = h('button.ghost', { type: 'button', onclick: async () => {
      try {
        const chat = await api.call('POST', '/v1/chats/direct', { user: u.id }, { idempotent: true });
        location.hash = '#/chat/' + chat.id;
      } catch (e) { toast(explain(e), 'bad'); }
    } }, '💬 ', t('Написать'));
    mount(actions, followBtn, write);
  };
  paintFollow();
  const list = h('div.list');
  const more = h('div.more');
  mount(box,
    h('section.card.profile',
      avatar(u, 88),
      h('div.grow',
        h('h2', u.name, u.closed ? h('span', { title: t('Закрытый профиль'), 'aria-label': t('Закрытый профиль') }, ' 🔒') : ''),
        h('div.muted', '@' + u.handle, u.city ? ' · ' + u.city : ''),
        u.bio ? h('p', linkify(u.bio)) : null,
        h('div.stats-line', h('span', h('b', compact(u.followers)), ' ', t('подписчики')), h('span', h('b', compact(u.following)), ' ', t('подписки'))),
        actions)),
    self ? h('h2.section-title', t('Мои записи')) : null,
    list, more);
  const f = { next: null, done: false, loading: false, count: 0 };
  const load = async () => {
    if (f.loading || f.done) return;
    f.loading = true;
    try {
      const pageData = await api.get(`/v1/users/${u.id}/posts`, { limit: 20, cursor: f.next });
      for (const p of pageData.items) { keepPost(p); list.append(postCard(p)); f.count++; }
      f.next = pageData.next;
      f.done = !pageData.next;
      mount(more, f.done ? (f.count ? null : h('p.empty', t('Пока пусто.'))) : h('button.ghost', { type: 'button', onclick: load }, t('Ещё')));
    } catch (e) {
      mount(more, h('p.empty', e.status === 403 ? t('Записи закрытого профиля видят только друзья.') : explain(e)));
    } finally {
      f.loading = false;
    }
  };
  if (self) {
    // Свои отложенные — сверху
    api.get('/v1/me/scheduled').then((r) => {
      for (const p of (r.items || []).reverse()) { keepPost(p); list.prepend(postCard(p)); }
    }).catch(() => {});
  }
  load();
}

function searchPage() {
  const input = h('input.search', { type: 'search', placeholder: t('Имя или логин'), 'aria-label': t('Поиск'), autocomplete: 'off' });
  const results = h('div.list', { 'aria-live': 'polite' });
  let timer = null;
  let seq = 0;
  input.addEventListener('input', () => {
    clearTimeout(timer);
    timer = setTimeout(async () => {
      const q = input.value.trim();
      const mine = ++seq;
      if (q.length < 2) { mount(results, q ? h('p.muted', t('Введите хотя бы 2 буквы.')) : null); return; }
      try {
        const r = await api.get('/v1/users', { q });
        if (mine !== seq) return;
        mount(results, r.items.length ? r.items.map(personRow) : h('p.empty', t('Никого не нашли.')));
      } catch (e) {
        if (mine === seq) mount(results, h('p.error', explain(e)));
      }
    }, 300);
  });
  page(t('Поиск'), input, results);
  input.focus();
}

function personRow(u) {
  remember({ id: u.id, name: u.name, handle: u.handle, hue: u.hue });
  return h('a.card.person', { href: '#/u/' + u.id }, avatar(u, 44),
    h('div.grow', h('b', u.name), h('div.muted', '@' + u.handle)),
    u.id === api.me.id ? h('span.muted', t('Это вы')) : u.followState === 'following' ? h('span.muted', '✓') : null);
}

// ==================== Переписки ====================

function chatTitle(c) {
  if (c.kind === 'self') return t('Личное');
  if (c.kind === 'direct' && c.user) return c.user.name;
  return c.title || t('Группа');
}

async function chatsPage() {
  const moments = h('div.moments', { 'aria-label': t('Мгновения') });
  const list = h('div.list');
  page(t('Переписки'), moments, list);
  loadMoments(moments);
  mount(list, h('p.muted', t('Загружаем…')));
  try {
    const r = await api.get('/v1/chats');
    state.chats = r.items;
    if (!r.items.length) { mount(list, h('p.empty', t('Переписок пока нет. Написать можно со страницы человека.'))); return; }
    mount(list, r.items.map((c) => {
      const who = c.kind === 'direct' && c.user ? c.user : { name: chatTitle(c), hue: (c.id % 360) / 360 };
      return h('a.card.person', { href: '#/chat/' + c.id },
        avatar(who, 44),
        h('div.grow', h('b', chatTitle(c)), h('div.muted', c.kind === 'group' ? t('Группа') + ' · ' + (c.members || []).length : c.user ? '@' + c.user.handle : '')),
        c.accepted === false ? h('span.tag', t('Запрос')) : null,
        state.unread.has(c.id) ? h('span.dot', { 'aria-label': t('Новое сообщение') }) : null);
    }));
  } catch (e) {
    mount(list, h('p.error', explain(e)));
  }
}

async function loadMoments(box) {
  try {
    const r = await api.get('/v1/moments');
    const mine = r.items.find((m) => m.user === api.me.id);
    for (const m of r.items) remember(m.authorInfo);
    mount(box,
      h('button.moment.mine', { type: 'button', onclick: () => editMoment(mine, box) },
        avatar(api.me, 52), h('div.bubble', mine ? `${mine.emoji || ''} ${mine.text}`.trim() : '＋'), h('div.small', t('Ваше мгновение'))),
      r.items.filter((m) => m.user !== api.me.id).map((m) => h('a.moment', { href: '#/u/' + m.user, title: ago(m.createdAt) },
        avatar(m.authorInfo || person(m.user), 52), h('div.bubble', `${m.emoji || ''} ${m.text}`.trim()), h('div.small', (m.authorInfo || person(m.user)).name))));
  } catch (_) {
    mount(box);
  }
}

function editMoment(mine, box) {
  const emoji = h('input.emoji', { maxlength: 8, value: mine ? mine.emoji : '', placeholder: '🙂', 'aria-label': 'Emoji' });
  const text = h('input', { maxlength: MAX_MOMENT, value: mine ? mine.text : '', placeholder: t('О чём вы сейчас? До 60 знаков, на сутки'), 'aria-label': t('Ваше мгновение') });
  const close = dialog(t('Ваше мгновение'), h('form', {
    onsubmit: async (e) => {
      e.preventDefault();
      if (!text.value.trim()) return;
      try {
        await api.call('PUT', '/v1/me/moment', { text: text.value.trim(), emoji: emoji.value.trim() });
        toast(t('Мгновение обновлено'));
        close();
        loadMoments(box);
      } catch (err) { toast(explain(err), 'bad'); }
    },
  }, h('div.row', emoji, text),
  h('div.row.end',
    mine ? h('button.ghost', { type: 'button', onclick: async () => {
      try { await api.call('DELETE', '/v1/me/moment'); toast(t('Мгновение убрано')); close(); loadMoments(box); } catch (err) { toast(explain(err), 'bad'); }
    } }, t('Убрать')) : null,
    h('button.primary', { type: 'submit' }, t('Сохранить')))));
  text.focus();
}

async function chatPage(id) {
  const log = h('div.log', { role: 'log', 'aria-live': 'polite' });
  const input = h('textarea', { rows: 1, maxlength: 4000, placeholder: t('Сообщение…'), 'aria-label': t('Сообщение…') });
  const send = h('button.primary', { type: 'submit', 'aria-label': t('Отправить') }, '➤');
  const head = h('h1', '…');
  const form = h('form.composer-line', {
    onsubmit: async (e) => {
      e.preventDefault();
      const text = input.value.trim();
      if (!text) return;
      send.disabled = true;
      const now = new Date();
      try {
        const m = await api.call('POST', `/v1/chats/${id}/messages`, { text, time: now.toTimeString().slice(0, 5) }, { idempotent: true });
        addMessage(m);
        input.value = '';
      } catch (err) {
        toast(explain(err), 'bad');
      } finally {
        send.disabled = false;
        input.focus();
      }
    },
  }, input, send);
  input.addEventListener('keydown', (e) => { if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); form.requestSubmit(); } });
  mount(main, h('div.chat',
    h('header.page-head', h('a.link.back', { href: '#/chats', 'aria-label': t('Назад') }, '←'), head),
    log, form));
  state.unread.delete(id);
  paintBadge();
  const chat = (state.chats || []).find((c) => c.id === id) || (await api.get('/v1/chats').then((r) => { state.chats = r.items; return r.items.find((c) => c.id === id); }).catch(() => null));
  head.textContent = chat ? chatTitle(chat) : '#' + id;
  document.title = head.textContent + ' · Memory';
  const seen = new Set();
  const addMessage = (m) => {
    if (seen.has(m.id)) return;
    seen.add(m.id);
    remember(m.authorInfo);
    const who = m.authorInfo || person(m.authorId);
    const showName = chat && chat.kind === 'group' && !m.fromMe;
    log.append(h('div.msg' + (m.fromMe ? '.mine' : ''),
      showName ? h('div.small.name', who.name) : null,
      m.secret ? h('div.muted', t('🔒 Секретное сообщение — читается только на телефоне')) : m.text ? h('div.text', linkify(m.text)) : null,
      !m.secret ? (m.attachments || []).map(attachmentView) : null,
      h('div.small.muted.time', m.sentAt ? new Date(m.sentAt).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }) : m.time || '')));
    log.scrollTop = log.scrollHeight;
    if (!m.fromMe && m.sentAt) api.call('POST', `/v1/chats/${id}/read`, { upTo: m.sentAt }).catch(() => {});
  };
  state.openChat = { id, add: addMessage };
  try {
    const r = await api.get(`/v1/chats/${id}/messages`, { limit: 50 });
    r.items.slice().reverse().forEach(addMessage);
  } catch (e) {
    log.append(h('p.error', explain(e)));
  }
  input.focus();
}

function attachmentView(a) {
  if (a.kind === 'Photo') {
    const img = h('img.att', { alt: a.caption || t('Фото') });
    api.mediaUrl(a.path).then((u) => { if (u) img.src = u; }).catch(() => {});
    return img;
  }
  return h('div.muted', a.kind === 'Video' ? '🎬 ' + t('Видео') : '📎 ' + (a.name || t('Вложение')));
}

function paintBadge() {
  const b = document.getElementById('chat-badge');
  if (!b) return;
  b.hidden = !state.unread.size;
  b.textContent = String(state.unread.size);
}

// ==================== Статистика автора ====================

async function statsPage(days) {
  const box = h('div');
  page(t('Статистика'),
    h('div.tabs', { role: 'group' }, [7, 30, 90].map((d) => h('button.chip' + (d === days ? '.on' : ''), { type: 'button', 'aria-pressed': String(d === days), onclick: () => statsPage(d) }, tf('%s дн.', d)))),
    box);
  mount(box, h('p.muted', t('Загружаем…')));
  try {
    const st = await api.get('/v1/me/stats', { days });
    // Часы сервера — UTC; показываем местные
    const offset = Math.round(-new Date().getTimezoneOffset() / 60);
    const byHour = Array.from({ length: 24 }, (_, hr) => st.byHour[(((hr - offset) % 24) + 24) % 24] || 0);
    const best = byHour.map((v, i) => [v, i]).filter(([v]) => v > 0).sort((a, b) => b[0] - a[0] || a[1] - b[1]).slice(0, 2).map(([, i]) => i).sort((a, b) => a - b);
    const engagement = st.views ? Math.min(999, Math.floor(((st.likes + st.comments) * 100) / st.views)) : 0;
    const fig = (label, value, extra) => h('div.fig', h('div.big', value, extra ? h('span.plus', extra) : null), h('div.muted.small', label));
    mount(box,
      h('section.card.figs',
        fig(t('Просмотры'), compact(st.views)), fig(t('Нравится'), compact(st.likes)), fig(t('Комментарии'), compact(st.comments)),
        fig(t('Подписчики'), compact(st.followers), st.newFollowers ? ' +' + st.newFollowers : ''), fig(t('Записи'), compact(st.posts)), fig(t('Отклик'), engagement + '%')),
      bars(t('ПРОСМОТРЫ ПО ДНЯМ'), st.byDay, [tf('%s дн. назад', st.byDay.length - 1), t('сегодня')]),
      bars(t('КОГДА СМОТРЯТ'), byHour, ['0', '6', '12', '18', '23'], best.length ? tf('Лучше всего публиковать в %s', best.map((x) => x + ':00').join(t(' и '))) : null),
      h('h2.section-title', t('ЛУЧШИЕ ЗАПИСИ')),
      st.top.length ? st.top.map((p) => h('a.card.top', { href: '#/post/' + p.id },
        h('div.clamp2', p.text || (p.media ? t('Фото без подписи') : t('Запись'))),
        h('div.muted.small', `👁 ${compact(p.views)} · ♥ ${compact(p.likes)} · 💬 ${compact(p.comments)}`))) : h('p.empty', t('За этот период записей не было.')));
  } catch (e) {
    mount(box, h('p.error', explain(e)));
  }
}

function bars(title, values, labels, footer) {
  const top = Math.max(1, ...values);
  return h('section.card.bars-card',
    h('div.muted.small', title),
    h('div.bars', { role: 'img', 'aria-label': title + ': ' + values.join(', ') },
      values.map((v) => h('div.bar' + (v === top && v > 0 ? '.max' : ''), { style: { height: Math.max(2, (v / top) * 100) + '%' }, title: String(v) }))),
    h('div.row.between.small.muted', labels.map((l) => h('span', l))),
    footer ? h('p', footer) : null);
}

// ==================== Живой канал ====================

function onEvent(e) {
  switch (e.type) {
    case 'message': {
      const m = e.message || {};
      remember(m.authorInfo);
      if (state.openChat && state.openChat.id === e.chat) {
        state.openChat.add(m);
      } else if (!m.fromMe) {
        state.unread.add(e.chat);
        paintBadge();
        const who = m.authorInfo ? m.authorInfo.name + ': ' : '';
        toast(who + (m.secret ? '🔒' : (m.text || t('Вложение')).slice(0, 80)));
      }
      break;
    }
    case 'comment':
      toast(t('Новый комментарий к вашей записи'));
      break;
    case 'follow':
      if (e.state === 'follow') toast(t('На вас подписались'));
      else if (e.state === 'request') toast(t('Заявка в друзья'));
      break;
    default:
      break;
  }
}

// ==================== Запуск ====================

function start() {
  if (state.rt) state.rt.stop();
  state.rt = api.realtime(onEvent);
  if (!location.hash || location.hash === '#') history.replaceState(null, '', '#/feed');
  shell();
}

api.onSignedOut = () => {
  if (state.rt) state.rt.stop();
  main = null;
  toast(t('Сессия закончилась — войдите снова'), 'bad');
  loginScreen();
};

window.addEventListener('hashchange', route);
document.documentElement.lang = lang;
if (api.signedIn) start(); else loginScreen();
