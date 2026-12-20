// Разговор с сервером: тот же API, что у телефонов (docs/openapi.yaml).
// Токены: доступа (15 минут) и обновления (одноразовый). «Запомнить» —
// в localStorage, иначе в sessionStorage: закрыли вкладку — вышли.

const KEY = 'memory.session';
const TUS = '1.0.0';
const CHUNK = 1024 * 1024;

export class ApiError extends Error {
  constructor(status, message, data) {
    super(message);
    this.status = status;
    this.data = data || {};
  }
}

function storages() {
  const out = [];
  try { out.push(localStorage); } catch (_) { /* закрыто */ }
  try { out.push(sessionStorage); } catch (_) { /* закрыто */ }
  return out;
}

function newKey() {
  if (crypto.randomUUID) return crypto.randomUUID();
  const b = crypto.getRandomValues(new Uint8Array(16));
  return Array.from(b, (x) => x.toString(16).padStart(2, '0')).join('');
}

function b64(text) {
  return btoa(String.fromCharCode(...new TextEncoder().encode(text)));
}

export class Api {
  constructor() {
    this.session = null;
    this.remember = false;
    this.refreshing = null;
    this.onSignedOut = () => {};
    this.media = new Map();
    for (const s of storages()) {
      try {
        const raw = s.getItem(KEY);
        if (raw) {
          this.session = JSON.parse(raw);
          this.remember = s === storages()[0];
          break;
        }
      } catch (_) { /* испорченное — как будто нет */ }
    }
  }

  get signedIn() { return !!(this.session && this.session.access); }
  get me() { return this.session ? this.session.user : null; }

  save() {
    for (const s of storages()) { try { s.removeItem(KEY); } catch (_) { /* нет */ } }
    if (!this.session) return;
    const [local, session] = storages();
    const target = this.remember ? local : session;
    try { if (target) target.setItem(KEY, JSON.stringify(this.session)); } catch (_) { /* только в памяти */ }
  }

  adopt(tokens, remember) {
    this.remember = !!remember;
    this.session = { access: tokens.access, refresh: tokens.refresh, user: tokens.user, deviceId: tokens.deviceId };
    this.save();
  }

  clear() {
    this.session = null;
    this.save();
    for (const url of this.media.values()) URL.revokeObjectURL(url);
    this.media.clear();
  }

  device() {
    const ua = navigator.userAgent;
    const browser = /Edg\//.test(ua) ? 'Edge' : /Firefox\//.test(ua) ? 'Firefox' : /Chrome\//.test(ua) ? 'Chrome' : /Safari\//.test(ua) ? 'Safari' : 'Браузер';
    return { name: 'Веб · ' + browser, platform: 'web' };
  }

  async login(login, password, code, remember) {
    const body = { login, password, device: this.device() };
    if (code) body.code = code;
    const tokens = await this.call('POST', '/v1/auth/login', body, { auth: false });
    this.adopt(tokens, remember);
    return tokens.user;
  }

  async register(login, password, name, remember) {
    const tokens = await this.call('POST', '/v1/auth/register', { login, password, name, device: this.device() }, { auth: false });
    this.adopt(tokens, remember);
    return tokens.user;
  }

  async logout() {
    try { await this.call('POST', '/v1/auth/logout', {}); } catch (_) { /* всё равно выходим */ }
    this.clear();
  }

