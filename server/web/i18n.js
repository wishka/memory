// Языки веб-версии: русский (основной, строки в коде) и английский.
// t('русская строка') — перевод; tf('… %s …', x) — с подстановкой.

const EN = {
  'Лента': 'Feed',
  'Друзья': 'Friends',
  'Интересное': 'Explore',
  'Поиск': 'Search',
  'Переписки': 'Chats',
  'Профиль': 'Profile',
  'Статистика': 'Stats',
  'Новая запись': 'New post',
  'Выйти': 'Sign out',
  'Вход': 'Sign in',
  'Войти': 'Sign in',
  'Регистрация': 'Sign up',
  'Завести аккаунт': 'Create account',
  'Логин': 'Login',
  'Пароль': 'Password',
  'Имя': 'Name',
  'Запомнить на этом компьютере': 'Remember on this computer',
  'Код из приложения-аутентификатора или резервный код': 'Code from your authenticator app or a recovery code',
  'Код': 'Code',
  'Подтвердить': 'Confirm',
  'Уже есть аккаунт? Войти': 'Have an account? Sign in',
  'Нет аккаунта? Завести': 'No account? Create one',
  'Тот же аккаунт, что в приложении на телефоне.': 'The same account as in the phone app.',
  'Нет связи с сервером': "Can't reach the server",
  'Сессия закончилась — войдите снова': 'Session ended — please sign in again',
  'Загружаем…': 'Loading…',
  'Ещё': 'More',
  'Пока пусто.': 'Nothing here yet.',
  'Здесь будут записи тех, на кого вы подписаны. Найти людей — в «Поиске».': "Posts from people you follow will show up here. Find people in Search.",
  'Вы всё посмотрели': "You're all caught up",
  'Нравится': 'Like',
  'Комментарии': 'Comments',
  'Комментарий': 'Comment',
  'Написать комментарий…': 'Write a comment…',
  'Отправить': 'Send',
  'Автор выключил комментарии': 'The author turned off comments',
  'Удалить': 'Delete',
  'Удалить запись?': 'Delete this post?',
  'Запись удалена': 'Post deleted',
  'Отмена': 'Cancel',
  'изменено': 'edited',
  'только что': 'just now',
  '%s мин': '%s min',
  '%s ч': '%s h',
  'вчера': 'yesterday',
  'часть %s': 'part %s',
  'Что нового?': "What's new?",
  'Фото': 'Photo',
  'Опубликовать': 'Publish',
  'Опубликовать позже': 'Publish later',
  'Когда': 'When',
  'Запись опубликована': 'Post published',
  'Запись выйдет %s': 'Post will go out %s',
  'Загружаем фото %s из %s · %s%': 'Uploading photo %s of %s · %s%',
  'Не больше 10 фото': 'No more than 10 photos',
  'Напишите что-нибудь или добавьте фото': 'Write something or add a photo',
  'Убрать': 'Remove',
  'Подписаться': 'Follow',
  'Заявка отправлена': 'Requested',
  'Вы подписаны': 'Following',
  'Отписаться': 'Unfollow',
  'Написать': 'Message',
  'подписчики': 'followers',
  'подписки': 'following',
  'Закрытый профиль': 'Private profile',
  'Записи закрытого профиля видят только друзья.': 'Only friends can see posts of a private profile.',
  'Имя или логин': 'Name or login',
  'Никого не нашли.': 'No one found.',
  'Введите хотя бы 2 буквы.': 'Type at least 2 letters.',
  'Это вы': "That's you",
  'Переписок пока нет. Написать можно со страницы человека.': 'No chats yet. You can message someone from their page.',
  'Группа': 'Group',
  'Запрос': 'Request',
  'Сообщение…': 'Message…',
  '🔒 Секретное сообщение — читается только на телефоне': '🔒 Secret message — readable only on the phone',
  'Вложение': 'Attachment',
  'Мгновения': 'Notes',
  'Ваше мгновение': 'Your note',
  'О чём вы сейчас? До 60 знаков, на сутки': "What's on your mind? Up to 60 characters, for a day",
  'Сохранить': 'Save',
  'Мгновение обновлено': 'Note updated',
  'Мгновение убрано': 'Note removed',
  '%s дн.': '%s days',
  'за %s дн.': 'last %s days',
  'Просмотры': 'Views',
  'Записи': 'Posts',
  'Подписчики': 'Followers',
  'Отклик': 'Engagement',
  'ПРОСМОТРЫ ПО ДНЯМ': 'VIEWS BY DAY',
  'КОГДА СМОТРЯТ': 'WHEN PEOPLE VIEW',
  'ЛУЧШИЕ ЗАПИСИ': 'TOP POSTS',
  'Лучше всего публиковать в %s': 'Best time to post: %s',
  ' и ': ' and ',
  'сегодня': 'today',
  '%s дн. назад': '%s d ago',
  'За этот период записей не было.': 'No posts in this period.',
  'Фото без подписи': 'Photo without caption',
  'Запись': 'Post',
  'Не получилось': 'Something went wrong',
  'Запись не найдена': 'Post not found',
  'Назад': 'Back',
  'Язык': 'Language',
  'Новое сообщение': 'New message',
  'Новый комментарий к вашей записи': 'New comment on your post',
  'На вас подписались': 'You have a new follower',
  'Заявка в друзья': 'Friend request',
  'Слишком много попыток — подождите 15 минут': 'Too many attempts — wait 15 minutes',
  'Опрос': 'Poll',
  'Голосовать — в приложении': 'Vote in the app',
  'Мои записи': 'My posts',
  'Скопировать ссылку': 'Copy link',
  'Ссылка скопирована': 'Link copied',
  'Видео': 'Video',
  'Документ': 'Document',
  'Личное': 'Personal',
  'Заметки читателей': 'Reader notes',
  'Добавить контекст': 'Add context',
  'Читатели добавили контекст': 'Readers added context',
  'Читатели могут добавить к вашей записи контекст. Его покажут, когда достаточно людей отметят его полезным; кто написал — не видно.': 'Readers can add context to your post. It is shown once enough people rate it helpful; who wrote it stays hidden.',
  'Добавьте контекст, если в записи чего-то не хватает или есть ошибка. Заметку покажут, когда её отметят полезной хотя бы трое; ваше имя не видно.': 'Add context if a post is missing something or has a mistake. The note is shown once at least three people rate it helpful; your name stays hidden.',
  'Заметок пока нет.': 'No notes yet.',
  'Показывается под записью': 'Shown under the post',
  'Ваша заметка · ждёт оценок': 'Your note · needs ratings',
  'Ждёт оценок': 'Needs ratings',
  'Полезно': 'Helpful',
  'Бесполезно': 'Not helpful',
  'Написать заметку': 'Write a note',
  'Что важно знать о записи? Факты, без оценок': 'What should people know? Facts, not opinions',
  'Источник: https://…': 'Source: https://…',
  'Источник': 'Source',
  'Заметка': 'Note',
  'Хотя бы %s знаков': 'At least %s characters',
  'Источник — ссылка, начинается с https://': 'The source must be a link starting with https://',
  'Фото, видео или GIF': 'Photo, video or GIF',
  'В комментарий — до %s фото или видео': 'Up to %s photos or videos per comment',
};

