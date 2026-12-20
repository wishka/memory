// Маленькие помощники для страницы. Текст — всегда через textContent:
// ничего из записей и сообщений не становится разметкой.

/** Элемент: h('div.card', { onclick }, 'текст', child, [дети]). */
export function h(tag, attrs, ...children) {
  const [name, ...classes] = tag.split('.');
  const el = document.createElement(name || 'div');
  if (classes.length) el.className = classes.join(' ');
  if (attrs && (typeof attrs !== 'object' || attrs instanceof Node || Array.isArray(attrs))) {
    children.unshift(attrs);
    attrs = null;
  }
  for (const [k, v] of Object.entries(attrs || {})) {
    if (v === undefined || v === null || v === false) continue;
    if (k.startsWith('on') && typeof v === 'function') el.addEventListener(k.slice(2), v);
    else if (k === 'class') el.className += (el.className ? ' ' : '') + v;
    else if (k === 'style' && typeof v === 'object') Object.assign(el.style, v);
    else if (k === 'dataset') Object.assign(el.dataset, v);
    else if (v === true) el.setAttribute(k, '');
    else el.setAttribute(k, String(v));
  }
  append(el, children);
  return el;
}

function append(el, children) {
  for (const c of children) {
    if (c === null || c === undefined || c === false) continue;
    if (Array.isArray(c)) append(el, c);
    else el.append(c instanceof Node ? c : document.createTextNode(String(c)));
  }
}

/** Заменить содержимое. */
export function mount(el, ...children) {
  el.replaceChildren();
  append(el, children);
  return el;
}

const URL_RE = /\bhttps?:\/\/[^\s<>"']+[^\s<>"'.,;:!?)\]}»]/g;

/** Текст со ссылками: адреса http(s) — ссылками в новой вкладке, остальное — текстом. */
export function linkify(text) {
  const out = [];
  let last = 0;
  for (const m of String(text || '').matchAll(URL_RE)) {
    if (m.index > last) out.push(text.slice(last, m.index));
    out.push(h('a', { href: m[0], target: '_blank', rel: 'noopener noreferrer nofollow' }, m[0]));
    last = m.index + m[0].length;
  }
  if (last < String(text || '').length) out.push(text.slice(last));
  return out;
}

/** Кружок с буквами: цвет — по hue человека, как в приложении. */
export function avatar(info, size = 40) {
  const name = (info && info.name) || '?';
  const letters = name.trim().split(/\s+/).slice(0, 2).map((w) => w[0] || '').join('').toUpperCase() || '?';
  const hue = Math.round(((info && info.hue) || 0) * 360);
  return h('span.avatar', {
    style: { width: size + 'px', height: size + 'px', fontSize: Math.round(size * 0.38) + 'px', background: `hsl(${hue} 55% 62%)` },
    'aria-hidden': 'true',
  }, letters);
}

/** Короткое уведомление внизу экрана. */
export function toast(text, kind = '') {
  let box = document.getElementById('toasts');
  if (!box) {
    box = h('div', { id: 'toasts', role: 'status', 'aria-live': 'polite' });
    document.body.append(box);
  }
  const t = h('div.toast' + (kind ? '.' + kind : ''), text);
  box.append(t);
  setTimeout(() => t.classList.add('gone'), 3500);
  setTimeout(() => t.remove(), 4000);
}

/** Окно поверх страницы; закрывается Esc, кликом мимо и кнопкой. Возвращает close(). */
export function dialog(title, body, { onClose } = {}) {
  const prev = document.activeElement;
  const close = () => {
    wrap.remove();
    document.removeEventListener('keydown', onKey);
    if (prev && prev.focus) prev.focus();
    if (onClose) onClose();
  };
  const onKey = (e) => { if (e.key === 'Escape') close(); };
  const panel = h('div.dialog', { role: 'dialog', 'aria-modal': 'true', 'aria-label': title },
    h('div.dialog-head', h('h2', title), h('button.icon', { type: 'button', onclick: close, 'aria-label': '×' }, '×')),
    body);
  const wrap = h('div.backdrop', { onclick: (e) => { if (e.target === wrap) close(); } }, panel);
  document.body.append(wrap);
  document.addEventListener('keydown', onKey);
  const first = panel.querySelector('input, textarea, button:not(.icon)');
  (first || panel).focus();
  return close;
}