  /** Обновить токен доступа; одновременно — один запрос. false — сессия закрыта. */
  refresh() {
    if (!this.session) return Promise.resolve(false);
    if (!this.refreshing) {
      const refresh = this.session.refresh;
      this.refreshing = fetch('/v1/auth/refresh', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ refresh }),
      }).then(async (r) => {
        if (r.ok) {
          const tokens = await r.json();
          this.session = { ...this.session, access: tokens.access, refresh: tokens.refresh, user: tokens.user || this.session.user };
          this.save();
          return true;
        }
        if (r.status === 401) {
          this.clear();
          this.onSignedOut();
        }
        return false;
      }).catch(() => false).finally(() => { this.refreshing = null; });
    }
    return this.refreshing;
  }

  /** Запрос JSON. body — объект (уйдёт JSON) или undefined. */
  async call(method, path, body, { auth = true, idempotent = false, query } = {}) {
    let url = path;
    if (query) {
      const q = new URLSearchParams(Object.entries(query).filter(([, v]) => v !== undefined && v !== null && v !== ''));
      if ([...q].length) url += '?' + q;
    }
    const headers = {};
    if (body !== undefined) headers['Content-Type'] = 'application/json';
    if (idempotent) headers['Idempotency-Key'] = newKey();
    const send = () => {
      if (auth && this.session) headers.Authorization = 'Bearer ' + this.session.access;
      return fetch(url, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
    };
    let r;
    try {
      r = await send();
      if (r.status === 401 && auth && this.session && await this.refresh()) r = await send();
    } catch (e) {
      throw new ApiError(0, 'offline');
    }
    if (r.status === 204) return null;
    const text = await r.text();
    let data = null;
    try { data = text ? JSON.parse(text) : null; } catch (_) { data = null; }
    if (!r.ok) throw new ApiError(r.status, (data && data.error) || r.statusText || String(r.status), data);
    return data;
  }

  get(path, query) { return this.call('GET', path, undefined, { query }); }

  /** Файл с сервера (фото, видео) — копией в памяти вкладки: адреса загрузок требуют входа. */
  async mediaUrl(path) {
    if (!path || !path.startsWith('/v1/uploads/')) return null;
    if (this.media.has(path)) return this.media.get(path);
    const pending = (async () => {
      const go = () => fetch(path, { headers: { Authorization: 'Bearer ' + (this.session ? this.session.access : '') } });
      let r = await go();
      if (r.status === 401 && await this.refresh()) r = await go();
      if (!r.ok) throw new ApiError(r.status, 'media');
      return URL.createObjectURL(await r.blob());
    })();
    this.media.set(path, pending);
    try {
      const url = await pending;
      this.media.set(path, url);
      // Не держать в памяти бесконечно: старые копии отпускаем
      if (this.media.size > 300) {
        const [oldPath, oldUrl] = this.media.entries().next().value;
        this.media.delete(oldPath);
        if (typeof oldUrl === 'string') URL.revokeObjectURL(oldUrl);
      }
      return url;
    } catch (e) {
      this.media.delete(path);
      throw e;
    }
  }

  /** Загрузка tus кусками по 1 МБ; onProgress(0…1). Ответ — путь «/v1/uploads/<id>». */
  async upload(blob, name, onProgress = () => {}) {
    const auth = () => ({ Authorization: 'Bearer ' + (this.session ? this.session.access : ''), 'Tus-Resumable': TUS });
    const meta = `filename ${b64(name || 'file')},filetype ${b64(blob.type || 'application/octet-stream')}`;
    const create = () => fetch('/v1/uploads', { method: 'POST', headers: { ...auth(), 'Upload-Length': String(blob.size), 'Upload-Metadata': meta } });
    let r = await create();
    if (r.status === 401 && await this.refresh()) r = await create();
    if (r.status !== 201) throw new ApiError(r.status, 'upload');
    const loc = r.headers.get('Location') || '';
    const path = '/v1/uploads/' + loc.split('/v1/uploads/')[1];
    let offset = 0;
    let tries = 0;
    while (offset < blob.size) {
      const piece = blob.slice(offset, offset + CHUNK);
      let p;
      try {
        p = await fetch(path, {
          method: 'PATCH',
          headers: { ...auth(), 'Upload-Offset': String(offset), 'Content-Type': 'application/offset+octet-stream' },
          body: piece,
        });
      } catch (_) {
        p = null;
      }
      if (p && p.status === 204) {
        offset = Number(p.headers.get('Upload-Offset')) || offset + piece.size;
        tries = 0;
        onProgress(offset / blob.size);
        continue;
      }
      if (p && p.status === 401 && await this.refresh()) continue;
      // Оборвалось или смещение разошлось — спросить, сколько дошло, и продолжить
      if (++tries > 5) throw new ApiError(p ? p.status : 0, 'upload');
      await new Promise((ok) => setTimeout(ok, 500 * tries));
      const head = await fetch(path, { method: 'HEAD', headers: auth() }).catch(() => null);
      if (head && head.ok) offset = Number(head.headers.get('Upload-Offset')) || offset;
    }
    onProgress(1);
    return path;
  }

  /** Живой канал (docs/REALTIME.md): onEvent(json). Переподключается сам. */
  realtime(onEvent) {
    let socket = null;
    let stopped = false;
    let delay = 1000;
    const open = () => {
      if (stopped || !this.signedIn) return;
      const proto = location.protocol === 'https:' ? 'wss:' : 'ws:';
      socket = new WebSocket(`${proto}//${location.host}/v1/realtime?access=${encodeURIComponent(this.session.access)}`);
      socket.onopen = () => { delay = 1000; };
      socket.onmessage = (m) => {
        try { onEvent(JSON.parse(m.data)); } catch (_) { /* не JSON — пропустить */ }
      };
      socket.onclose = async (e) => {
        socket = null;
        if (stopped) return;
        // 4401 — токен истёк: обновить и сразу снова
        if (e.code === 4401) {
          if (await this.refresh()) { open(); return; }
          return;
        }
        setTimeout(open, delay);
        delay = Math.min(delay * 2, 60000);
      };
    };
    open();
    return {
      send: (o) => { if (socket && socket.readyState === 1) socket.send(JSON.stringify(o)); },
      stop: () => { stopped = true; if (socket) socket.close(); },
    };
  }

  /** Просмотры — пачкой; при закрытии вкладки — keepalive, чтобы дошли. */
  sendViews(ids, keepalive = false) {
    if (!ids.length || !this.signedIn) return;
    fetch('/v1/views', {
      method: 'POST',
      keepalive,
      headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + this.session.access },
      body: JSON.stringify({ ids }),
    }).catch(() => { /* просмотры не главное */ });
  }
}