const KEY = 'memory.lang';

function pick() {
  try {
    const saved = localStorage.getItem(KEY);
    if (saved === 'ru' || saved === 'en') return saved;
  } catch (_) { /* хранилище закрыто — по языку браузера */ }
  return (navigator.language || 'ru').toLowerCase().startsWith('ru') ? 'ru' : 'en';
}

export let lang = pick();

export function setLang(next) {
  lang = next === 'en' ? 'en' : 'ru';
  try { localStorage.setItem(KEY, lang); } catch (_) { /* не запомним — не беда */ }
  document.documentElement.lang = lang;
}

export function t(ru) {
  return lang === 'en' ? (EN[ru] ?? ru) : ru;
}

export function tf(ru, ...args) {
  let i = 0;
  return t(ru).replace(/%s/g, () => String(args[i++] ?? ''));
}

/** Сколько прошло: «только что», «5 мин», «3 ч», «вчера», дата. */
export function ago(ms, now = Date.now()) {
  const d = Math.max(0, now - ms);
  const min = Math.floor(d / 60000);
  if (min < 1) return t('только что');
  if (min < 60) return tf('%s мин', min);
  const hours = Math.floor(min / 60);
  if (hours < 24) return tf('%s ч', hours);
  if (hours < 48) return t('вчера');
  const date = new Date(ms);
  const sameYear = date.getFullYear() === new Date(now).getFullYear();
  return date.toLocaleDateString(lang === 'en' ? 'en-US' : 'ru-RU', sameYear ? { day: 'numeric', month: 'long' } : { day: 'numeric', month: 'long', year: 'numeric' });
}

/** 1 200 → «1,2 тыс.» / «1.2K». */
export function compact(n) {
  n = Number(n) || 0;
  if (n < 1000) return String(n);
  const short = (v) => (v >= 10 ? Math.round(v) : Math.round(v * 10) / 10);
  if (lang === 'en') return n < 1e6 ? short(n / 1e3) + 'K' : short(n / 1e6) + 'M';
  return String(n < 1e6 ? short(n / 1e3) + ' тыс.' : short(n / 1e6) + ' млн').replace('.', ',').replace(' тыс,', ' тыс.');
}
