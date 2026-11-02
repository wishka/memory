// Сгенерировано scripts/sync_guide.py из docs/guide/guide.json — не править руками.
import Foundation

/// Главы гида. Текст — в docs/guide/guide.json.
enum GuideContent {
    static let chapters: [GuideChapter] = [chapter0(), chapter1(), chapter2(), chapter3(), chapter4(), chapter5(), chapter6(), chapter7(), chapter8(), chapter9(), chapter10(), chapter11()]

    private static func chapter0() -> GuideChapter {
        var topics: [GuideTopic] = []
        topics.append(GuideTopic(
            id: "signup", title: GuideText(ru: "Регистрация и вход", en: "Signing up and in", hy: "Գրանցում և մուտք", ko: "가입 및 로그인", ja: "登録とログイン"),
            steps: [
                GuideText(ru: "Придумайте логин и пароль — от 8 символов.", en: "Pick a username and a password of 8 characters or more.", hy: "Ընտրեք մուտքանուն և գաղտնաբառ՝ առնվազն 8 նիշ։", ko: "아이디와 8자 이상의 비밀번호를 정하세요.", ja: "ユーザー名と8文字以上のパスワードを決めてください。"),
                GuideText(ru: "Отметьте три галочки: вам есть 16 лет, вы принимаете соглашение и правила, вы согласны на обработку данных.", en: "Tick three boxes: you are 16 or older, you accept the terms and rules, and you consent to data processing.", hy: "Նշեք երեք վանդակները՝ դուք 16 տարեկան եք կամ ավելի, ընդունում եք համաձայնագիրը և կանոնները, համաձայն եք տվյալների մշակմանը։", ko: "세 가지에 체크하세요: 만 16세 이상, 이용약관 및 규칙 동의, 개인정보 처리 동의.", ja: "3つにチェックしてください：16歳以上であること、利用規約とルールへの同意、データ処理への同意です。"),
                GuideText(ru: "Memory запомнит вас — пароль понадобится, только если вы выйдете.", en: "Memory remembers you — you only need the password again after signing out.", hy: "Memory-ն կհիշի ձեզ․ գաղտնաբառը պետք կգա միայն, եթե դուրս գաք։", ko: "Memory가 로그인 상태를 기억해요. 로그아웃했을 때만 비밀번호가 다시 필요해요.", ja: "Memoryはログイン状態を記憶します。パスワードが必要なのはログアウトしたときだけです。"),
                GuideText(ru: "После пяти неверных попыток вход закрывается на 30 секунд.", en: "After five wrong attempts, signing in is paused for 30 seconds.", hy: "Հինգ սխալ փորձից հետո մուտքը փակվում է 30 վայրկյանով։", ko: "5번 잘못 입력하면 30초 동안 로그인할 수 없어요.", ja: "5回間違えると、30秒間ログインできなくなります。"),
            ],
            tip: GuideText(ru: "Хотите сначала осмотреться — войдите в демо: логин demo, пароль memory2026.", en: "Want to look around first? Use the demo: username demo, password memory2026.", hy: "Ուզո՞ւմ եք նախ ծանոթանալ․ մտեք դեմո՝ մուտքանուն demo, գաղտնաբառ memory2026։", ko: "먼저 둘러보고 싶다면 데모로 로그인하세요: 아이디 demo, 비밀번호 memory2026.", ja: "まずは見てみたい方はデモでログインしてください：ユーザー名 demo、パスワード memory2026。"), action: nil
        ))
        topics.append(GuideTopic(
            id: "taste", title: GuideText(ru: "Знакомство до регистрации", en: "A taste before signing up", hy: "Ծանոթություն մինչև գրանցումը", ko: "가입 전 미리 보기", ja: "登録前にお試し"),
            steps: [
                GuideText(ru: "На первом экране выберите три любимых фильма или книги.", en: "On the first screen, pick three favourite films or books.", hy: "Առաջին էկրանին ընտրեք երեք սիրելի ֆիլմ կամ գիրք։", ko: "첫 화면에서 좋아하는 영화나 책을 세 개 고르세요.", ja: "最初の画面で、好きな映画や本を3つ選んでください。"),
                GuideText(ru: "Сразу появится ваша полка и первый совет от людей с похожим вкусом.", en: "Your shelf appears right away, with a first tip from people with similar taste.", hy: "Անմիջապես կհայտնվի ձեր դարակը և առաջին խորհուրդը նման ճաշակ ունեցող մարդկանցից։", ko: "바로 내 책장이 생기고, 취향이 비슷한 사람들의 첫 추천이 나타나요.", ja: "すぐにあなたの本棚ができ、好みが似た人からの最初のおすすめが表示されます。"),
                GuideText(ru: "«Сохранить мою полку» ведёт к регистрации — выбранное перейдёт в новый аккаунт.", en: "“Save my shelf” takes you to sign-up, and your picks move into the new account.", hy: "«Պահպանել իմ դարակը» կոճակը տանում է գրանցման․ ընտրածը կտեղափոխվի նոր հաշիվ։", ko: "‘내 책장 저장’을 누르면 가입으로 이어지고, 고른 항목은 새 계정으로 옮겨져요.", ja: "「本棚を保存」をタップすると登録に進み、選んだ作品は新しいアカウントに引き継がれます。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "tabs", title: GuideText(ru: "Семь вкладок", en: "The seven tabs", hy: "Յոթ ներդիր", ko: "7개의 탭", ja: "7つのタブ"),
            steps: [
                GuideText(ru: "Лента — записи людей: тексты, фото, чек-ины, опросы.", en: "Feed — people’s posts: text, photos, check-ins, polls.", hy: "Լրահոս՝ մարդկանց գրառումները՝ տեքստեր, լուսանկարներ, չեք-իններ, հարցումներ։", ko: "피드 — 사람들의 게시물: 글, 사진, 체크인, 투표.", ja: "フィード — みんなの投稿：テキスト、写真、チェックイン、アンケート。"),
                GuideText(ru: "Истории — ваши записи и записи друзей.", en: "Stories — your posts and your friends’.", hy: "Պատմություններ՝ ձեր և ընկերների գրառումները։", ko: "스토리 — 내 게시물과 친구들의 게시물.", ja: "ストーリー — あなたと友達の投稿。"),
                GuideText(ru: "PRISM — короткие вертикальные ролики во весь экран.", en: "PRISM — short full-screen vertical videos.", hy: "PRISM՝ կարճ ուղղահայաց տեսահոլովակներ ամբողջ էկրանով։", ko: "PRISM — 전체 화면으로 보는 짧은 세로 영상.", ja: "PRISM — 全画面で見る短い縦型動画。"),
                GuideText(ru: "Чаты — переписка, голосовые, вложения.", en: "Chats — messages, voice notes, attachments.", hy: "Զրույցներ՝ նամակագրություն, ձայնային հաղորդագրություններ, կցորդներ։", ko: "채팅 — 메시지, 음성 메시지, 첨부 파일.", ja: "チャット — メッセージ、ボイスメッセージ、添付ファイル。"),
                GuideText(ru: "Группы — сообщества по интересам и витрины магазинов.", en: "Groups — communities around interests, and shop showcases.", hy: "Խմբեր՝ ըստ հետաքրքրությունների համայնքներ և խանութների ցուցափեղկեր։", ko: "그룹 — 관심사별 커뮤니티와 쇼핑몰 쇼케이스.", ja: "グループ — 趣味のコミュニティとショップのショーケース。"),
                GuideText(ru: "Вместе — общие цели, обмен навыками, клады и вылазки.", en: "Together — shared goals, skill swaps, caches and outings.", hy: "Միասին՝ ընդհանուր նպատակներ, հմտությունների փոխանակում, գանձեր և արշավներ։", ko: "함께 — 공동 목표, 스킬 교환, 보물, 나들이.", ja: "一緒に — 共通の目標、スキル交換、宝物、おでかけ。"),
                GuideText(ru: "Профиль — ваша страница, полка, студия стикеров и настройки.", en: "Profile — your page, shelf, sticker studio and settings.", hy: "Պրոֆիլ՝ ձեր էջը, դարակը, ստիկերների ստուդիան և կարգավորումները։", ko: "프로필 — 내 페이지, 책장, 스티커 스튜디오, 설정.", ja: "プロフィール — あなたのページ、本棚、ステッカースタジオ、設定。"),
            ],
            tip: GuideText(ru: "Подпись видна у выбранной вкладки; на остальных — только значок.", en: "Only the selected tab shows its name; the others show just an icon.", hy: "Անվանումը երևում է միայն ընտրված ներդիրի մոտ, մյուսների մոտ՝ միայն պատկերակը։", ko: "선택한 탭에만 이름이 보이고, 나머지 탭에는 아이콘만 보여요.", ja: "名前が表示されるのは選択中のタブだけで、ほかのタブはアイコンのみです。"), action: nil
        ))
        topics.append(GuideTopic(
            id: "back", title: GuideText(ru: "Как вернуться назад", en: "Going back", hy: "Ինչպես վերադառնալ", ko: "뒤로 가기", ja: "戻る方法"),
            steps: [
                GuideText(ru: "Жест или кнопка «назад» закрывает то, что открыто последним: фото, обсуждение, переписку, страницу человека, группу.", en: "The back gesture or button closes whatever opened last: a photo, comments, a chat, a person’s page, a group.", hy: "«Հետ» ժեստը կամ կոճակը փակում է վերջին բացվածը՝ լուսանկարը, քննարկումը, զրույցը, մարդու էջը, խումբը։", ko: "뒤로 가기 제스처나 버튼은 마지막에 연 것을 닫아요: 사진, 댓글, 채팅, 다른 사람의 페이지, 그룹.", ja: "戻るジェスチャーやボタンで、最後に開いたものが閉じます：写真、コメント、チャット、相手のページ、グループ。"),
                GuideText(ru: "Со всех вкладок «назад» ведёт в Ленту, из Ленты — выход из приложения.", en: "From any tab, back leads to the Feed; from the Feed it leaves the app.", hy: "Բոլոր ներդիրներից «Հետ»-ը տանում է Լրահոս, իսկ Լրահոսից՝ դուրս է գալիս հավելվածից։", ko: "어느 탭에서든 뒤로 가기를 누르면 피드로 이동하고, 피드에서는 앱이 종료돼요.", ja: "どのタブからでも戻るとフィードに移動し、フィードから戻るとアプリを終了します。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "nudges", title: GuideText(ru: "Уведомления о людях", en: "Notifications about people", hy: "Ծանուցումներ մարդկանց մասին", ko: "사람 관련 알림", ja: "人に関する通知"),
            steps: [
                GuideText(ru: "Memory пишет о важном: подруга отметила фильм, который вы обсуждали; в группе новый участник; готовы итоги месяца.", en: "Memory tells you what matters: a friend checked in to a film you discussed, a new member joined your group, your monthly recap is ready.", hy: "Memory-ն տեղեկացնում է կարևորի մասին՝ ընկերուհին նշել է ֆիլմը, որը դուք քննարկել եք, խմբում նոր մասնակից կա, ամսվա ամփոփումը պատրաստ է։", ko: "Memory가 중요한 소식을 알려 줘요: 친구가 함께 이야기한 영화에 체크인했을 때, 그룹에 새 멤버가 들어왔을 때, 이달의 돌아보기가 준비됐을 때.", ja: "Memoryが大事なことをお知らせします：友達が話題にした映画にチェックインしたとき、グループに新しいメンバーが参加したとき、今月の振り返りができたとき。"),
                GuideText(ru: "Пока приложение открыто — плашка сверху, нажатие ведёт к событию.", en: "While the app is open, a banner slides in at the top; tap it to go there.", hy: "Երբ հավելվածը բաց է, վերևում հայտնվում է վահանակ․ սեղմելով՝ կանցնեք իրադարձությանը։", ko: "앱이 열려 있을 때는 위쪽에 배너가 나타나요. 누르면 해당 내용으로 이동해요.", ja: "アプリを開いているときは上部にバナーが表示されます。タップするとその内容に移動します。"),
                GuideText(ru: "Что присылать и с каким звуком — в настройках уведомлений и звуков.", en: "Choose what to receive and which sound to play in notification and sound settings.", hy: "Ինչ ստանալ և ինչ ձայնով՝ ընտրեք ծանուցումների և ձայների կարգավորումներում։", ko: "받을 알림과 알림음은 알림 및 소리 설정에서 고를 수 있어요.", ja: "受け取る通知とサウンドは、通知とサウンドの設定で選べます。"),
            ],
            tip: nil, action: .notifications
        ))
        return GuideChapter(id: "start", emoji: "🚀",
                            title: GuideText(ru: "Первые шаги", en: "First steps", hy: "Առաջին քայլեր", ko: "시작하기", ja: "はじめに"),
                            lead: GuideText(ru: "Вход, вкладки и как здесь всё устроено", en: "Signing in, tabs and how things work", hy: "Մուտք, ներդիրներ և ինչպես է ամեն ինչ աշխատում", ko: "로그인, 탭, 기본 사용법", ja: "ログイン、タブ、基本の使い方"),
                            topics: topics)
    }

    private static func chapter1() -> GuideChapter {
        var topics: [GuideTopic] = []
        topics.append(GuideTopic(
            id: "post", title: GuideText(ru: "Новая запись", en: "A new post", hy: "Նոր գրառում", ko: "새 게시물", ja: "新しい投稿"),
            steps: [
                GuideText(ru: "Нажмите на поле вверху Ленты и напишите текст.", en: "Tap the field at the top of the Feed and write something.", hy: "Սեղմեք Լրահոսի վերևի դաշտին և գրեք տեքստը։", ko: "피드 맨 위의 입력란을 누르고 글을 써 보세요.", ja: "フィードの一番上の入力欄をタップして、テキストを書いてください。"),
                GuideText(ru: "Добавьте фото или видео — из галереи или с камеры, до 10 на запись.", en: "Add photos or videos from the gallery or camera, up to 10 per post.", hy: "Ավելացրեք լուսանկար կամ տեսանյութ պատկերասրահից կամ տեսախցիկից՝ մինչև 10 մեկ գրառման մեջ։", ko: "갤러리나 카메라에서 사진이나 영상을 추가하세요. 게시물당 최대 10개까지 가능해요.", ja: "ギャラリーやカメラから写真・動画を追加できます。1投稿につき最大10件です。"),
                GuideText(ru: "Можно приложить свой стикер, гифку, музыку, опрос или чек-ин.", en: "You can attach your own sticker, a GIF, music, a poll or a check-in.", hy: "Կարող եք կցել ձեր ստիկերը, GIF, երաժշտություն, հարցում կամ չեք-ին։", ko: "내 스티커, GIF, 음악, 투표, 체크인도 첨부할 수 있어요.", ja: "自作ステッカー、GIF、音楽、アンケート、チェックインも添付できます。"),
                GuideText(ru: "Нажмите «Опубликовать».", en: "Tap “Post”.", hy: "Սեղմեք «Հրապարակել»։", ko: "‘게시’를 누르세요.", ja: "「投稿」をタップします。"),
            ],
            tip: nil, action: .feed
        ))
        topics.append(GuideTopic(
            id: "scenarios", title: GuideText(ru: "Сценарии: фильм, пробежка, книга", en: "Shortcuts: film, run, book", hy: "Սցենարներ՝ ֆիլմ, վազք, գիրք", ko: "바로가기: 영화, 달리기, 책", ja: "ショートカット：映画、ラン、本"),
            steps: [
                GuideText(ru: "Над полем записи — «Посмотрел фильм», «Пробежка», «Книга», «Я здесь».", en: "Above the post field: “Watched a movie”, “Run”, “Book”, “I’m here”.", hy: "Գրառման դաշտի վերևում՝ «Դիտեցի ֆիլմ», «Վազք», «Գիրք», «Ես այստեղ եմ»։", ko: "입력란 위에 ‘영화 봤어요’, ‘달리기’, ‘책’, ‘여기 있어요’가 있어요.", ja: "入力欄の上に「映画を観た」「ランニング」「本」「ここにいます」があります。"),
                GuideText(ru: "Сценарий сразу открывает чек-ин с нужными полями.", en: "A shortcut opens a check-in with the right fields.", hy: "Սցենարն անմիջապես բացում է չեք-ինը՝ անհրաժեշտ դաշտերով։", ko: "바로가기를 누르면 필요한 항목이 담긴 체크인이 바로 열려요.", ja: "ショートカットをタップすると、必要な項目が入ったチェックインがすぐに開きます。"),
                GuideText(ru: "После публикации видно, что изменилось: полка, вклад в общие цели, план недели.", en: "After posting you see what changed: your shelf, your share in shared goals, your weekly plan.", hy: "Հրապարակելուց հետո երևում է, թե ինչ է փոխվել՝ դարակը, ներդրումը ընդհանուր նպատակներում, շաբաթվա պլանը։", ko: "게시 후에는 무엇이 바뀌었는지 보여 줘요: 책장, 공동 목표 기여도, 주간 계획.", ja: "投稿後は何が変わったかが表示されます：本棚、共通の目標への貢献、週間プラン。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "checkin", title: GuideText(ru: "Чек-ины", en: "Check-ins", hy: "Չեք-իններ", ko: "체크인", ja: "チェックイン"),
            steps: [
                GuideText(ru: "20 занятий: фильм, книга, бег, йога, кофе, концерт, путешествие, «я здесь», настроение и другие.", en: "20 activities: film, book, running, yoga, coffee, concert, travel, “I’m here”, mood and more.", hy: "20 զբաղմունք՝ ֆիլմ, գիրք, վազք, յոգա, սուրճ, համերգ, ճամփորդություն, «ես այստեղ եմ», տրամադրություն և այլն։", ko: "20가지 활동: 영화, 책, 달리기, 요가, 커피, 콘서트, 여행, ‘여기 있어요’, 기분 등.", ja: "20種類のアクティビティ：映画、本、ランニング、ヨガ、コーヒー、コンサート、旅行、「ここにいます」、気分など。"),
                GuideText(ru: "Укажите, что именно и сколько: километры, минуты, страницы.", en: "Say what exactly and how much: kilometres, minutes, pages.", hy: "Նշեք, թե կոնկրետ ինչ և որքան՝ կիլոմետրեր, րոպեներ, էջեր։", ko: "무엇을 얼마나 했는지 적어 주세요: 킬로미터, 분, 페이지.", ja: "何をどれだけしたかを入力してください：キロメートル、分、ページ。"),
                GuideText(ru: "Фильмам и книгам можно поставить оценку 1–5, книге — статус: хочу, читаю, прочитал.", en: "Rate films and books 1–5; give a book a status: want to read, reading, finished.", hy: "Ֆիլմերին և գրքերին կարող եք գնահատական տալ 1–5, գրքին՝ կարգավիճակ՝ ուզում եմ կարդալ, կարդում եմ, կարդացել եմ։", ko: "영화와 책에는 1~5점으로 평점을 줄 수 있고, 책에는 상태도 정할 수 있어요: 읽고 싶음, 읽는 중, 다 읽음.", ja: "映画と本は1〜5で評価できます。本にはステータスも付けられます：読みたい、読んでいる、読み終えた。"),
                GuideText(ru: "Для пробежки укажите время — Memory посчитает темп.", en: "For a run, enter the time and Memory works out your pace.", hy: "Վազքի համար նշեք ժամանակը, և Memory-ն կհաշվի տեմպը։", ko: "달리기는 시간을 입력하면 Memory가 페이스를 계산해 줘요.", ja: "ランニングは時間を入力すると、Memoryがペースを計算します。"),
                GuideText(ru: "Своё занятие: название, эмодзи и единица. Долгое нажатие на своё — удалить.", en: "Your own activity: a name, an emoji and a unit. Long-press your own to delete it.", hy: "Ձեր զբաղմունքը՝ անվանում, էմոջի և միավոր։ Ձերը ջնջելու համար՝ երկար սեղմեք։", ko: "나만의 활동: 이름, 이모지, 단위. 내가 만든 활동을 길게 누르면 삭제할 수 있어요.", ja: "オリジナルのアクティビティ：名前、絵文字、単位を設定。自作のものは長押しで削除できます。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "poll", title: GuideText(ru: "Опросы", en: "Polls", hy: "Հարցումներ", ko: "투표", ja: "アンケート"),
            steps: [
                GuideText(ru: "От 2 до 10 вариантов, один или несколько ответов.", en: "2 to 10 options, single or multiple choice.", hy: "2-ից 10 տարբերակ, մեկ կամ մի քանի պատասխան։", ko: "선택지 2~10개, 단일 또는 복수 선택.", ja: "選択肢は2〜10個、単一または複数回答。"),
                GuideText(ru: "Голос можно поменять, пока опрос открыт.", en: "You can change your vote while the poll is open.", hy: "Ձայնը կարող եք փոխել, քանի դեռ հարցումը բաց է։", ko: "투표가 진행 중이면 언제든 바꿀 수 있어요.", ja: "アンケートの受付中なら、投票を変更できます。"),
                GuideText(ru: "Автор завершает опрос — итоги видны всем.", en: "The author closes the poll and everyone sees the results.", hy: "Հեղինակն ավարտում է հարցումը, և արդյունքները տեսանելի են բոլորին։", ko: "작성자가 투표를 마감하면 모두가 결과를 볼 수 있어요.", ja: "作成者がアンケートを締め切ると、全員が結果を見られます。"),
            ],
            tip: GuideText(ru: "Опросы работают в Ленте, в группах и в переписке.", en: "Polls work in the Feed, in groups and in chats.", hy: "Հարցումներն աշխատում են Լրահոսում, խմբերում և զրույցներում։", ko: "투표는 피드, 그룹, 채팅에서 사용할 수 있어요.", ja: "アンケートはフィード、グループ、チャットで使えます。"), action: nil
        ))
        topics.append(GuideTopic(
            id: "gif", title: GuideText(ru: "Гифки", en: "GIFs", hy: "GIF-եր", ko: "GIF", ja: "GIF"),
            steps: [
                GuideText(ru: "Встроенный набор Memory, недавние и свои из галереи.", en: "Memory’s built-in set, your recent ones, and your own from the gallery.", hy: "Memory-ի ներկառուցված հավաքածուն, վերջին օգտագործվածները և ձերը՝ պատկերասրահից։", ko: "Memory 기본 세트, 최근 사용한 GIF, 갤러리의 내 GIF.", ja: "Memoryの内蔵セット、最近使ったもの、ギャラリーの自分のGIF。"),
                GuideText(ru: "Поиск по всем гифкам GIPHY — по слову.", en: "Search all of GIPHY by keyword.", hy: "Որոնում GIPHY-ի բոլոր GIF-երում՝ ըստ բառի։", ko: "키워드로 GIPHY의 모든 GIF를 검색할 수 있어요.", ja: "キーワードでGIPHYのすべてのGIFを検索できます。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "like", title: GuideText(ru: "«Нравится» и комментарии", en: "Likes and comments", hy: "«Հավանել» և մեկնաբանություններ", ko: "좋아요와 댓글", ja: "いいねとコメント"),
            steps: [
                GuideText(ru: "Сердечко под записью — «нравится»: вспышка искры и кристальное сердце.", en: "The heart under a post is a like — a spark and a crystal heart.", hy: "Գրառման տակի սրտիկը՝ «հավանել»․ կայծի բռնկում և բյուրեղյա սիրտ։", ko: "게시물 아래 하트가 ‘좋아요’예요. 반짝이는 불꽃과 크리스털 하트가 나타나요.", ja: "投稿の下のハートが「いいね」です。火花がきらめき、クリスタルのハートが現れます。"),
                GuideText(ru: "Нажмите на комментарии, чтобы открыть обсуждение.", en: "Tap the comment count to open the discussion.", hy: "Սեղմեք մեկնաբանություններին՝ քննարկումը բացելու համար։", ko: "댓글 수를 누르면 댓글이 열려요.", ja: "コメント数をタップすると、コメント欄が開きます。"),
                GuideText(ru: "Долгое нажатие на комментарий — ответить, скопировать, открыть автора, пожаловаться или удалить свой.", en: "Long-press a comment to reply, copy, open the author, report it, or delete your own.", hy: "Երկար սեղմեք մեկնաբանության վրա՝ պատասխանելու, պատճենելու, հեղինակին բացելու, բողոքելու կամ ձերը ջնջելու համար։", ko: "댓글을 길게 누르면 답글, 복사, 작성자 보기, 신고, 내 댓글 삭제를 할 수 있어요.", ja: "コメントを長押しすると、返信、コピー、投稿者を表示、報告、自分のコメントの削除ができます。"),
                GuideText(ru: "Ответить можно своим стикером — кнопка слева от поля.", en: "Reply with your own sticker using the button left of the field.", hy: "Կարող եք պատասխանել ձեր ստիկերով՝ դաշտից ձախ գտնվող կոճակով։", ko: "입력란 왼쪽 버튼으로 내 스티커를 답글로 보낼 수 있어요.", ja: "入力欄の左のボタンから、自作ステッカーで返信できます。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "activity", title: GuideText(ru: "Колокольчик: кто оценил и упомянул", en: "The bell: who liked and mentioned you", hy: "Զանգակ․ ով հավանեց և նշեց ձեզ", ko: "알림 벨: 좋아요와 언급", ja: "ベル：いいねとメンション"),
            steps: [
                GuideText(ru: "В «Ленте» вверху — колокольчик. Точка на нём — сколько нового.", en: "At the top of the Feed there’s a bell. The badge shows how much is new.", hy: "«Լրահոսի» վերևում զանգակ է։ Նրա վրայի կետը ցույց է տալիս՝ որքան նոր բան կա։", ko: "피드 위쪽에 벨이 있어요. 배지는 새 알림 수를 보여 줘요.", ja: "フィードの上部にベルがあります。バッジは新着の数を示します。"),
                GuideText(ru: "Внутри — кто оценил и прокомментировал ваши записи, упомянул вас, позвал в друзья или начал эфир.", en: "Inside: who liked or commented on your posts, mentioned you, sent a friend request or went live.", hy: "Ներսում՝ ով հավանեց կամ մեկնաբանեց ձեր գրառումները, նշեց ձեզ, ընկերության հայտ ուղարկեց կամ եթեր սկսեց։", ko: "안에는 내 게시물에 좋아요나 댓글을 남긴 사람, 나를 언급한 사람, 친구 요청을 보낸 사람, 라이브를 시작한 사람이 보여요.", ja: "中には、あなたの投稿にいいねやコメントをした人、あなたをメンションした人、友達リクエストを送った人、ライブを始めた人が表示されます。"),
                GuideText(ru: "Заявки в друзья можно принять прямо там. Нажатие на событие ведёт к записи или человеку.", en: "You can accept friend requests right there. Tapping an event opens the post or person.", hy: "Ընկերության հայտերը կարող եք ընդունել հենց այնտեղ։ Իրադարձության վրա սեղմելը տանում է գրառմանը կամ մարդուն։", ko: "친구 요청은 거기서 바로 수락할 수 있어요. 항목을 누르면 해당 게시물이나 사람으로 이동해요.", ja: "友達リクエストはその場で承認できます。項目をタップすると、その投稿や人のページに移動します。"),
            ],
            tip: GuideText(ru: "Несколько «нравится» к одной записи складываются в одну строку.", en: "Several likes on one post are combined into a single line.", hy: "Մեկ գրառման մի քանի հավանումները միավորվում են մեկ տողում։", ko: "한 게시물에 달린 여러 좋아요는 한 줄로 묶여 표시돼요.", ja: "1つの投稿への複数のいいねは、1行にまとめて表示されます。"), action: .feed
        ))
        topics.append(GuideTopic(
            id: "search", title: GuideText(ru: "Поиск, #теги и @упоминания", en: "Search, #tags and @mentions", hy: "Որոնում, #պիտակներ և @նշումներ", ko: "검색, #태그, @언급", ja: "検索、#タグ、@メンション"),
            steps: [
                GuideText(ru: "Лупа в «Ленте» — поиск людей, записей, групп и тегов.", en: "The magnifier in the Feed searches people, posts, groups and tags.", hy: "«Լրահոսի» խոշորացույցը որոնում է մարդկանց, գրառումներ, խմբեր և պիտակներ։", ko: "피드의 돋보기로 사람, 게시물, 그룹, 태그를 검색할 수 있어요.", ja: "フィードの虫めがねで、人、投稿、グループ、タグを検索できます。"),
                GuideText(ru: "Пишите #тег в записи — по нему записи найдут другие. Нажатие на тег открывает все записи с ним.", en: "Write a #tag in a post so others can find it. Tapping a tag shows all posts with it.", hy: "Գրառման մեջ գրեք #պիտակ, որ ուրիշները գտնեն այն։ Պիտակի վրա սեղմելը ցույց է տալիս դրանով բոլոր գրառումները։", ko: "게시물에 #태그를 쓰면 다른 사람들이 찾을 수 있어요. 태그를 누르면 그 태그가 달린 게시물이 모두 보여요.", ja: "投稿に#タグを書くと、ほかの人が見つけやすくなります。タグをタップすると、そのタグの付いた投稿がすべて表示されます。"),
                GuideText(ru: "Наберите @ и начало имени — Memory подскажет человека. Он узнает об упоминании.", en: "Type @ and the start of a name — Memory suggests the person. They’ll be notified of the mention.", hy: "Գրեք @ և անվան սկիզբը — Memory-ն կառաջարկի մարդուն։ Նա կիմանա նշման մասին։", ko: "@와 이름 앞부분을 입력하면 Memory가 사람을 추천해 줘요. 언급된 사람에게는 알림이 가요.", ja: "@と名前の最初を入力すると、Memoryが候補を表示します。メンションされた人には通知が届きます。"),
            ],
            tip: nil, action: .feed
        ))
        topics.append(GuideTopic(
            id: "edit-share", title: GuideText(ru: "Изменить запись и поделиться ссылкой", en: "Edit a post and share a link", hy: "Խմբագրել գրառումը և կիսվել հղումով", ko: "게시물 편집 및 링크 공유", ja: "投稿の編集とリンクの共有"),
            steps: [
                GuideText(ru: "«⋯» на своей записи → «Изменить»: поправьте текст или уберите лишние фото. У записи появится пометка «изменено».", en: "“⋯” on your post → “Edit”: fix the text or remove extra photos. The post gets an “edited” mark.", hy: "Ձեր գրառման «⋯» → «Խմբագրել»՝ ուղղեք տեքստը կամ հեռացրեք ավելորդ լուսանկարները։ Գրառման վրա կհայտնվի «խմբագրված» նշումը։", ko: "내 게시물의 ‘⋯’ → ‘편집’: 글을 고치거나 필요 없는 사진을 지우세요. 게시물에 ‘편집됨’ 표시가 붙어요.", ja: "自分の投稿の「⋯」→「編集」：テキストを直したり、不要な写真を削除したりできます。投稿には「編集済み」と表示されます。"),
                GuideText(ru: "«⋯» на любой записи → «Поделиться ссылкой» или «Скопировать ссылку».", en: "“⋯” on any post → “Share link” or “Copy link”.", hy: "Ցանկացած գրառման «⋯» → «Կիսվել հղումով» կամ «Պատճենել հղումը»։", ko: "아무 게시물의 ‘⋯’ → ‘링크 공유’ 또는 ‘링크 복사’.", ja: "どの投稿でも「⋯」→「リンクを共有」または「リンクをコピー」。"),
                GuideText(ru: "Ссылка открывает запись в Memory, а без приложения — подскажет, как его поставить. Ссылку на профиль — «⋯» на странице человека.", en: "The link opens the post in Memory, or explains how to install the app. For a profile link — “⋯” on the person’s page.", hy: "Հղումը բացում է գրառումը Memory-ում, իսկ առանց հավելվածի՝ կբացատրի, ինչպես տեղադրել այն։ Պրոֆիլի հղումը՝ մարդու էջի «⋯»։", ko: "링크를 누르면 Memory에서 게시물이 열리고, 앱이 없으면 설치 방법을 안내해 줘요. 프로필 링크는 상대 페이지의 ‘⋯’에서 받을 수 있어요.", ja: "リンクを開くとMemoryで投稿が表示され、アプリがない場合はインストール方法を案内します。プロフィールのリンクは相手のページの「⋯」から。"),
            ],
            tip: nil, action: .feed
        ))
        topics.append(GuideTopic(
            id: "repost", title: GuideText(ru: "Репост и «Отправить в чат»", en: "Repost and “Send to chat”", hy: "Վերահրապարակում և «Ուղարկել զրույցին»", ko: "리포스트와 ‘채팅으로 보내기’", ja: "リポストと「チャットに送信」"),
            steps: [
                GuideText(ru: "Под записью — значок репоста: запись появится у вас в ленте карточкой, можно добавить свои слова.", en: "Under a post is the repost icon: it appears in your feed as a card, and you can add your own words.", hy: "Գրառման տակ վերահրապարակման պատկերակն է․ այն կհայտնվի ձեր լրահոսում քարտով, կարող եք ավելացնել ձեր խոսքերը։", ko: "게시물 아래 리포스트 아이콘: 내 피드에 카드로 올라가고, 내 생각을 덧붙일 수 있어요.", ja: "投稿の下にあるリポストアイコン：あなたのフィードにカードとして表示され、ひとことを添えられます。"),
                GuideText(ru: "Самолётик справа — отправить запись кому-то в переписку.", en: "The paper plane on the right sends the post to someone’s chat.", hy: "Աջ կողմի ինքնաթիռիկը՝ գրառումն ուղարկել որևէ մեկի զրույցին։", ko: "오른쪽 종이비행기를 누르면 게시물을 다른 사람과의 채팅으로 보낼 수 있어요.", ja: "右の紙飛行機で、投稿を誰かとのチャットに送れます。"),
                GuideText(ru: "Нажатие на карточку внутри репоста открывает оригинал.", en: "Tapping the card inside a repost opens the original.", hy: "Վերահրապարակման ներսի քարտին սեղմելով՝ կբացվի բնօրինակը։", ko: "리포스트 안의 카드를 누르면 원본이 열려요.", ja: "リポスト内のカードをタップすると、元の投稿が開きます。"),
            ],
            tip: GuideText(ru: "Записями закрытого профиля поделиться нельзя.", en: "Posts from a private profile can’t be shared.", hy: "Փակ պրոֆիլի գրառումներով հնարավոր չէ կիսվել։", ko: "비공개 프로필의 게시물은 공유할 수 없어요.", ja: "非公開プロフィールの投稿は共有できません。"), action: .feed
        ))
        topics.append(GuideTopic(
            id: "photos", title: GuideText(ru: "Фото и видео на весь экран", en: "Full-screen photos and videos", hy: "Լուսանկարներ և տեսանյութեր ամբողջ էկրանով", ko: "전체 화면 사진과 영상", ja: "写真・動画を全画面で"),
            steps: [
                GuideText(ru: "Нажмите на фото или видео — откроется на весь экран.", en: "Tap a photo or video to open it full screen.", hy: "Սեղմեք լուսանկարին կամ տեսանյութին, և այն կբացվի ամբողջ էկրանով։", ko: "사진이나 영상을 누르면 전체 화면으로 열려요.", ja: "写真や動画をタップすると、全画面で開きます。"),
                GuideText(ru: "Двумя пальцами — увеличить, двойное касание — увеличить в этой точке.", en: "Pinch to zoom; double-tap to zoom in at that spot.", hy: "Երկու մատով՝ մեծացնել, կրկնակի հպումով՝ մեծացնել այդ կետում։", ko: "두 손가락으로 확대하고, 두 번 탭하면 그 위치를 확대해요.", ja: "2本指で拡大、ダブルタップでその位置を拡大します。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "place-tags", title: GuideText(ru: "Место и отметки на фото", en: "Place and photo tags", hy: "Վայր և նշումներ լուսանկարներում", ko: "장소와 사진 태그", ja: "場所と写真のタグ"),
            steps: [
                GuideText(ru: "Значок глобуса в новой записи — добавить место: название и, по желанию, точку «где я сейчас».", en: "The globe icon in a new post adds a place: a name and, optionally, a “where I am now” pin.", hy: "Նոր գրառման գլոբուսի պատկերակը՝ ավելացնել վայր․ անվանում և, ցանկության դեպքում, «որտեղ եմ հիմա» կետ։", ko: "새 게시물의 지구본 아이콘으로 장소를 추가해요: 이름과, 원하면 ‘지금 내 위치’ 핀도요.", ja: "新しい投稿の地球アイコンで場所を追加できます：名前と、必要なら「現在地」のピン。"),
                GuideText(ru: "Нажмите на добавленное фото, коснитесь человека и выберите друга — так он будет отмечен.", en: "Tap an added photo, touch a person and choose a friend to tag them.", hy: "Սեղմեք ավելացված լուսանկարին, հպեք մարդուն և ընտրեք ընկեր՝ նրան նշելու համար։", ko: "추가한 사진을 누르고 사람을 탭한 뒤 친구를 고르면 태그돼요.", ja: "追加した写真をタップし、人物に触れて友達を選ぶとタグ付けできます。"),
                GuideText(ru: "Записи, где отметили вас, — в профиле, «Отметки на фото».", en: "Posts where you’re tagged are in your profile under “Photo tags”.", hy: "Գրառումները, որտեղ ձեզ նշել են, պրոֆիլում են՝ «Նշումներ լուսանկարներում»։", ko: "내가 태그된 게시물은 프로필의 ‘사진 태그’에 있어요.", ja: "あなたがタグ付けされた投稿は、プロフィールの「写真のタグ」にあります。"),
            ],
            tip: GuideText(ru: "Отмечать можно только друзей.", en: "You can only tag friends.", hy: "Կարելի է նշել միայն ընկերներին։", ko: "친구만 태그할 수 있어요.", ja: "タグ付けできるのは友達だけです。"), action: .feed
        ))
        topics.append(GuideTopic(
            id: "pins", title: GuideText(ru: "Закладки и витрина профиля", en: "Saved posts and profile showcase", hy: "Էջանիշներ և պրոֆիլի ցուցափեղկ", ko: "저장한 게시물과 프로필 쇼케이스", ja: "保存した投稿とプロフィールのショーケース"),
            steps: [
                GuideText(ru: "Закладка сохраняет запись в «Сохранённое» в профиле.", en: "Bookmark a post to keep it in “Saved” on your profile.", hy: "Էջանիշը պահպանում է գրառումը պրոֆիլի «Պահպանված» բաժնում։", ko: "북마크하면 게시물이 프로필의 ‘저장됨’에 보관돼요.", ja: "ブックマークすると、投稿がプロフィールの「保存済み」に保存されます。"),
                GuideText(ru: "«⋯» на своей записи — «Закрепить в профиле»: до трёх записей встают на витрину.", en: "“⋯” on your own post → “Pin to profile”: up to three posts go on your showcase.", hy: "«⋯» ձեր գրառման վրա → «Ամրացնել պրոֆիլում»․ մինչև երեք գրառում կհայտնվի ցուցափեղկին։", ko: "내 게시물의 ‘⋯’ → ‘프로필에 고정’: 최대 3개의 게시물이 쇼케이스에 올라가요.", ja: "自分の投稿の「⋯」→「プロフィールに固定」：最大3件の投稿がショーケースに並びます。"),
            ],
            tip: nil, action: .saved
        ))
        topics.append(GuideTopic(
            id: "memory", title: GuideText(ru: "«В этот день»", en: "“On this day”", hy: "«Այս օրը»", ko: "‘이날의 추억’", ja: "「この日の思い出」"),
            steps: [
                GuideText(ru: "В Ленте появляется ваша запись год, месяц или неделю назад.", en: "The Feed shows your post from a year, a month or a week ago.", hy: "Լրահոսում հայտնվում է ձեր գրառումը մեկ տարի, ամիս կամ շաբաթ առաջ։", ko: "피드에 1년, 1개월, 1주 전의 내 게시물이 나타나요.", ja: "フィードに、1年前・1か月前・1週間前のあなたの投稿が表示されます。"),
            ],
            tip: nil, action: nil
        ))
        return GuideChapter(id: "feed", emoji: "📰",
                            title: GuideText(ru: "Лента и записи", en: "Feed and posts", hy: "Լրահոս և գրառումներ", ko: "피드와 게시물", ja: "フィードと投稿"),
                            lead: GuideText(ru: "Публикации, чек-ины, опросы, комментарии", en: "Posts, check-ins, polls, comments", hy: "Հրապարակումներ, չեք-իններ, հարցումներ, մեկնաբանություններ", ko: "게시물, 체크인, 투표, 댓글", ja: "投稿、チェックイン、アンケート、コメント"),
                            topics: topics)
    }

    private static func chapter2() -> GuideChapter {
        var topics: [GuideTopic] = []
        topics.append(GuideTopic(
            id: "view", title: GuideText(ru: "Смотреть истории", en: "Watching stories", hy: "Դիտել պատմությունները", ko: "스토리 보기", ja: "ストーリーを見る"),
            steps: [
                GuideText(ru: "Вверху «Историй» — кружки друзей. Цветное кольцо — есть новые, серое — всё просмотрено, зелёное — история «для близких».", en: "At the top of Stories are friends’ circles. A colored ring means new stories, grey — all seen, green — a close-friends story.", hy: "«Պատմություններ»-ի վերևում ընկերների շրջանակներն են։ Գունավոր օղակ՝ նորեր կան, մոխրագույն՝ բոլորը դիտված են, կանաչ՝ «մտերիմների համար» պատմություն։", ko: "스토리 위쪽에 친구들의 동그라미가 있어요. 컬러 테두리는 새 스토리, 회색은 모두 봄, 초록색은 친한 친구 스토리예요.", ja: "ストーリーの上部に友達のアイコンが並びます。カラーの枠は新着あり、グレーはすべて既読、緑は親しい友達向けのストーリーです。"),
                GuideText(ru: "Касание справа — дальше, слева — назад, удержание — пауза. Истории идут по кругу от друга к другу.", en: "Tap the right side to go forward, the left to go back, hold to pause. Stories run from one friend to the next.", hy: "Հպեք աջ կողմին՝ առաջ, ձախին՝ հետ, պահեք՝ դադար։ Պատմությունները հերթով անցնում են ընկերից ընկեր։", ko: "오른쪽을 탭하면 다음, 왼쪽은 이전, 길게 누르면 일시정지예요. 스토리는 친구에서 친구로 이어서 재생돼요.", ja: "右側をタップで次へ、左側で前へ、長押しで一時停止です。ストーリーは友達から友達へ続けて再生されます。"),
                GuideText(ru: "Внизу — ответ: он придёт автору в переписку вместе с самой историей. Сердечко — тоже ответ.", en: "Reply at the bottom: it goes to the author’s chat together with the story. The heart is a reply too.", hy: "Ներքևում՝ պատասխան․ այն կգնա հեղինակի զրույցին՝ պատմության հետ միասին։ Սրտիկը նույնպես պատասխան է։", ko: "아래에서 답장할 수 있어요. 답장은 스토리와 함께 작성자의 채팅으로 가요. 하트도 답장이에요.", ja: "下から返信できます。返信はストーリーと一緒に投稿者のチャットに届きます。ハートも返信になります。"),
            ],
            tip: nil, action: .stories
        ))
        topics.append(GuideTopic(
            id: "new", title: GuideText(ru: "Новая история", en: "A new story", hy: "Նոր պատմություն", ko: "새 스토리", ja: "新しいストーリー"),
            steps: [
                GuideText(ru: "Нажмите на свой кружок с «+»: фото или видео, или просто текст на цветном фоне.", en: "Tap your own circle with “+”: a photo or video, or just text on a colored background.", hy: "Սեղմեք ձեր «+»-ով շրջանակին՝ լուսանկար կամ տեսանյութ, կամ պարզապես տեքստ գունավոր ֆոնի վրա։", ko: "‘+’가 있는 내 동그라미를 누르세요: 사진이나 영상, 또는 컬러 배경 위 텍스트만 올릴 수도 있어요.", ja: "「+」の付いた自分のアイコンをタップ：写真や動画、またはカラー背景にテキストだけでもOKです。"),
                GuideText(ru: "Выберите, кому: «Все друзья» или «Близкие друзья».", en: "Choose who sees it: “All friends” or “Close friends”.", hy: "Ընտրեք՝ ում համար․ «Բոլոր ընկերները» կամ «Մտերիմ ընկերներ»։", ko: "공개 대상을 고르세요: ‘모든 친구’ 또는 ‘친한 친구’.", ja: "公開範囲を選んでください：「すべての友達」または「親しい友達」。"),
                GuideText(ru: "История видна сутки, потом остаётся только у вас — в архиве.", en: "A story is visible for a day, then stays only with you, in the archive.", hy: "Պատմությունը տեսանելի է մեկ օր, հետո մնում է միայն ձեզ մոտ՝ արխիվում։", ko: "스토리는 하루 동안 보이고, 그 후에는 보관함에서 나만 볼 수 있어요.", ja: "ストーリーは24時間表示され、その後はアーカイブであなただけが見られます。"),
            ],
            tip: nil, action: .stories
        ))
        topics.append(GuideTopic(
            id: "viewers", title: GuideText(ru: "Кто посмотрел", en: "Who viewed", hy: "Ով է դիտել", ko: "본 사람", ja: "閲覧した人"),
            steps: [
                GuideText(ru: "Откройте свою историю и нажмите «Просмотры» внизу — там все, кто её видел, и кто поставил сердечко.", en: "Open your story and tap “Views” at the bottom — everyone who saw it, and who sent a heart.", hy: "Բացեք ձեր պատմությունը և սեղմեք ներքևի «Դիտումներ»-ին՝ բոլորը, ով տեսել է, և ով սրտիկ է ուղարկել։", ko: "내 스토리를 열고 아래 ‘조회’를 누르면 본 사람과 하트를 보낸 사람이 모두 보여요.", ja: "自分のストーリーを開いて下の「閲覧」をタップすると、見た人とハートを送った人がすべて表示されます。"),
                GuideText(ru: "В меню «⋯» своей истории — «Удалить историю» и «В «Актуальное»».", en: "Your story’s “⋯” menu has “Delete story” and “Add to highlights”.", hy: "Ձեր պատմության «⋯» ընտրացանկում՝ «Ջնջել պատմությունը» և «Ավելացնել ընտրվածին»։", ko: "내 스토리의 ‘⋯’ 메뉴에 ‘스토리 삭제’와 ‘하이라이트에 추가’가 있어요.", ja: "自分のストーリーの「⋯」メニューに「ストーリーを削除」と「ハイライトに追加」があります。"),
            ],
            tip: nil, action: .stories
        ))
        topics.append(GuideTopic(
            id: "highlights", title: GuideText(ru: "«Актуальное»", en: "Highlights", hy: "Ընտրված", ko: "하이라이트", ja: "ハイライト"),
            steps: [
                GuideText(ru: "Подборки историй в профиле — они не исчезают через сутки.", en: "Story collections on your profile — they don’t disappear after a day.", hy: "Պատմությունների հավաքածուներ պրոֆիլում՝ մեկ օր անց չեն անհետանում։", ko: "프로필에 모아 두는 스토리 묶음이에요. 하루가 지나도 사라지지 않아요.", ja: "プロフィールに置くストーリーのまとめです。24時間たっても消えません。"),
                GuideText(ru: "Профиль → «Новая подборка»: дайте название и выберите истории из архива. Долгое нажатие на подборку — изменить или удалить.", en: "Profile → “New collection”: give it a name and pick stories from the archive. Long-press a collection to edit or delete it.", hy: "Պրոֆիլ → «Նոր հավաքածու»՝ անվանեք և ընտրեք պատմություններ արխիվից։ Երկար սեղմեք հավաքածուին՝ խմբագրելու կամ ջնջելու համար։", ko: "프로필 → ‘새 컬렉션’: 이름을 정하고 보관함에서 스토리를 고르세요. 컬렉션을 길게 누르면 편집하거나 삭제할 수 있어요.", ja: "プロフィール →「新しいコレクション」：名前を付けて、アーカイブからストーリーを選びます。コレクションを長押しすると編集・削除できます。"),
            ],
            tip: GuideText(ru: "«Актуальное» видят те же, кто видит ваши истории, — друзья.", en: "Highlights are seen by the same people who see your stories — your friends.", hy: "Ընտրվածը տեսնում են նույն մարդիկ, ովքեր տեսնում են ձեր պատմությունները՝ ընկերները։", ko: "하이라이트는 내 스토리를 볼 수 있는 사람, 즉 친구들이 볼 수 있어요.", ja: "ハイライトを見られるのは、ストーリーを見られる人と同じく友達です。"), action: .profile
        ))
        topics.append(GuideTopic(
            id: "close-friends", title: GuideText(ru: "Близкие друзья", en: "Close friends", hy: "Մտերիմ ընկերներ", ko: "친한 친구", ja: "親しい友達"),
            steps: [
                GuideText(ru: "В новой истории выберите «Близкие друзья» → «Изменить список» и отметьте людей.", en: "In a new story choose “Close friends” → “Edit list” and pick people.", hy: "Նոր պատմության մեջ ընտրեք «Մտերիմ ընկերներ» → «Խմբագրել ցանկը» և նշեք մարդկանց։", ko: "새 스토리에서 ‘친한 친구’ → ‘목록 편집’을 누르고 사람을 고르세요.", ja: "新しいストーリーで「親しい友達」→「リストを編集」を選び、人を選んでください。"),
                GuideText(ru: "Истории «для близких» видят только они; у них кольцо зелёное.", en: "Close-friends stories are seen only by them; they get a green ring.", hy: "«Մտերիմների համար» պատմությունները տեսնում են միայն նրանք․ օղակը կանաչ է։", ko: "친한 친구 스토리는 그 사람들만 볼 수 있고, 테두리가 초록색으로 보여요.", ja: "親しい友達向けのストーリーはその人たちだけが見られ、枠が緑色になります。"),
            ],
            tip: GuideText(ru: "Никто не узнает, в списке он или нет.", en: "Nobody is told whether they’re on the list.", hy: "Ոչ ոք չի իմանա՝ ցանկում է, թե ոչ։", ko: "목록에 들어 있는지 여부는 누구에게도 알려지지 않아요.", ja: "リストに入っているかどうかは、誰にも知らされません。"), action: .stories
        ))
        topics.append(GuideTopic(
            id: "live", title: GuideText(ru: "Прямой эфир", en: "Live stream", hy: "Ուղիղ եթեր", ko: "라이브 방송", ja: "ライブ配信"),
            steps: [
                GuideText(ru: "«Истории» → «Эфир»: назовите эфир, выберите, кто видит, и нажмите «Начать».", en: "Stories → “Live”: name the stream, choose who can see it and tap “Start”.", hy: "«Պատմություններ» → «Եթեր»՝ անվանեք եթերը, ընտրեք, ով է տեսնում, և սեղմեք «Սկսել»։", ko: "스토리 → ‘라이브’: 방송 제목을 정하고 공개 대상을 고른 뒤 ‘시작’을 누르세요.", ja: "ストーリー →「ライブ」：タイトルを付けて公開範囲を選び、「開始」をタップします。"),
                GuideText(ru: "Друзья получат уведомление. Зрители пишут в чат эфира и шлют сердечки.", en: "Friends are notified. Viewers write in the live chat and send hearts.", hy: "Ընկերները ծանուցում կստանան։ Դիտողները գրում են եթերի զրուցարանում և սրտիկներ ուղարկում։", ko: "친구들에게 알림이 가요. 시청자는 라이브 채팅에 글을 쓰고 하트를 보낼 수 있어요.", ja: "友達に通知が届きます。視聴者はライブチャットにコメントしたり、ハートを送ったりできます。"),
                GuideText(ru: "Эфиры друзей — кружками с меткой «В ЭФИРЕ» над историями.", en: "Friends’ streams appear as circles marked LIVE above the stories.", hy: "Ընկերների եթերները՝ «ԵԹԵՐ» նշումով շրջանակներ պատմությունների վերևում։", ko: "친구의 라이브는 스토리 위에 ‘라이브’ 표시가 붙은 동그라미로 보여요.", ja: "友達のライブは、ストーリーの上に「ライブ」マーク付きのアイコンで表示されます。"),
            ],
            tip: GuideText(ru: "Эфир не сохраняется: он есть, пока идёт. Пока сервера нет, видео видит только ведущий — это демо.", en: "Streams aren’t saved — they exist only while live. Until the server is ready, only the host sees the video — it’s a demo.", hy: "Եթերը չի պահպանվում՝ այն կա, քանի դեռ ընթանում է։ Քանի դեռ սերվեր չկա, տեսանյութը տեսնում է միայն վարողը — սա դեմո է։", ko: "라이브는 저장되지 않고 방송 중에만 볼 수 있어요. 서버가 준비되기 전까지는 방송하는 사람만 영상을 볼 수 있어요. 데모 기능이에요.", ja: "ライブは保存されず、配信中だけ見られます。サーバーの準備ができるまでは、配信者にしか映像が見えません（デモ版です）。"), action: .stories
        ))
        topics.append(GuideTopic(
            id: "friends-posts", title: GuideText(ru: "Записи друзей", en: "Friends’ posts", hy: "Ընկերների գրառումները", ko: "친구들의 게시물", ja: "友達の投稿"),
            steps: [
                GuideText(ru: "Ниже историй — записи только друзей, без чужих людей. Кнопки с именами оставляют одного человека.", en: "Below the stories are posts from friends only. Name chips filter to one person.", hy: "Պատմություններից ներքև՝ միայն ընկերների գրառումները։ Անուններով կոճակները թողնում են մեկ մարդու։", ko: "스토리 아래에는 친구들의 게시물만 보여요. 이름 버튼을 누르면 한 사람의 게시물만 볼 수 있어요.", ja: "ストーリーの下には友達の投稿だけが表示されます。名前のボタンで1人に絞り込めます。"),
            ],
            tip: nil, action: .stories
        ))
        return GuideChapter(id: "stories", emoji: "🌙",
                            title: GuideText(ru: "Истории", en: "Stories", hy: "Պատմություններ", ko: "스토리", ja: "ストーリー"),
                            lead: GuideText(ru: "Истории на сутки, «Актуальное», близкие друзья и эфиры", en: "Stories for a day, highlights, close friends and live streams", hy: "Պատմություններ մեկ օրով, ընտրված, մտերիմ ընկերներ և եթերներ", ko: "하루 동안 보이는 스토리, 하이라이트, 친한 친구, 라이브", ja: "24時間のストーリー、ハイライト、親しい友達、ライブ"),
                            topics: topics)
    }

    private static func chapter3() -> GuideChapter {
        var topics: [GuideTopic] = []
        topics.append(GuideTopic(
            id: "watch", title: GuideText(ru: "Смотреть", en: "Watching", hy: "Դիտել", ko: "보기", ja: "見る"),
            steps: [
                GuideText(ru: "Листайте вверх и вниз — ролики во весь экран.", en: "Swipe up and down through full-screen videos.", hy: "Թերթեք վեր և վար՝ տեսահոլովակներն ամբողջ էկրանով են։", ko: "위아래로 넘기며 전체 화면 영상을 보세요.", ja: "上下にスワイプして、全画面の動画を見られます。"),
                GuideText(ru: "Нажатие — пауза, двойное нажатие — «нравится».", en: "Tap to pause, double-tap to like.", hy: "Հպում՝ դադար, կրկնակի հպում՝ «հավանել»։", ko: "탭하면 일시정지, 두 번 탭하면 좋아요.", ja: "タップで一時停止、ダブルタップでいいね。"),
                GuideText(ru: "Справа — «нравится», комментарии, «Поделиться» и «Сохранить».", en: "On the right: like, comments, “Share” and “Save”.", hy: "Աջ կողմում՝ «հավանել», մեկնաբանություններ, «Կիսվել» և «Պահպանել»։", ko: "오른쪽에 좋아요, 댓글, ‘공유’, ‘저장’이 있어요.", ja: "右側に、いいね、コメント、「共有」「保存」があります。"),
            ],
            tip: nil, action: .prism
        ))
        topics.append(GuideTopic(
            id: "shoot", title: GuideText(ru: "Снять свой ролик", en: "Shooting your own", hy: "Նկարահանել ձեր տեսահոլովակը", ko: "내 영상 촬영", ja: "動画を撮る"),
            steps: [
                GuideText(ru: "Нажмите «+» вверху справа.", en: "Tap “+” in the top right.", hy: "Սեղմեք «+» վերևում՝ աջ կողմում։", ko: "오른쪽 위의 ‘+’를 누르세요.", ja: "右上の「+」をタップします。"),
                GuideText(ru: "Камера: передняя или задняя, вспышка, таймер 3 или 10 секунд, длина 15, 30 или 60 секунд.", en: "Camera: front or back, flash, a 3 or 10 second timer, 15, 30 or 60 seconds long.", hy: "Տեսախցիկ՝ առջևի կամ հետևի, լուսաթարթիչ, ժամաչափ 3 կամ 10 վայրկյան, տևողություն 15, 30 կամ 60 վայրկյան։", ko: "카메라: 전면 또는 후면, 플래시, 3초 또는 10초 타이머, 길이 15초·30초·60초.", ja: "カメラ：前面/背面、フラッシュ、3秒または10秒のタイマー、長さは15秒・30秒・60秒。"),
                GuideText(ru: "Запись можно ставить на паузу и продолжать.", en: "You can pause recording and carry on.", hy: "Տեսագրումը կարող եք դադարեցնել և շարունակել։", ko: "녹화를 일시정지했다가 이어서 찍을 수 있어요.", ja: "録画は一時停止して、続きから撮れます。"),
                GuideText(ru: "Или возьмите видео из галереи.", en: "Or pick a video from your gallery.", hy: "Կամ վերցրեք տեսանյութ պատկերասրահից։", ko: "또는 갤러리에서 영상을 고르세요.", ja: "またはギャラリーから動画を選べます。"),
            ],
            tip: GuideText(ru: "Выберите музыку до съёмки — она будет звучать во время записи и сразу встанет в редактор.", en: "Choose music before shooting — it plays while you record and is already in the editor.", hy: "Ընտրեք երաժշտությունը մինչև նկարահանումը․ այն կհնչի տեսագրման ընթացքում և անմիջապես կհայտնվի խմբագրիչում։", ko: "촬영 전에 음악을 고르세요. 녹화하는 동안 재생되고 편집기에도 바로 들어가요.", ja: "撮影前に音楽を選んでください。録画中に流れ、エディターにもそのまま入ります。"), action: .newPrism
        ))
        topics.append(GuideTopic(
            id: "edit", title: GuideText(ru: "Редактор", en: "The editor", hy: "Խմբագրիչ", ko: "편집기", ja: "エディター"),
            steps: [
                GuideText(ru: "Обрезка до минуты и скорость от 0.5× до 3×.", en: "Trim to a minute and set speed from 0.5× to 3×.", hy: "Կտրում մինչև մեկ րոպե և արագություն 0.5×-ից 3×։", ko: "최대 1분까지 자르고, 속도는 0.5×~3×로 조절할 수 있어요.", ja: "最大1分にトリミングでき、速度は0.5×〜3×で調整できます。"),
                GuideText(ru: "Кадр 9:16, 4:5, 1:1 или оригинал; поворот и отражение.", en: "Frame 9:16, 4:5, 1:1 or original; rotate and flip.", hy: "Կադր 9:16, 4:5, 1:1 կամ բնօրինակ, պտտում և հայելային արտացոլում։", ko: "화면 비율 9:16, 4:5, 1:1 또는 원본; 회전과 반전.", ja: "画面比率は9:16、4:5、1:1、またはオリジナル。回転と反転も。"),
                GuideText(ru: "12 фильтров и коррекция: яркость, контраст, насыщенность, тепло.", en: "12 filters and adjustments: brightness, contrast, saturation, warmth.", hy: "12 ֆիլտր և ուղղում՝ պայծառություն, կոնտրաստ, հագեցվածություն, ջերմություն։", ko: "필터 12종과 보정: 밝기, 대비, 채도, 색온도.", ja: "12種類のフィルターと補正：明るさ、コントラスト、彩度、暖かさ。"),
                GuideText(ru: "Текст с цветом, фоном или свечением — двигайте его пальцем.", en: "Text with colour, a background or a glow — drag it with your finger.", hy: "Տեքստ՝ գույնով, ֆոնով կամ լուսարձակումով․ տեղաշարժեք այն մատով։", ko: "색상, 배경, 글로우 효과가 있는 텍스트 — 손가락으로 움직여 보세요.", ja: "色・背景・グロー付きのテキスト — 指でドラッグして動かせます。"),
                GuideText(ru: "Стикеры, музыка с выбором начала, громкость видео и музыки, обложка.", en: "Stickers, music with a chosen start point, video and music volume, a cover.", hy: "Ստիկերներ, երաժշտություն՝ սկզբնակետի ընտրությամբ, տեսանյութի և երաժշտության ձայնի ուժգնություն, շապիկ։", ko: "스티커, 시작 지점을 고를 수 있는 음악, 영상·음악 볼륨, 커버.", ja: "ステッカー、開始位置を選べる音楽、動画と音楽の音量、カバー。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "publish", title: GuideText(ru: "Публикация", en: "Publishing", hy: "Հրապարակում", ko: "게시하기", ja: "投稿"),
            steps: [
                GuideText(ru: "Добавьте подпись и опубликуйте — ролик соберётся в обычный видеофайл.", en: "Add a caption and publish — the video is rendered into a regular video file.", hy: "Ավելացրեք նկարագրություն և հրապարակեք․ տեսահոլովակը կհավաքվի սովորական տեսաֆայլի։", ko: "설명을 쓰고 게시하세요. 영상은 일반 동영상 파일로 만들어져요.", ja: "キャプションを書いて投稿すると、通常の動画ファイルとして書き出されます。"),
                GuideText(ru: "Свой ролик можно удалить — корзина справа.", en: "Delete your own video with the bin on the right.", hy: "Ձեր տեսահոլովակը կարող եք ջնջել՝ աջ կողմի աղբարկղով։", ko: "내 영상은 오른쪽 휴지통으로 삭제할 수 있어요.", ja: "自分の動画は右側のゴミ箱で削除できます。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "library", title: GuideText(ru: "Медиатека: музыка для роликов", en: "Library: music for videos", hy: "Մեդիադարան՝ երաժշտություն տեսահոլովակների համար", ko: "미디어 보관함: 영상용 음악", ja: "ライブラリ：動画用の音楽"),
            steps: [
                GuideText(ru: "Вкладка «Медиатека» рядом с «PRISM».", en: "The “Library” tab next to “PRISM”.", hy: "«Մեդիադարան» ներդիրը «PRISM»-ի կողքին է։", ko: "‘PRISM’ 옆의 ‘미디어 보관함’ 탭이에요.", ja: "「PRISM」の隣にある「ライブラリ」タブです。"),
                GuideText(ru: "Открытая музыка с лицензиями Creative Commons: поиск, жанры, прослушивание.", en: "Open music under Creative Commons licences: search, genres, listening.", hy: "Բաց երաժշտություն Creative Commons լիցենզիաներով՝ որոնում, ժանրեր, ունկնդրում։", ko: "크리에이티브 커먼즈 라이선스의 무료 음악: 검색, 장르, 듣기.", ja: "クリエイティブ・コモンズ・ライセンスのフリー音楽：検索、ジャンル、試聴。"),
                GuideText(ru: "Понравившееся сохраняйте в «Мою музыку», если площадка разрешает скачивание.", en: "Save tracks you like to “My music” where the source allows downloads.", hy: "Հավանածը պահպանեք «Իմ երաժշտությունը» բաժնում, եթե հարթակը թույլ է տալիս ներբեռնում։", ko: "마음에 드는 곡은 출처에서 다운로드를 허용하면 ‘내 음악’에 저장할 수 있어요.", ja: "気に入った曲は、配信元がダウンロードを許可していれば「マイミュージック」に保存できます。"),
            ],
            tip: GuideText(ru: "Автор и лицензия трека сами попадают в подпись ролика.", en: "The track’s author and licence are added to your caption automatically.", hy: "Թրեքի հեղինակն ու լիցենզիան ինքնաբերաբար ավելանում են տեսահոլովակի նկարագրությանը։", ko: "곡의 아티스트와 라이선스는 영상 설명에 자동으로 들어가요.", ja: "曲のアーティストとライセンスは、動画のキャプションに自動で追加されます。"), action: nil
        ))
        return GuideChapter(id: "prism", emoji: "💎",
                            title: GuideText(ru: "PRISM", en: "PRISM", hy: "PRISM", ko: "PRISM", ja: "PRISM"),
                            lead: GuideText(ru: "Короткие ролики: смотреть, снимать, монтировать", en: "Short videos: watch, shoot, edit", hy: "Կարճ տեսահոլովակներ՝ դիտել, նկարահանել, մոնտաժել", ko: "짧은 영상: 보기, 촬영, 편집", ja: "短い動画：見る、撮る、編集する"),
                            topics: topics)
    }

    private static func chapter4() -> GuideChapter {
        var topics: [GuideTopic] = []
        topics.append(GuideTopic(
            id: "list", title: GuideText(ru: "Список переписок", en: "The chat list", hy: "Զրույցների ցանկ", ko: "채팅 목록", ja: "チャット一覧"),
            steps: [
                GuideText(ru: "Сверху — поиск, у переписок — счётчик непрочитанных.", en: "Search at the top; unread counts on each chat.", hy: "Վերևում՝ որոնում, զրույցների մոտ՝ չկարդացածների հաշվիչ։", ko: "위쪽에 검색이 있고, 각 채팅에 읽지 않은 메시지 수가 표시돼요.", ja: "上部に検索があり、各チャットに未読数が表示されます。"),
                GuideText(ru: "Долгое нажатие на переписку — закрепить вверху, без звука, отметить прочитанной, заблокировать, очистить или удалить.", en: "Long-press a chat to pin it, mute it, mark it read, block, clear or delete it.", hy: "Երկար սեղմեք զրույցի վրա՝ ամրացնելու վերևում, անձայն դարձնելու, կարդացած նշելու, արգելափակելու, մաքրելու կամ ջնջելու համար։", ko: "채팅을 길게 누르면 상단 고정, 알림 끄기, 읽음 표시, 차단, 대화 비우기, 삭제를 할 수 있어요.", ja: "チャットを長押しすると、ピン留め、ミュート、既読にする、ブロック、履歴の消去、削除ができます。"),
            ],
            tip: nil, action: .chats
        ))
        topics.append(GuideTopic(
            id: "personal", title: GuideText(ru: "«Личное»", en: "Personal", hy: "«Անձնական»", ko: "‘나에게’", ja: "「自分用」"),
            steps: [
                GuideText(ru: "«Личное» — переписка с самим собой: заметки, ссылки, фото и файлы, которые нужно не потерять.", en: "Personal is a chat with yourself: notes, links, photos and files you don’t want to lose.", hy: "«Անձնական»-ը զրույց է ինքներդ ձեզ հետ՝ նշումներ, հղումներ, լուսանկարներ և ֆայլեր, որոնք չեք ուզում կորցնել։", ko: "‘나에게’는 나와의 채팅이에요. 잃어버리면 안 되는 메모, 링크, 사진, 파일을 보관하세요.", ja: "「自分用」は自分とのチャットです。なくしたくないメモ、リンク、写真、ファイルを保存できます。"),
                GuideText(ru: "Сообщение — долгое нажатие → «В Личное». Запись, историю или PRISM — стрелка «Отправить» → «Личное»: сохранится целиком, с текстом, фото, видео, чек-ином и опросом. Так же целиком они уходят и в любую переписку.", en: "A message — long-press → “Save to Personal”. A post, story or PRISM — the “Send” arrow → “Personal”: it’s saved whole, with text, photos, videos, check-in and poll. They go whole to any chat the same way.", hy: "Հաղորդագրություն՝ երկար սեղմում → «Պահել «Անձնական»-ում»։ Գրառում, պատմություն կամ PRISM՝ «Ուղարկել» սլաք → «Անձնական»․ կպահվի ամբողջությամբ՝ տեքստով, լուսանկարներով, տեսանյութերով, չեք-ինով և հարցումով։ Նույն կերպ ամբողջությամբ դրանք գնում են ցանկացած զրույց։", ko: "메시지는 길게 누르기 → ‘나에게 저장’. 게시물, 스토리, PRISM은 ‘보내기’ 화살표 → ‘나에게’: 글, 사진, 영상, 체크인, 투표까지 통째로 저장돼요. 다른 채팅으로 보낼 때도 똑같이 통째로 전달돼요.", ja: "メッセージは長押し →「自分用に保存」。投稿、ストーリー、PRISMは「送信」の矢印 →「自分用」：テキスト、写真、動画、チェックイン、アンケートまで丸ごと保存されます。ほかのチャットに送るときも同じく丸ごと届きます。"),
                GuideText(ru: "С сервером «Личное» одно на всех ваших телефонах. Удалить его нельзя — только очистить.", en: "With the server, Personal is the same on all your phones. It can’t be deleted — only cleared.", hy: "Սերվերի հետ «Անձնական»-ը նույնն է ձեր բոլոր հեռախոսներում։ Այն ջնջել հնարավոր չէ, միայն մաքրել։", ko: "서버를 사용하면 ‘나에게’는 내 모든 휴대폰에서 같아요. 삭제할 수는 없고, 비우기만 할 수 있어요.", ja: "サーバーを使うと、「自分用」はあなたのすべてのスマホで同じ内容になります。削除はできず、消去のみ可能です。"),
            ],
            tip: nil, action: .chats
        ))
        topics.append(GuideTopic(
            id: "groups", title: GuideText(ru: "Групповые чаты", en: "Group chats", hy: "Խմբային զրույցներ", ko: "그룹 채팅", ja: "グループチャット"),
            steps: [
                GuideText(ru: "«Чаты» → значок группы вверху: название и друзья — и группа готова.", en: "Chats → the group icon at the top: give it a name, pick friends — done.", hy: "«Զրույցներ» → վերևի խմբի պատկերակը․ անուն և ընկերներ — խումբը պատրաստ է։", ko: "채팅 → 위쪽의 그룹 아이콘: 이름을 정하고 친구를 고르면 그룹 완성이에요.", ja: "チャット → 上部のグループアイコン：名前を付けて友達を選べば、グループの完成です。"),
                GuideText(ru: "Нажмите на название в шапке: участники, «Добавить участников», «Выйти из группы». Админы меняют название и состав, создатель назначает админов.", en: "Tap the name in the header: members, “Add members”, “Leave group”. Admins rename and manage members; the creator appoints admins.", hy: "Սեղմեք վերնագրի անվանը՝ մասնակիցներ, «Ավելացնել մասնակիցներ», «Դուրս գալ խմբից»։ Ադմինները փոխում են անունն ու կազմը, ստեղծողը նշանակում է ադմիններ։", ko: "상단의 이름을 누르면 멤버, ‘멤버 추가’, ‘그룹 나가기’가 있어요. 관리자는 이름과 멤버를 바꿀 수 있고, 만든 사람은 관리자를 지정할 수 있어요.", ja: "ヘッダーの名前をタップ：メンバー、「メンバーを追加」「グループを退出」。管理者は名前やメンバーを変更でき、作成者は管理者を任命できます。"),
                GuideText(ru: "✓ — сообщение на сервере, ✓✓ — прочитали. В группе долгое нажатие на своё — «Прочитали: N».", en: "✓ — on the server, ✓✓ — read. In a group, long-press your message to see “Read by: N”.", hy: "✓ — սերվերում է, ✓✓ — կարդացել են։ Խմբում երկար սեղմեք ձեր հաղորդագրությանը՝ «Կարդացել են՝ N»։", ko: "✓ — 서버에 전송됨, ✓✓ — 읽음. 그룹에서는 내 메시지를 길게 누르면 ‘읽은 사람: N’을 볼 수 있어요.", ja: "✓ — サーバーに送信済み、✓✓ — 既読。グループでは自分のメッセージを長押しすると「既読: N」が見られます。"),
            ],
            tip: nil, action: .chats
        ))
        topics.append(GuideTopic(
            id: "requests", title: GuideText(ru: "Запросы на переписку", en: "Message requests", hy: "Գրելու հարցումներ", ko: "메시지 요청", ja: "メッセージリクエスト"),
            steps: [
                GuideText(ru: "Если пишет не друг — сообщение попадёт в «Чаты» → «Запросы», без уведомления.", en: "If someone who isn't your friend writes, it lands in Chats → “Requests”, with no notification.", hy: "Եթե գրում է ոչ ընկերը, հաղորդագրությունը կհայտնվի «Զրույցներ» → «Հարցումներ»՝ առանց ծանուցման։", ko: "친구가 아닌 사람이 메시지를 보내면 채팅 → ‘요청’으로 들어가고, 알림은 오지 않아요.", ja: "友達ではない人からのメッセージは、チャット →「リクエスト」に届き、通知は来ません。"),
                GuideText(ru: "Откройте запрос: «Принять», «Удалить» или «Заблокировать». Пока не приняли, человек не видит, что вы прочитали.", en: "Open a request: “Accept”, “Delete” or “Block”. Until you accept, they can't see you've read it.", hy: "Բացեք հարցումը՝ «Ընդունել», «Ջնջել» կամ «Արգելափակել»։ Մինչև չընդունեք, մարդը չի տեսնի, որ կարդացել եք։", ko: "요청을 열어 ‘수락’, ‘삭제’, ‘차단’ 중에서 고르세요. 수락하기 전에는 상대가 읽음 여부를 알 수 없어요.", ja: "リクエストを開いて「承認」「削除」「ブロック」から選びます。承認するまで、相手には既読かどうかがわかりません。"),
            ],
            tip: GuideText(ru: "Кто вообще может вам писать — в «Приватности».", en: "Who can message you at all is set in Privacy.", hy: "Ով ընդհանրապես կարող է ձեզ գրել՝ «Գաղտնիություն»-ում։", ko: "누가 나에게 메시지를 보낼 수 있는지는 ‘개인정보 보호’에서 정해요.", ja: "誰がメッセージを送れるかは「プライバシー」で設定します。"), action: .chats
        ))
        topics.append(GuideTopic(
            id: "attach", title: GuideText(ru: "Вложения", en: "Attachments", hy: "Կցորդներ", ko: "첨부 파일", ja: "添付ファイル"),
            steps: [
                GuideText(ru: "Скрепка — фото, видео, документы, свои стикеры, гифки, опрос и место на карте.", en: "The paperclip: photos, videos, documents, your stickers, GIFs, a poll and a location.", hy: "Ամրակ՝ լուսանկարներ, տեսանյութեր, փաստաթղթեր, ձեր ստիկերները, GIF-եր, հարցում և վայր քարտեզի վրա։", ko: "클립 아이콘: 사진, 영상, 문서, 내 스티커, GIF, 투표, 지도 위치.", ja: "クリップ：写真、動画、書類、自作ステッカー、GIF、アンケート、地図上の位置。"),
                GuideText(ru: "Место приходит маленькой картой; нажатие — карта на весь экран и «Открыть в Картах».", en: "A location arrives as a small map; tap it for a full map and “Open in Maps”.", hy: "Վայրը գալիս է փոքր քարտեզով․ սեղմելով՝ կբացվի քարտեզն ամբողջ էկրանով և «Բացել Քարտեզներում»։", ko: "위치는 작은 지도로 전송돼요. 누르면 전체 화면 지도와 ‘지도에서 열기’가 나와요.", ja: "位置情報は小さな地図で届きます。タップすると全画面の地図と「マップで開く」が表示されます。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "voice", title: GuideText(ru: "Голосовые", en: "Voice notes", hy: "Ձայնային հաղորդագրություններ", ko: "음성 메시지", ja: "ボイスメッセージ"),
            steps: [
                GuideText(ru: "Когда поле пустое, вместо кнопки отправки — микрофон.", en: "When the field is empty, the send button becomes a microphone.", hy: "Երբ դաշտը դատարկ է, ուղարկելու կոճակի փոխարեն խոսափող է։", ko: "입력란이 비어 있으면 보내기 버튼 대신 마이크가 보여요.", ja: "入力欄が空のときは、送信ボタンの代わりにマイクが表示されます。"),
                GuideText(ru: "Во время записи видно время и волну; можно удалить или отправить. До 5 минут.", en: "While recording you see the time and a waveform; delete or send. Up to 5 minutes.", hy: "Ձայնագրման ժամանակ երևում են ժամանակը և ալիքը․ կարող եք ջնջել կամ ուղարկել։ Մինչև 5 րոպե։", ko: "녹음 중에는 시간과 파형이 보이고, 삭제하거나 보낼 수 있어요. 최대 5분까지예요.", ja: "録音中は時間と波形が表示され、削除または送信できます。最長5分です。"),
                GuideText(ru: "Нажатие на волну в сообщении перематывает.", en: "Tap the waveform in a message to seek.", hy: "Հաղորդագրության ալիքին սեղմելով՝ կարող եք հետ կամ առաջ տալ։", ko: "메시지의 파형을 누르면 그 위치로 이동해요.", ja: "メッセージの波形をタップすると、その位置に移動します。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "message", title: GuideText(ru: "Действия с сообщением", en: "Message actions", hy: "Գործողություններ հաղորդագրության հետ", ko: "메시지 작업", ja: "メッセージの操作"),
            steps: [
                GuideText(ru: "Долгое нажатие на сообщение — ответить, переслать, закрепить, удалить у себя или у всех.", en: "Long-press a message to reply, forward, pin, or delete for you or for everyone.", hy: "Երկար սեղմեք հաղորդագրության վրա՝ պատասխանելու, փոխանցելու, ամրացնելու, ձեզ մոտ կամ բոլորի մոտ ջնջելու համար։", ko: "메시지를 길게 누르면 답장, 전달, 고정, 나에게서 삭제 또는 모두에게서 삭제를 할 수 있어요.", ja: "メッセージを長押しすると、返信、転送、ピン留め、自分だけ削除、全員から削除ができます。"),
                GuideText(ru: "Закреплённое видно полоской под шапкой.", en: "A pinned message shows as a strip under the header.", hy: "Ամրացվածը երևում է վերնագրի տակ՝ շերտով։", ko: "고정한 메시지는 상단 아래에 띠로 표시돼요.", ja: "ピン留めしたメッセージは、ヘッダーの下に帯で表示されます。"),
                GuideText(ru: "Нажатие на имя собеседника — его страница.", en: "Tap the other person’s name to open their page.", hy: "Զրուցակցի անվանը սեղմելով՝ կբացվի նրա էջը։", ko: "상대방 이름을 누르면 그 사람의 페이지가 열려요.", ja: "相手の名前をタップすると、その人のページが開きます。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "secret", title: GuideText(ru: "Шифрование и исчезающие сообщения", en: "Encryption and disappearing messages", hy: "Գաղտնագրում և անհետացող հաղորդագրություններ", ko: "암호화와 사라지는 메시지", ja: "暗号化と消えるメッセージ"),
            steps: [
                GuideText(ru: "«⋯» в переписке → «Сквозное шифрование»: сообщения читаете только вы двое.", en: "“⋯” in a chat → “End-to-end encryption”: only the two of you can read the messages.", hy: "Նամակագրության «⋯» → «Ծայրից ծայր գաղտնագրում»՝ հաղորդագրությունները կարդում եք միայն դուք երկուսով։", ko: "채팅의 ‘⋯’ → ‘종단간 암호화’: 두 사람만 메시지를 읽을 수 있어요.", ja: "チャットの「⋯」→「エンドツーエンド暗号化」：メッセージを読めるのはお二人だけです。"),
                GuideText(ru: "«Код безопасности» — 60 цифр. Сверьте с собеседником: совпали — переписку никто не перехватывает.", en: "The “Safety code” is 60 digits. Compare it with your friend: if it matches, no one is intercepting.", hy: "«Անվտանգության կոդը» 60 թվանշան է։ Համեմատեք զրուցակցի հետ՝ եթե համընկնում է, ոչ ոք չի որսում։", ko: "‘보안 코드’는 60자리 숫자예요. 상대와 비교해서 같으면 아무도 대화를 엿보고 있지 않아요.", ja: "「セキュリティコード」は60桁の数字です。相手と照らし合わせて一致すれば、誰にも傍受されていません。"),
                GuideText(ru: "«Исчезающие» — новые сообщения исчезнут у обоих через 5 минут, час, день или неделю.", en: "“Disappearing” — new messages vanish for both of you after 5 minutes, an hour, a day or a week.", hy: "«Անհետացող»՝ նոր հաղորդագրությունները կանհետանան երկուսի մոտ 5 րոպեից, ժամից, օրից կամ շաբաթից։", ko: "‘사라지는 메시지’ — 새 메시지가 5분, 1시간, 1일, 1주 뒤에 양쪽에서 사라져요.", ja: "「消えるメッセージ」— 新しいメッセージが5分、1時間、1日、1週間後に双方から消えます。"),
                GuideText(ru: "Фото, видео и файлы в секретной переписке шифруются на телефоне — сервер хранит только шифр.", en: "Photos, videos and files in a secret chat are encrypted on the phone — the server stores only ciphertext.", hy: "Գաղտնի զրույցի լուսանկարները, տեսանյութերը և ֆայլերը գաղտնագրվում են հեռախոսում — սերվերը պահում է միայն գաղտնագիրը։", ko: "비밀 채팅의 사진, 영상, 파일은 휴대폰에서 암호화돼요. 서버에는 암호문만 저장돼요.", ja: "シークレットチャットの写真、動画、ファイルはスマホ上で暗号化され、サーバーには暗号文だけが保存されます。"),
            ],
            tip: GuideText(ru: "Значки у времени: 🔒 — ушло зашифрованным, ⏱ — исчезнет.", en: "Icons by the time: 🔒 — sent encrypted, ⏱ — will disappear.", hy: "Ժամի կողքի նշանները՝ 🔒 — ուղարկված է գաղտնագրված, ⏱ — կանհետանա։", ko: "시간 옆 아이콘: 🔒 — 암호화되어 전송됨, ⏱ — 사라질 예정.", ja: "時刻の横のアイコン：🔒 — 暗号化して送信済み、⏱ — 消える予定。"), action: .chats
        ))
        topics.append(GuideTopic(
            id: "backdrop", title: GuideText(ru: "Фон переписки", en: "Chat background", hy: "Զրույցի ֆոն", ko: "채팅 배경", ja: "チャットの背景"),
            steps: [
                GuideText(ru: "Общий фон для всех чатов — в настройках, «Фон переписок».", en: "One background for all chats: Settings → “Chat backgrounds”.", hy: "Ընդհանուր ֆոն բոլոր զրույցների համար՝ կարգավորումներում, «Զրույցների ֆոն»։", ko: "모든 채팅에 공통 배경: 설정 → ‘채팅 배경’.", ja: "すべてのチャット共通の背景：設定 →「チャットの背景」。"),
                GuideText(ru: "Свой фон для одной переписки — «⋯» в её шапке.", en: "A background for a single chat: “⋯” in its header.", hy: "Առանձին ֆոն մեկ զրույցի համար՝ «⋯» նրա վերնագրում։", ko: "채팅 하나에만 배경 적용: 그 채팅 상단의 ‘⋯’.", ja: "1つのチャットだけの背景：そのチャットのヘッダーの「⋯」。"),
                GuideText(ru: "Выбирайте из коллекции — космос, туманность, сияние, кристаллы — или своё фото.", en: "Pick from the collection — space, nebula, aurora, crystals — or your own photo.", hy: "Ընտրեք հավաքածուից՝ տիեզերք, միգամածություն, բևեռափայլ, բյուրեղներ, կամ ձեր լուսանկարը։", ko: "컬렉션에서 고르세요 — 우주, 성운, 오로라, 크리스털 — 또는 내 사진도 돼요.", ja: "コレクションから選べます — 宇宙、星雲、オーロラ、クリスタル — 自分の写真も使えます。"),
            ],
            tip: nil, action: .wallpaper
        ))
        topics.append(GuideTopic(
            id: "calls", title: GuideText(ru: "Звонки", en: "Calls", hy: "Զանգեր", ko: "통화", ja: "通話"),
            steps: [
                GuideText(ru: "В переписке вверху — трубка (голосовой звонок) и камера (видеозвонок).", en: "In a chat, the phone (voice call) and camera (video call) icons are at the top.", hy: "Զրույցում վերևում՝ հեռախոս (ձայնային զանգ) և տեսախցիկ (տեսազանգ)։", ko: "채팅 위쪽에 수화기(음성 통화)와 카메라(영상 통화) 아이콘이 있어요.", ja: "チャットの上部に、受話器（音声通話）とカメラ（ビデオ通話）のアイコンがあります。"),
                GuideText(ru: "Во время звонка: микрофон, камера, смена камеры, громкая связь и красная кнопка — завершить.", en: "During a call: microphone, camera, switch camera, speaker and the red button to hang up.", hy: "Զանգի ժամանակ՝ խոսափող, տեսախցիկ, տեսախցիկի փոխում, բարձրախոս և կարմիր կոճակը՝ ավարտել։", ko: "통화 중: 마이크, 카메라, 카메라 전환, 스피커, 그리고 빨간 버튼으로 통화 종료.", ja: "通話中：マイク、カメラ、カメラ切り替え、スピーカー、赤いボタンで終了。"),
                GuideText(ru: "«Чаты» → «Звонки» — история звонков; нажатие — перезвонить.", en: "Chats → “Calls” is the call history; tap to call back.", hy: "«Զրույցներ» → «Զանգեր»՝ զանգերի պատմությունը․ սեղմեք՝ հետ զանգելու համար։", ko: "채팅 → ‘통화’에서 통화 기록을 볼 수 있어요. 누르면 다시 걸어요.", ja: "チャット →「通話」で通話履歴を確認できます。タップするとかけ直せます。"),
            ],
            tip: GuideText(ru: "Пока сервера нет, звонки — демо: экран и история работают, голос и видео пойдут позже. Кто может звонить — в «Приватности».", en: "Until the server is ready, calls are a demo: the screen and history work, voice and video come later. Who can call you is in Privacy.", hy: "Քանի դեռ սերվեր չկա, զանգերը դեմո են․ էկրանը և պատմությունն աշխատում են, ձայնն ու տեսանյութը՝ ավելի ուշ։ Ով կարող է զանգել՝ «Գաղտնիություն»-ում։", ko: "서버가 준비되기 전까지 통화는 데모예요. 화면과 기록은 작동하고, 음성과 영상은 나중에 지원돼요. 누가 전화할 수 있는지는 ‘개인정보 보호’에서 정해요.", ja: "サーバーの準備ができるまで、通話はデモ版です。画面と履歴は使えますが、音声と映像はあとから対応します。誰が通話できるかは「プライバシー」で設定します。"), action: .chats
        ))
        return GuideChapter(id: "chats", emoji: "💬",
                            title: GuideText(ru: "Чаты", en: "Chats", hy: "Զրույցներ", ko: "채팅", ja: "チャット"),
                            lead: GuideText(ru: "Переписка, голосовые, вложения, фон", en: "Messages, voice notes, attachments, backgrounds", hy: "Նամակագրություն, ձայնային հաղորդագրություններ, կցորդներ, ֆոն", ko: "메시지, 음성 메시지, 첨부 파일, 배경", ja: "メッセージ、ボイスメッセージ、添付ファイル、背景"),
                            topics: topics)
    }

    private static func chapter5() -> GuideChapter {
        var topics: [GuideTopic] = []
        topics.append(GuideTopic(
            id: "find", title: GuideText(ru: "Найти и вступить", en: "Find and join", hy: "Գտնել և միանալ", ko: "찾기와 가입", ja: "探して参加"),
            steps: [
                GuideText(ru: "Ищите по названию или по теме — почти 40 тем.", en: "Search by name or by topic — nearly 40 topics.", hy: "Որոնեք ըստ անվանման կամ թեմայի՝ մոտ 40 թեմա։", ko: "이름이나 주제로 찾아보세요. 주제가 40개 가까이 있어요.", ja: "名前やテーマで探せます。テーマは40近くあります。"),
                GuideText(ru: "Откройте группу и нажмите «Вступить». Выйти можно в её настройках.", en: "Open a group and tap “Join”. You can leave from its settings.", hy: "Բացեք խումբը և սեղմեք «Միանալ»։ Դուրս գալ կարող եք նրա կարգավորումներում։", ko: "그룹을 열고 ‘가입’을 누르세요. 탈퇴는 그룹 설정에서 할 수 있어요.", ja: "グループを開いて「参加」をタップします。退会はグループの設定からできます。"),
            ],
            tip: nil, action: .groups
        ))
        topics.append(GuideTopic(
            id: "create", title: GuideText(ru: "Своя группа", en: "Your own group", hy: "Ձեր խումբը", ko: "나만의 그룹", ja: "自分のグループ"),
            steps: [
                GuideText(ru: "«+» вверху вкладки «Группы».", en: "Tap “+” at the top of the Groups tab.", hy: "«+» «Խմբեր» ներդիրի վերևում։", ko: "‘그룹’ 탭 상단의 ‘+’를 누르세요.", ja: "「グループ」タブ上部の「+」をタップします。"),
                GuideText(ru: "Название, описание и тема — и «Создать».", en: "Name, description and topic — then “Create”.", hy: "Անվանում, նկարագրություն և թեմա, ապա՝ «Ստեղծել»։", ko: "이름, 설명, 주제를 입력하고 ‘만들기’를 누르세요.", ja: "名前、説明、テーマを入力して「作成」をタップします。"),
                GuideText(ru: "Шестерёнка на заставке: своя заставка, описание, кто может писать — все или только вы.", en: "The gear on the cover: your own cover, description, who can post — everyone or only you.", hy: "Ատամնանիվը շապիկի վրա՝ ձեր շապիկը, նկարագրությունը, ով կարող է գրել՝ բոլորը, թե միայն դուք։", ko: "커버의 톱니바퀴: 나만의 커버, 설명, 글을 쓸 수 있는 사람(모두 또는 나만)을 설정해요.", ja: "カバーの歯車：自分のカバー、説明、投稿できる人（全員または自分のみ）を設定できます。"),
                GuideText(ru: "«⋯» на записи в группе — закрепить её первой.", en: "“⋯” on a group post pins it to the top.", hy: "«⋯» խմբի գրառման վրա՝ այն առաջինը ամրացնելու համար։", ko: "그룹 게시물의 ‘⋯’로 맨 위에 고정할 수 있어요.", ja: "グループの投稿の「⋯」で、いちばん上に固定できます。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "look", title: GuideText(ru: "Оформление группы", en: "Styling your group", hy: "Խմբի ձևավորում", ko: "그룹 테마", ja: "グループの外観"),
            steps: [
                GuideText(ru: "Шестерёнка → «Оформление».", en: "Gear → “Look”.", hy: "Ատամնանիվ → «Ձևավորում»։", ko: "톱니바퀴 → ‘테마’.", ja: "歯車 →「外観」。"),
                GuideText(ru: "Цвет группы — один из семи: в нём кнопки, цены и вкладки.", en: "A group colour — one of seven — tints buttons, prices and tabs.", hy: "Խմբի գույնը՝ յոթից մեկը․ դրանով են ներկվում կոճակները, գները և ներդիրները։", ko: "그룹 색상은 일곱 가지 중 하나예요. 버튼, 가격, 탭에 적용돼요.", ja: "グループの色は7色から選べます。ボタン、価格、タブに反映されます。"),
                GuideText(ru: "Фон страницы — цвета, градиенты или своё фото.", en: "A page background — colours, gradients or your own photo.", hy: "Էջի ֆոն՝ գույներ, գրադիենտներ կամ ձեր լուսանկարը։", ko: "페이지 배경: 색상, 그라데이션 또는 내 사진.", ja: "ページの背景：色、グラデーション、または自分の写真。"),
            ],
            tip: GuideText(ru: "Так группа-магазин выглядит в своём стиле.", en: "That way a shop group looks like your own brand.", hy: "Այսպես խումբ-խանութը կունենա իր սեփական ոճը։", ko: "이렇게 하면 쇼핑 그룹을 나만의 브랜드처럼 꾸밀 수 있어요.", ja: "これでショップのグループを自分のブランドらしく見せられます。"), action: nil
        ))
        topics.append(GuideTopic(
            id: "about", title: GuideText(ru: "Карточка «О группе»", en: "The “About” card", hy: "«Խմբի մասին» քարտը", ko: "‘그룹 소개’ 카드", ja: "「グループについて」カード"),
            steps: [
                GuideText(ru: "Шестерёнка → «О группе»: подробное описание, сайт, телефон, почта, адрес, часы работы.", en: "Gear → “About the group”: a longer description, website, phone, email, address, opening hours.", hy: "Ատամնանիվ → «Խմբի մասին»՝ մանրամասն նկարագրություն, կայք, հեռախոս, էլ. փոստ, հասցե, աշխատանքային ժամեր։", ko: "톱니바퀴 → ‘그룹 소개’: 자세한 설명, 웹사이트, 전화번호, 이메일, 주소, 영업시간.", ja: "歯車 →「グループについて」：詳しい説明、サイト、電話番号、メール、住所、営業時間。"),
                GuideText(ru: "Участники видят карточку над записями: нажатие звонит, пишет или открывает карту.", en: "Members see the card above the posts: tap to call, email or open a map.", hy: "Մասնակիցները քարտը տեսնում են գրառումների վերևում․ սեղմելով՝ կարող են զանգել, գրել կամ բացել քարտեզը։", ko: "멤버는 게시물 위에서 이 카드를 봐요. 누르면 전화, 이메일 또는 지도가 열려요.", ja: "メンバーには投稿の上にカードが表示されます。タップで電話、メール、地図を開けます。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "shop-owner", title: GuideText(ru: "Витрина: как продавать", en: "Showcase: selling", hy: "Ցուցափեղկ՝ ինչպես վաճառել", ko: "쇼케이스: 판매하기", ja: "ショーケース：販売する"),
            steps: [
                GuideText(ru: "В своей группе откройте вкладку «Витрина» и добавьте товар.", en: "In your group, open the “Showcase” tab and add a product.", hy: "Ձեր խմբում բացեք «Ցուցափեղկ» ներդիրը և ավելացրեք ապրանք։", ko: "내 그룹에서 ‘쇼케이스’ 탭을 열고 상품을 추가하세요.", ja: "自分のグループで「ショーケース」タブを開き、商品を追加します。"),
                GuideText(ru: "До пяти фото, название, цена, описание, категория, наличие и ссылка на ваш сайт.", en: "Up to five photos, a title, price, description, category, stock and a link to your site.", hy: "Մինչև հինգ լուսանկար, անվանում, գին, նկարագրություն, կատեգորիա, առկայություն և հղում ձեր կայքին։", ko: "사진 최대 5장, 이름, 가격, 설명, 카테고리, 재고, 내 사이트 링크를 넣을 수 있어요.", ja: "写真は5枚まで。商品名、価格、説明、カテゴリ、在庫、自分のサイトへのリンクを登録できます。"),
                GuideText(ru: "Пустая цена или 0 — «Цена по запросу».", en: "An empty price or 0 shows “Price on request”.", hy: "Դատարկ գին կամ 0՝ «Գինը՝ ըստ հարցման»։", ko: "가격을 비우거나 0으로 두면 ‘가격 문의’로 표시돼요.", ja: "価格が空欄または0なら「価格はお問い合わせ」と表示されます。"),
                GuideText(ru: "В карточке товара — «Изменить», «Убрать», «Выше в витрине» и «Ниже».", en: "In a product card: “Edit”, “Remove”, “Move up” and “Move down”.", hy: "Ապրանքի քարտում՝ «Փոփոխել», «Հեռացնել», «Բարձրացնել ցուցափեղկում» և «Իջեցնել»։", ko: "상품 카드에는 ‘편집’, ‘삭제’, ‘위로 이동’, ‘아래로’가 있어요.", ja: "商品カードには「編集」「外す」「上へ移動」「下へ」があります。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "shop-buyer", title: GuideText(ru: "Витрина: как купить", en: "Showcase: buying", hy: "Ցուցափեղկ՝ ինչպես գնել", ko: "쇼케이스: 구매하기", ja: "ショーケース：購入する"),
            steps: [
                GuideText(ru: "Фильтруйте товары по категориям и откройте карточку.", en: "Filter products by category and open a card.", hy: "Զտեք ապրանքներն ըստ կատեգորիաների և բացեք քարտը։", ko: "카테고리로 상품을 필터링하고 카드를 열어 보세요.", ja: "カテゴリで商品を絞り込み、カードを開きます。"),
                GuideText(ru: "«Написать продавцу» — откроется переписка, товар уже приложен.", en: "“Message the seller” opens a chat with the product attached.", hy: "«Գրել վաճառողին»՝ կբացվի զրույց, ապրանքն արդեն կցված է։", ko: "‘판매자에게 메시지’를 누르면 상품이 첨부된 채팅이 열려요.", ja: "「出品者にメッセージ」で、商品が添付されたチャットが開きます。"),
                GuideText(ru: "«Купить на сайте» — если продавец дал ссылку.", en: "“Buy on the website” — if the seller added a link.", hy: "«Գնել կայքում»՝ եթե վաճառողը հղում է տրամադրել։", ko: "‘웹사이트에서 구매’: 판매자가 링크를 추가한 경우에만 있어요.", ja: "「ウェブサイトで購入」：出品者がリンクを追加している場合のみです。"),
            ],
            tip: GuideText(ru: "Оплаты внутри Memory нет: о цене, оплате и доставке договаривайтесь с продавцом.", en: "There is no payment inside Memory: agree on price, payment and delivery with the seller.", hy: "Memory-ում վճարում չկա․ գնի, վճարման և առաքման մասին պայմանավորվեք վաճառողի հետ։", ko: "Memory 안에서는 결제가 없어요. 가격, 결제, 배송은 판매자와 직접 정하세요.", ja: "Memory内での決済はありません。価格、支払い、配送は出品者と直接決めてください。"), action: nil
        ))
        return GuideChapter(id: "groups", emoji: "🪐",
                            title: GuideText(ru: "Группы и витрины", en: "Groups and shops", hy: "Խմբեր և ցուցափեղկեր", ko: "그룹과 쇼케이스", ja: "グループとショーケース"),
                            lead: GuideText(ru: "Сообщества, магазины, оформление", en: "Communities, shops, styling", hy: "Համայնքներ, խանութներ, ձևավորում", ko: "커뮤니티, 쇼핑몰, 테마", ja: "コミュニティ、ショップ、外観"),
                            topics: topics)
    }

    private static func chapter6() -> GuideChapter {
        var topics: [GuideTopic] = []
        topics.append(GuideTopic(
            id: "goals", title: GuideText(ru: "Цели", en: "Goals", hy: "Նպատակներ", ko: "목표", ja: "目標"),
            steps: [
                GuideText(ru: "Общие шкалы сообщества: «Вместе пробежим 1 000 000 км», «10 000 прочитанных книг».", en: "Shared community counters: “Let’s run 1,000,000 km”, “10,000 books read”.", hy: "Համայնքի ընդհանուր սանդղակներ՝ «Միասին կվազենք 1 000 000 կմ», «10 000 կարդացված գիրք»։", ko: "커뮤니티 공동 카운터: ‘함께 1,000,000km 달리기’, ‘책 10,000권 읽기’.", ja: "コミュニティの共通カウンター：「みんなで1,000,000km走ろう」「本を10,000冊読もう」。"),
                GuideText(ru: "Вступили — и ваши чек-ины засчитываются сами. Вклад можно добавить и вручную.", en: "Join and your check-ins count automatically. You can also add progress by hand.", hy: "Միացաք, և ձեր չեք-իններն ինքնաբերաբար հաշվվում են։ Ներդրումը կարող եք ավելացնել նաև ձեռքով։", ko: "참여하면 체크인이 자동으로 반영돼요. 기여도는 직접 추가할 수도 있어요.", ja: "参加するとチェックインが自動で加算されます。手動で記録を追加することもできます。"),
            ],
            tip: nil, action: .together
        ))
        topics.append(GuideTopic(
            id: "skills", title: GuideText(ru: "Навыки", en: "Skills", hy: "Հմտություններ", ko: "스킬", ja: "スキル"),
            steps: [
                GuideText(ru: "Банк времени без денег: научили кого-то 30 минут — получили 30 минут на любой навык.", en: "A time bank without money: teach someone for 30 minutes, get 30 minutes of any skill.", hy: "Ժամանակի բանկ՝ առանց փողի․ ինչ-որ մեկին սովորեցրիք 30 րոպե՝ ստացաք 30 րոպե ցանկացած հմտության համար։", ko: "돈 없는 시간 은행: 누군가에게 30분을 가르치면, 원하는 스킬을 30분 배울 수 있어요.", ja: "お金を使わないタイムバンク：誰かに30分教えると、好きなスキルを30分教われます。"),
                GuideText(ru: "Отметьте, чему научите и чему хотите научиться; первыми идут взаимные обмены.", en: "Mark what you can teach and what you want to learn; mutual swaps come first.", hy: "Նշեք, թե ինչ կարող եք սովորեցնել և ինչ եք ուզում սովորել․ առաջինը ցուցադրվում են փոխադարձ փոխանակումները։", ko: "가르칠 수 있는 것과 배우고 싶은 것을 표시하세요. 서로 맞교환할 수 있는 상대가 먼저 보여요.", ja: "教えられることと学びたいことを選びましょう。お互いに交換できる相手が先に表示されます。"),
                GuideText(ru: "Договорённость уходит в чат, «Занятие прошло» двигает баланс.", en: "The arrangement goes to a chat; “Session done” updates the balance.", hy: "Պայմանավորվածությունն անցնում է զրույց, «Դասն անցկացվեց» կոճակը թարմացնում է հաշվեկշիռը։", ko: "약속은 채팅에서 정하고, ‘수업 완료’를 누르면 잔액이 바뀌어요.", ja: "やり取りはチャットで行い、「レッスン完了」で残高が更新されます。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "journeys", title: GuideText(ru: "Дневники", en: "Journeys", hy: "Օրագրեր", ko: "여정", ja: "旅日記"),
            steps: [
                GuideText(ru: "Короткие челленджи по дням: «День 3: учусь жонглировать».", en: "Short day-by-day challenges: “Day 3: learning to juggle”.", hy: "Կարճ մարտահրավերներ ըստ օրերի՝ «Օր 3․ սովորում եմ ձեռնածություն»։", ko: "날짜별 짧은 챌린지: ‘3일차: 저글링 배우는 중’.", ja: "日ごとの短いチャレンジ：「3日目：ジャグリング練習中」。"),
                GuideText(ru: "Выкладывайте процесс — сообщество советует, вы отмечаете полезное.", en: "Share your progress — the community gives tips and you mark the helpful ones.", hy: "Կիսվեք ընթացքով․ համայնքը խորհուրդներ է տալիս, իսկ դուք նշում եք օգտակարները։", ko: "과정을 공유하면 커뮤니티가 조언해 주고, 도움이 된 조언은 표시할 수 있어요.", ja: "過程をシェアするとコミュニティがアドバイスをくれます。役立ったものに印をつけましょう。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "missions", title: GuideText(ru: "Миссии и клады", en: "Missions and caches", hy: "Առաքելություններ և գանձեր", ko: "미션과 보물", ja: "ミッションと宝物"),
            steps: [
                GuideText(ru: "Миссии — квесты по городу: фото находки встаёт на общую карту там, где вы.", en: "Missions are city quests: your photo goes on a shared map where you are.", hy: "Առաքելությունները քաղաքային քվեստներ են․ գտածոյի լուսանկարը հայտնվում է ընդհանուր քարտեզի վրա այնտեղ, որտեղ դուք եք։", ko: "미션은 도시 퀘스트예요. 찾은 것의 사진이 지금 있는 위치에 공유 지도로 올라가요.", ja: "ミッションは街のクエストです。見つけたものの写真が、今いる場所で共有マップに載ります。"),
                GuideText(ru: "Клады — спрячьте контейнер с подсказкой. «Нашёл!» можно нажать только в 150 м от клада.", en: "Caches: hide a container with a clue. “Found it!” works only within 150 m of the cache.", hy: "Գանձեր՝ թաքցրեք տարա հուշումով։ «Գտա՛» կոճակը կարելի է սեղմել միայն գանձից 150 մ հեռավորության վրա։", ko: "보물: 힌트와 함께 상자를 숨기세요. ‘찾았다!’는 보물에서 150m 이내에서만 누를 수 있어요.", ja: "宝物：ヒントをつけて容器を隠します。「見つけた！」は宝物から150m以内でしか押せません。"),
            ],
            tip: GuideText(ru: "Найдите три клада — и сможете прятать свои.", en: "Find three caches and you can hide your own.", hy: "Գտեք երեք գանձ, և կկարողանաք թաքցնել ձերը։", ko: "보물 세 개를 찾으면 직접 숨길 수 있어요.", ja: "宝物を3つ見つけると、自分でも隠せるようになります。"), action: nil
        ))
        topics.append(GuideTopic(
            id: "outings", title: GuideText(ru: "Вылазки, рисунок, обмен", en: "Outings, drawing, swaps", hy: "Արշավներ, նկար, փոխանակում", ko: "나들이, 그림, 교환", ja: "おでかけ、お絵かき、交換"),
            steps: [
                GuideText(ru: "Вылазки — события до 10 человек: грибы, фотопрогулка, велопробег.", en: "Outings are events for up to 10 people: mushroom picking, photo walks, bike rides.", hy: "Արշավներ՝ իրադարձություններ մինչև 10 հոգու համար՝ սնկահավաք, ֆոտոզբոսանք, հեծանվարշավ։", ko: "나들이는 최대 10명까지 모이는 이벤트예요: 버섯 따기, 사진 산책, 자전거 라이딩.", ja: "おでかけは最大10人のイベントです：きのこ狩り、写真散歩、サイクリング。"),
                GuideText(ru: "Рисунок — эстафета: каждый дорисовывает своё и передаёт дальше; готовое можно опубликовать.", en: "Drawing is a relay: everyone adds something and passes it on; the result can be published.", hy: "Նկար՝ էստաֆետ․ յուրաքանչյուրը լրացնում է իրենը և փոխանցում հաջորդին, պատրաստը կարելի է հրապարակել։", ko: "그림은 릴레이예요: 각자 조금씩 그려서 다음 사람에게 넘기고, 완성작은 게시할 수 있어요.", ja: "お絵かきはリレー形式：それぞれが描き足して次に回します。完成した絵は投稿できます。"),
                GuideText(ru: "Обмен — книжный клуб, семена и растения, ремонт вещей.", en: "Swaps: a book club, seeds and plants, repairing things.", hy: "Փոխանակում՝ գրքի ակումբ, սերմեր և բույսեր, իրերի նորոգում։", ko: "교환: 북클럽, 씨앗과 식물, 물건 수리.", ja: "交換：読書クラブ、種や植物、モノの修理。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "invite", title: GuideText(ru: "Позвать того, кого нет в Memory", en: "Invite someone who isn’t on Memory", hy: "Հրավիրել նրան, ով Memory-ում չէ", ko: "Memory에 없는 사람 초대하기", ja: "Memoryを使っていない人を招待"),
            steps: [
                GuideText(ru: "В рисунке, обмене, вылазке и навыках есть «Позвать» — уйдёт ссылка-приглашение.", en: "Drawing, swaps, outings and skills have “Invite”, which sends an invite link.", hy: "Նկարում, փոխանակումում, արշավում և հմտություններում կա «Հրավիրել» կոճակը․ կուղարկվի հրավերի հղում։", ko: "그림, 교환, 나들이, 스킬에는 ‘초대’가 있어요. 초대 링크가 전송돼요.", ja: "お絵かき、交換、おでかけ、スキルには「招待」があり、招待リンクを送れます。"),
                GuideText(ru: "Ваш код приглашения — в настройках, «Друзья и идеи».", en: "Your invite code is in Settings → “Friends & ideas”.", hy: "Ձեր հրավերի կոդը՝ կարգավորումներում, «Ընկերներ և գաղափարներ»։", ko: "내 초대 코드는 설정 → ‘친구와 아이디어’에 있어요.", ja: "自分の招待コードは設定 →「友達とアイデア」にあります。"),
            ],
            tip: nil, action: .growth
        ))
        return GuideChapter(id: "together", emoji: "🤝",
                            title: GuideText(ru: "Вместе", en: "Together", hy: "Միասին", ko: "함께", ja: "一緒に"),
                            lead: GuideText(ru: "Делать что-то вместе, а не соревноваться", en: "Doing things together, not competing", hy: "Ինչ-որ բան անել միասին, ոչ թե մրցել", ko: "경쟁 대신 함께하기", ja: "競うのではなく、一緒に"),
                            topics: topics)
    }

    private static func chapter7() -> GuideChapter {
        var topics: [GuideTopic] = []
        topics.append(GuideTopic(
            id: "add", title: GuideText(ru: "Добавить в друзья", en: "Adding a friend", hy: "Ավելացնել ընկերներին", ko: "친구 추가", ja: "友達を追加"),
            steps: [
                GuideText(ru: "Откройте страницу человека — нажмите на имя или аватар.", en: "Open a person’s page by tapping their name or avatar.", hy: "Բացեք մարդու էջը՝ սեղմեք անվանը կամ ավատարին։", ko: "이름이나 프로필 사진을 눌러 상대의 페이지를 여세요.", ja: "名前かアイコンをタップして、相手のページを開きます。"),
                GuideText(ru: "«Добавить в друзья» отправит заявку; пока её не приняли, видно «Заявка отправлена».", en: "“Add friend” sends a request; until it’s accepted you see “Request sent”.", hy: "«Ավելացնել ընկերներին» կոճակը կուղարկի հայտ․ քանի դեռ այն չի ընդունվել, երևում է «Հայտն ուղարկված է»։", ko: "‘친구 추가’를 누르면 요청이 가요. 수락 전까지는 ‘요청됨’으로 보여요.", ja: "「友達に追加」でリクエストが送られます。承認されるまでは「リクエスト済み」と表示されます。"),
                GuideText(ru: "Когда человек примет заявку, вы станете друзьями взаимно.", en: "When they accept, you become friends both ways.", hy: "Երբ մարդն ընդունի հայտը, դուք փոխադարձաբար ընկերներ կդառնաք։", ko: "상대가 수락하면 서로 친구가 돼요.", ja: "相手が承認すると、お互いに友達になります。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "requests", title: GuideText(ru: "Заявки в друзья", en: "Friend requests", hy: "Ընկերության հայտեր", ko: "친구 요청", ja: "友達リクエスト"),
            steps: [
                GuideText(ru: "Входящие — в профиле, «Заявки в друзья»: принять или отклонить.", en: "Incoming requests are in Profile → “Friend requests”: accept or decline.", hy: "Մուտքայինները՝ պրոֆիլում, «Ընկերության հայտեր»․ ընդունեք կամ մերժեք։", ko: "받은 요청은 프로필 → ‘친구 요청’에서 수락하거나 거절할 수 있어요.", ja: "届いたリクエストはプロフィール →「友達リクエスト」で承認または拒否できます。"),
                GuideText(ru: "Там же — заявки, которые отправили вы.", en: "Requests you’ve sent are there too.", hy: "Այնտեղ են նաև ձեր ուղարկած հայտերը։", ko: "내가 보낸 신청도 거기에 있어요.", ja: "自分が送ったリクエストもそこにあります。"),
            ],
            tip: nil, action: .requests
        ))
        topics.append(GuideTopic(
            id: "remove", title: GuideText(ru: "Убрать из друзей", en: "Removing a friend", hy: "Հեռացնել ընկերներից", ko: "친구 삭제", ja: "友達を削除"),
            steps: [
                GuideText(ru: "В списке друзей или на странице человека — «Удалить из друзей», с подтверждением.", en: "In your friends list or on their page: “Remove from friends”, with a confirmation.", hy: "Ընկերների ցանկում կամ մարդու էջում՝ «Հեռացնել ընկերներից»՝ հաստատումով։", ko: "친구 목록이나 상대 페이지에서 ‘친구 삭제’를 누르고 확인하세요.", ja: "友達リストか相手のページで「友達から削除」をタップし、確認します。"),
            ],
            tip: nil, action: .friends
        ))
        topics.append(GuideTopic(
            id: "why", title: GuideText(ru: "Зачем друзья", en: "What friends see", hy: "Ինչու են պետք ընկերները", ko: "친구가 되면", ja: "友達になると"),
            steps: [
                GuideText(ru: "Записи друзей — во вкладке «Истории».", en: "Friends’ posts appear in Stories.", hy: "Ընկերների գրառումները՝ «Պատմություններ» ներդիրում։", ko: "친구의 게시물은 ‘스토리’ 탭에 나와요.", ja: "友達の投稿は「ストーリー」タブに表示されます。"),
                GuideText(ru: "Закрытый профиль видят только друзья.", en: "Only friends can see a private profile.", hy: "Փակ պրոֆիլը տեսնում են միայն ընկերները։", ko: "비공개 프로필은 친구만 볼 수 있어요.", ja: "非公開プロフィールは友達だけが見られます。"),
            ],
            tip: nil, action: nil
        ))
        return GuideChapter(id: "friends", emoji: "✨",
                            title: GuideText(ru: "Друзья", en: "Friends", hy: "Ընկերներ", ko: "친구", ja: "友達"),
                            lead: GuideText(ru: "Дружба взаимная — по заявке", en: "Friendship is mutual — by request", hy: "Ընկերությունը փոխադարձ է՝ հայտով", ko: "친구는 서로 맺는 관계예요. 신청으로 시작해요", ja: "友達はお互いの関係です。リクエストから始まります"),
                            topics: topics)
    }

    private static func chapter8() -> GuideChapter {
        var topics: [GuideTopic] = []
        topics.append(GuideTopic(
            id: "edit", title: GuideText(ru: "Ваша страница", en: "Your page", hy: "Ձեր էջը", ko: "내 페이지", ja: "マイページ"),
            steps: [
                GuideText(ru: "Аватар — фото из галереи или с камеры, с обрезкой по кругу.", en: "Avatar: a photo from the gallery or camera, cropped to a circle.", hy: "Ավատար՝ լուսանկար պատկերասրահից կամ տեսախցիկից՝ շրջանաձև կտրվածքով։", ko: "프로필 사진: 갤러리나 카메라로 찍은 사진을 원형으로 잘라요.", ja: "アイコン：ギャラリーやカメラの写真を円形に切り抜きます。"),
                GuideText(ru: "«О себе», город, день рождения, сайт и интересы.", en: "“About me”, city, birthday, website and interests.", hy: "«Իմ մասին», քաղաք, ծննդյան օր, կայք և հետաքրքրություններ։", ko: "‘소개’, 도시, 생일, 웹사이트, 관심사.", ja: "「自己紹介」、街、誕生日、サイト、興味。"),
                GuideText(ru: "Счётчики записей, друзей и групп открывают свои списки.", en: "The post, friend and group counters open their lists.", hy: "Գրառումների, ընկերների և խմբերի հաշվիչները բացում են համապատասխան ցանկերը։", ko: "게시물, 친구, 그룹 수를 누르면 각 목록이 열려요.", ja: "投稿・友達・グループの数をタップすると、それぞれのリストが開きます。"),
            ],
            tip: nil, action: .profile
        ))
        topics.append(GuideTopic(
            id: "home", title: GuideText(ru: "Главная профиля", en: "Profile home", hy: "Պրոֆիլի գլխավոր էջ", ko: "프로필 홈", ja: "プロフィールのホーム"),
            steps: [
                GuideText(ru: "Витрина: до трёх закреплённых записей, ваши стикеры и музыка.", en: "Showcase: up to three pinned posts, your stickers and music.", hy: "Ցուցափեղկ՝ մինչև երեք ամրացված գրառում, ձեր ստիկերները և երաժշտությունը։", ko: "쇼케이스: 고정한 게시물 최대 3개, 내 스티커와 음악.", ja: "ショーケース：固定した投稿（3件まで）、自分のステッカーと音楽。"),
                GuideText(ru: "Активность за две недели и кристаллы-достижения.", en: "Two weeks of activity and crystal achievements.", hy: "Ակտիվությունը երկու շաբաթվա ընթացքում և բյուրեղ-նվաճումներ։", ko: "2주간의 활동과 크리스털 업적.", ja: "2週間のアクティビティとクリスタルの実績。"),
                GuideText(ru: "Вкладки «Записи · PRISM · Медиа», ваши группы и друзья.", en: "Tabs “Posts · PRISM · Media”, your groups and friends.", hy: "«Գրառումներ · PRISM · Մեդիա» ներդիրները, ձեր խմբերը և ընկերները։", ko: "‘게시물 · PRISM · 미디어’ 탭, 내 그룹과 친구.", ja: "「投稿 · PRISM · メディア」タブ、自分のグループと友達。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "shelf", title: GuideText(ru: "Полка", en: "Shelf", hy: "Դարակ", ko: "책장", ja: "本棚"),
            steps: [
                GuideText(ru: "Собирается из чек-инов сама: фильмы с оценками, книги по статусам, спорт, места.", en: "Built from your check-ins: rated films, books by status, sport, places.", hy: "Ինքնաբերաբար կազմվում է չեք-իններից՝ ֆիլմեր՝ գնահատականներով, գրքեր՝ ըստ կարգավիճակի, սպորտ, վայրեր։", ko: "체크인으로 자동으로 채워져요: 평점을 매긴 영화, 상태별 책, 운동, 장소.", ja: "チェックインから自動でできあがります：評価した映画、状態別の本、スポーツ、場所。"),
                GuideText(ru: "«Для вас» — советы от людей с похожим вкусом и план бега на неделю.", en: "“For you”: tips from people with similar taste and a weekly running plan.", hy: "«Ձեզ համար»՝ խորհուրդներ նման ճաշակ ունեցող մարդկանցից և վազքի շաբաթական պլան։", ko: "‘추천’: 취향이 비슷한 사람들의 추천과 주간 달리기 계획.", ja: "「おすすめ」：好みが似た人からのおすすめと、週間ランニングプラン。"),
                GuideText(ru: "«Права» — что вы уже открыли: свои клады, миссии, цели, звание наставника.", en: "“Abilities”: what you’ve earned — your own caches, missions, goals, the mentor title.", hy: "«Իրավունքներ»՝ ինչ եք արդեն բացել՝ ձեր գանձերը, առաքելությունները, նպատակները, դաստիարակի կոչումը։", ko: "‘능력’: 지금까지 얻은 것들 — 보물 숨기기, 미션, 목표, 멘토 칭호.", ja: "「できること」：これまでに解放したもの — 宝物を隠す、ミッション、目標、メンターの称号。"),
            ],
            tip: nil, action: .shelf
        ))
        topics.append(GuideTopic(
            id: "recap", title: GuideText(ru: "Итоги месяца и года", en: "Monthly and yearly recaps", hy: "Ամսվա և տարվա ամփոփում", ko: "월간·연간 돌아보기", ja: "月間・年間の振り返り"),
            steps: [
                GuideText(ru: "Картинка на звёздном небе: фильмы, книги, километры, места, записи, «нравится».", en: "A picture on a starry sky: films, books, kilometres, places, posts, likes.", hy: "Նկար աստղազարդ երկնքի ֆոնին՝ ֆիլմեր, գրքեր, կիլոմետրեր, վայրեր, գրառումներ, «հավանումներ»։", ko: "별이 빛나는 하늘 위의 그림: 영화, 책, 킬로미터, 장소, 게시물, 좋아요.", ja: "星空の画像：映画、本、走ったキロ数、場所、投稿、いいね。"),
                GuideText(ru: "Стрелки листают прошлые периоды.", en: "Arrows page through earlier periods.", hy: "Սլաքներով կարող եք թերթել նախորդ ժամանակահատվածները։", ko: "화살표로 지난 기간을 넘겨 볼 수 있어요.", ja: "矢印で過去の期間をめくれます。"),
                GuideText(ru: "Опубликуйте в Ленту или Истории, отправьте в чат или сохраните в галерею.", en: "Post it to the Feed or Stories, send it to a chat or save it to your gallery.", hy: "Հրապարակեք Լրահոսում կամ Պատմություններում, ուղարկեք զրույց կամ պահպանեք պատկերասրահում։", ko: "피드나 스토리에 게시하거나, 채팅으로 보내거나, 갤러리에 저장하세요.", ja: "フィードやストーリーに投稿したり、チャットで送ったり、ギャラリーに保存したりできます。"),
            ],
            tip: nil, action: .recap
        ))
        topics.append(GuideTopic(
            id: "studio", title: GuideText(ru: "Студия стикеров", en: "Sticker studio", hy: "Ստիկերների ստուդիա", ko: "스티커 스튜디오", ja: "ステッカースタジオ"),
            steps: [
                GuideText(ru: "Из фото — с формой (круг, сердце, кристалл, звезда), обводкой и подписью.", en: "From a photo, with a shape (circle, heart, crystal, star), outline and caption.", hy: "Լուսանկարից՝ ձևով (շրջան, սիրտ, բյուրեղ, աստղ), եզրագծով և մակագրությամբ։", ko: "사진으로 만들기: 모양(원, 하트, 크리스털, 별), 테두리, 문구를 넣을 수 있어요.", ja: "写真から作成：形（円、ハート、クリスタル、星）、フチ、キャプションを付けられます。"),
                GuideText(ru: "Вырезка — объект с фото вырезается сам.", en: "Cut-out: the subject is lifted out of the photo automatically.", hy: "Կտրվածք՝ օբյեկտն ինքնաբերաբար կտրվում է լուսանկարից։", ko: "오려내기: 사진 속 대상이 자동으로 잘려 나와요.", ja: "切り抜き：写真の被写体が自動で切り抜かれます。"),
                GuideText(ru: "Рисунок кистью — и покадровый, до 12 кадров.", en: "Draw with a brush, including frame-by-frame animation, up to 12 frames.", hy: "Նկարում վրձինով, նաև կադր առ կադր՝ մինչև 12 կադր։", ko: "브러시로 그리기 — 최대 12프레임의 프레임 애니메이션도 돼요.", ja: "ブラシで描く — 最大12コマのコマ送りアニメも作れます。"),
                GuideText(ru: "Конструктор смайлов и значок с текстом или эмодзи.", en: "An emoji face builder and a badge with text or an emoji.", hy: "Սմայլիկների կոնստրուկտոր և կրծքանշան՝ տեքստով կամ էմոջիով։", ko: "이모티콘 얼굴 만들기, 텍스트나 이모지를 넣은 배지.", ja: "顔文字メーカーと、テキストや絵文字入りのバッジ。"),
                GuideText(ru: "Живые стикеры: эффекты (контур, комикс, объём, блеск) и движение (прыжок, пульс, парение…).", en: "Live stickers: effects (outline, comic, 3D, shine) and motion (jump, pulse, float…).", hy: "Կենդանի ստիկերներ՝ էֆեկտներ (եզրագիծ, կոմիքս, ծավալ, փայլ) և շարժում (ցատկ, զարկերակ, սավառնում…)։", ko: "움직이는 스티커: 효과(외곽선, 만화, 입체, 반짝임)와 움직임(점프, 맥박, 둥둥…).", ja: "動くステッカー：エフェクト（輪郭、コミック、立体、キラキラ）と動き（ジャンプ、鼓動、ふわふわ…）。"),
            ],
            tip: GuideText(ru: "Собирайте стикеры в коллекции — они станут вкладками при выборе стикера.", en: "Group stickers into collections — they become tabs in the sticker picker.", hy: "Հավաքեք ստիկերները հավաքածուներում․ դրանք կդառնան ներդիրներ ստիկեր ընտրելիս։", ko: "스티커를 컬렉션으로 묶으면 스티커 선택 화면에서 탭이 돼요.", ja: "ステッカーをコレクションにまとめると、ステッカー選択画面のタブになります。"), action: .studio
        ))
        topics.append(GuideTopic(
            id: "plus", title: GuideText(ru: "Memory+ и пробный период", en: "Memory+ and the free trial", hy: "Memory+ և փորձաշրջան", ko: "Memory+와 무료 체험", ja: "Memory+と無料トライアル"),
            steps: [
                GuideText(ru: "Профиль → карточка «Memory+»: тарифы, цены и что входит.", en: "Profile → the “Memory+” card: plans, prices and what’s included.", hy: "Պրոֆիլ → «Memory+» քարտը՝ սակագներ, գներ և ինչ է ներառված։", ko: "프로필 → ‘Memory+’ 카드: 요금제, 가격, 포함 내용.", ja: "プロフィール →「Memory+」カード：プラン、料金、含まれる内容。"),
                GuideText(ru: "Memory+ — стикеры, фоны, звуки, PRISM до 60 секунд, больше плейлистов и итоги за любой период.", en: "Memory+: stickers, backgrounds, sounds, PRISM up to 60 seconds, more playlists and recaps for any period.", hy: "Memory+՝ ստիկերներ, ֆոներ, ձայներ, PRISM՝ մինչև 60 վայրկյան, ավելի շատ փլեյլիստներ և ամփոփումներ ցանկացած ժամանակահատվածի համար։", ko: "Memory+: 스티커, 배경, 사운드, 최대 60초 PRISM, 더 많은 플레이리스트, 원하는 기간의 돌아보기.", ja: "Memory+：ステッカー、背景、サウンド、最大60秒のPRISM、より多くのプレイリスト、好きな期間の振り返り。"),
                GuideText(ru: "Memory+ Бизнес — всё из Memory+ и витрина без ограничений, фон страницы группы и контакты.", en: "Memory+ Business: everything in Memory+, plus an unlimited shop, a group page background and contacts.", hy: "Memory+ Բիզնես՝ ամբողջը Memory+-ից, գումարած անսահմանափակ ցուցափեղկ, խմբի էջի ֆոն և կոնտակտներ։", ko: "Memory+ 비즈니스: Memory+의 모든 기능에 무제한 쇼케이스, 그룹 페이지 배경, 연락처까지.", ja: "Memory+ ビジネス：Memory+のすべてに加え、無制限のショーケース、グループページの背景、連絡先。"),
                GuideText(ru: "Попробуйте любой тариф 3 дня бесплатно — один раз на аккаунт.", en: "Try either plan free for 3 days — once per account.", hy: "Փորձեք ցանկացած սակագին 3 օր անվճար՝ մեկ անգամ յուրաքանչյուր հաշվի համար։", ko: "어떤 요금제든 3일 동안 무료로 써 보세요. 계정당 한 번만 가능해요.", ja: "どちらのプランも3日間無料でお試しいただけます。1アカウントにつき1回です。"),
                GuideText(ru: "Сменить тариф или срок и отменить продление — там же.", en: "Switch plan or term and cancel renewal in the same place.", hy: "Սակագինը կամ ժամկետը փոխել և երկարաձգումը չեղարկել կարող եք նույն տեղում։", ko: "요금제나 기간 변경, 자동 갱신 해지도 같은 곳에서 할 수 있어요.", ja: "プランや期間の変更、自動更新の解除も同じ場所でできます。"),
            ],
            tip: GuideText(ru: "Когда подписка заканчивается, ничего не пропадает: созданное остаётся, нельзя только добавить новое сверх бесплатного.", en: "When a subscription ends, nothing is lost: what you made stays; you just can’t add more beyond the free limits.", hy: "Երբ բաժանորդագրությունն ավարտվում է, ոչինչ չի կորչում․ ստեղծածը մնում է, պարզապես չեք կարող ավելացնել նորը՝ անվճարից ավելի։", ko: "구독이 끝나도 사라지는 건 없어요. 만든 것은 그대로 남고, 무료 한도를 넘어 새로 추가할 수만 없어요.", ja: "サブスクリプションが終わっても何も消えません。作ったものはそのまま残り、無料の上限を超えて新しく追加できなくなるだけです。"), action: .premium
        ))
        topics.append(GuideTopic(
            id: "music", title: GuideText(ru: "Моя музыка", en: "My music", hy: "Իմ երաժշտությունը", ko: "내 음악", ja: "マイミュージック"),
            steps: [
                GuideText(ru: "Свои треки (mp3, m4a, flac) и плейлисты: создать, переименовать, поменять порядок.", en: "Your own tracks (mp3, m4a, flac) and playlists: create, rename, reorder.", hy: "Ձեր թրեքերը (mp3, m4a, flac) և փլեյլիստները՝ ստեղծել, վերանվանել, փոխել հերթականությունը։", ko: "내 트랙(mp3, m4a, flac)과 플레이리스트: 만들기, 이름 바꾸기, 순서 바꾸기.", ja: "自分の曲（mp3、m4a、flac）とプレイリスト：作成、名前の変更、並べ替え。"),
                GuideText(ru: "Плеер — внизу экрана.", en: "The player sits at the bottom of the screen.", hy: "Նվագարկիչը էկրանի ներքևում է։", ko: "플레이어는 화면 아래쪽에 있어요.", ja: "プレーヤーは画面の下にあります。"),
            ],
            tip: GuideText(ru: "Музыка хранится только на телефоне и видна только вам.", en: "Music stays on your phone and only you can see it.", hy: "Երաժշտությունը պահվում է միայն հեռախոսում և տեսանելի է միայն ձեզ։", ko: "음악은 휴대폰에만 저장되고 나만 볼 수 있어요.", ja: "音楽はスマホにだけ保存され、自分にしか見えません。"), action: .music
        ))
        return GuideChapter(id: "profile", emoji: "👤",
                            title: GuideText(ru: "Профиль", en: "Profile", hy: "Պրոֆիլ", ko: "프로필", ja: "プロフィール"),
                            lead: GuideText(ru: "Страница, полка, итоги, студия и музыка", en: "Your page, shelf, recaps, studio and music", hy: "Էջ, դարակ, ամփոփումներ, ստուդիա և երաժշտություն", ko: "내 페이지, 책장, 돌아보기, 스튜디오, 음악", ja: "マイページ、本棚、振り返り、スタジオ、音楽"),
                            topics: topics)
    }

    private static func chapter9() -> GuideChapter {
        var topics: [GuideTopic] = []
        topics.append(GuideTopic(
            id: "who", title: GuideText(ru: "Кто что видит", en: "Who sees what", hy: "Ով ինչ է տեսնում", ko: "누가 무엇을 보나요", ja: "誰に何が見えるか"),
            steps: [
                GuideText(ru: "Настройки → «Приватность»: кто видит сведения и друзей, кто может писать и комментировать.", en: "Settings → “Privacy”: who sees your details and friends, who can message and comment.", hy: "Կարգավորումներ → «Գաղտնիություն»՝ ով է տեսնում ձեր տվյալները և ընկերներին, ով կարող է գրել և մեկնաբանել։", ko: "설정 → ‘개인정보 보호’: 내 정보와 친구 목록을 볼 수 있는 사람, 메시지와 댓글을 남길 수 있는 사람을 정해요.", ja: "設定 →「プライバシー」：自分の情報や友達を見られる人、メッセージやコメントができる人を設定します。"),
                GuideText(ru: "Там же — «в сети», день рождения и закрытый профиль.", en: "Also: online status, birthday and a private profile.", hy: "Այնտեղ են նաև «առցանց» կարգավիճակը, ծննդյան օրը և փակ պրոֆիլը։", ko: "‘온라인’ 상태, 생일, 비공개 프로필도 여기서 설정해요.", ja: "オンライン状態、誕生日、非公開プロフィールもここで設定できます。"),
                GuideText(ru: "Закрытый профиль: записи и чек-ины видят только друзья.", en: "Private profile: only friends see your posts and check-ins.", hy: "Փակ պրոֆիլ՝ գրառումները և չեք-ինները տեսնում են միայն ընկերները։", ko: "비공개 프로필: 게시물과 체크인은 친구만 볼 수 있어요.", ja: "非公開プロフィール：投稿とチェックインは友達だけが見られます。"),
            ],
            tip: nil, action: .privacy
        ))
        topics.append(GuideTopic(
            id: "recs", title: GuideText(ru: "Персональные рекомендации", en: "Personal recommendations", hy: "Անհատական առաջարկություններ", ko: "맞춤 추천", ja: "パーソナルおすすめ"),
            steps: [
                GuideText(ru: "Советы «Для вас» строятся по вашим оценкам.", en: "“For you” tips are based on your ratings.", hy: "«Ձեզ համար» խորհուրդները կազմվում են ձեր գնահատականների հիման վրա։", ko: "‘추천’은 내가 매긴 평점을 바탕으로 해요.", ja: "「おすすめ」はあなたの評価をもとに作られます。"),
                GuideText(ru: "Их можно выключить: «Приватность» → «Персональные рекомендации».", en: "Turn them off in “Privacy” → “Personal recommendations”.", hy: "Դրանք կարող եք անջատել՝ «Գաղտնիություն» → «Անհատական առաջարկություններ»։", ko: "‘개인정보 보호’ → ‘맞춤 추천’에서 끌 수 있어요.", ja: "「プライバシー」→「パーソナルおすすめ」でオフにできます。"),
            ],
            tip: nil, action: .privacy
        ))
        topics.append(GuideTopic(
            id: "my-data", title: GuideText(ru: "Скачать мои данные", en: "Download my data", hy: "Ներբեռնել իմ տվյալները", ko: "내 데이터 다운로드", ja: "データをダウンロード"),
            steps: [
                GuideText(ru: "Настройки → «Приватность» → «Скачать мои данные».", en: "Settings → “Privacy” → “Download my data”.", hy: "Կարգավորումներ → «Գաղտնիություն» → «Ներբեռնել իմ տվյալները»։", ko: "설정 → ‘개인정보 보호’ → ‘내 데이터 다운로드’.", ja: "設定 →「プライバシー」→「データをダウンロード」。"),
                GuideText(ru: "Выберите, класть ли фото, видео и музыку, и место для архива — «Файлы», диск или флешка.", en: "Choose whether to include photos, videos and music, and where to save the archive — Files, a drive or a USB stick.", hy: "Ընտրեք՝ ներառե՞լ լուսանկարները, տեսանյութերն ու երաժշտությունը, և արխիվի տեղը՝ «Ֆայլեր», սկավառակ կամ ֆլեշ։", ko: "사진, 동영상, 음악을 포함할지, 그리고 압축 파일을 저장할 곳(‘파일’, 드라이브, USB)을 고르세요.", ja: "写真・動画・音楽を含めるかどうかと、アーカイブの保存先（「ファイル」、ドライブ、USBメモリ）を選びます。"),
                GuideText(ru: "В архиве — профиль, записи, переписка, группы, PRISM, полка и настройки. Пароля и кодов там нет.", en: "The archive has your profile, posts, chats, groups, PRISM, shelf and settings. No password or codes.", hy: "Արխիվում՝ պրոֆիլ, գրառումներ, նամակագրություն, խմբեր, PRISM, դարակ և կարգավորումներ։ Գաղտնաբառ և կոդեր չկան։", ko: "압축 파일에는 프로필, 게시물, 채팅, 그룹, PRISM, 책장, 설정이 들어 있어요. 비밀번호와 코드는 없어요.", ja: "アーカイブにはプロフィール、投稿、チャット、グループ、PRISM、本棚、設定が入っています。パスワードやコードは含まれません。"),
            ],
            tip: nil, action: .privacy
        ))
        topics.append(GuideTopic(
            id: "crashes", title: GuideText(ru: "Отчёты о сбоях и статистика", en: "Crash reports and statistics", hy: "Խափանումների հաշվետվություններ և վիճակագրություն", ko: "오류 보고서와 통계", ja: "クラッシュレポートと統計"),
            steps: [
                GuideText(ru: "Настройки → «Приватность» → «Сбои и статистика»: два отдельных переключателя, по умолчанию выключены.", en: "Settings → “Privacy” → “Crashes and statistics”: two separate switches, off by default.", hy: "Կարգավորումներ → «Գաղտնիություն» → «Խափանումներ և վիճակագրություն»՝ երկու առանձին անջատիչ, լռելյայն անջատված։", ko: "설정 → ‘개인정보 보호’ → ‘오류 및 통계’: 스위치가 따로 두 개 있고, 기본값은 꺼짐이에요.", ja: "設定 →「プライバシー」→「クラッシュと統計」：2つの別々のスイッチがあり、初期設定はオフです。"),
                GuideText(ru: "Отчёт о сбое — что сломалось и где в коде, без ваших записей и переписки.", en: "A crash report says what broke and where in the code — without your posts or chats.", hy: "Խափանման հաշվետվությունը ցույց է տալիս՝ ինչ է խափանվել և որտեղ կոդում, առանց ձեր գրառումների և նամակագրության։", ko: "오류 보고서에는 무엇이 코드 어디에서 고장 났는지만 담겨요. 게시물이나 채팅 내용은 없어요.", ja: "クラッシュレポートには、何がコードのどこで壊れたかだけが含まれます。投稿やチャットの内容は含まれません。"),
                GuideText(ru: "Статистика — раз в день счётчики вроде «опубликовано записей: 3», без текстов.", en: "Statistics — once a day, counters like “posts published: 3”, no texts.", hy: "Վիճակագրություն՝ օրը մեկ հաշվիչներ, օրինակ՝ «հրապարակված գրառումներ՝ 3», առանց տեքստերի։", ko: "통계: 하루 한 번 ‘게시한 게시물: 3’ 같은 숫자만 보내요. 텍스트는 없어요.", ja: "統計：1日1回、「公開した投稿：3」のような数だけを送ります。テキストは含まれません。"),
            ],
            tip: nil, action: .privacy
        ))
        topics.append(GuideTopic(
            id: "report", title: GuideText(ru: "Пожаловаться", en: "Reporting", hy: "Բողոքել", ko: "신고하기", ja: "報告する"),
            steps: [
                GuideText(ru: "«Пожаловаться» есть у записи, комментария, ролика, сообщения и человека.", en: "“Report” is available on posts, comments, videos, messages and people.", hy: "«Բողոքել» կոճակը կա գրառման, մեկնաբանության, տեսահոլովակի, հաղորդագրության և մարդու մոտ։", ko: "‘신고’는 게시물, 댓글, 동영상, 메시지, 사람에게 있어요.", ja: "「報告」は投稿、コメント、動画、メッセージ、ユーザーにあります。"),
                GuideText(ru: "Выберите причину и при желании добавьте пару слов и блокировку.", en: "Pick a reason, and optionally add a note and block them.", hy: "Ընտրեք պատճառը և, ցանկության դեպքում, ավելացրեք մի քանի բառ և արգելափակում։", ko: "사유를 고르고, 원하면 짧은 메모를 남기거나 차단도 함께 할 수 있어요.", ja: "理由を選び、必要ならひとことメモを添えたり、ブロックしたりできます。"),
                GuideText(ru: "У вас это сразу скрывается, жалоба уходит модераторам.", en: "It’s hidden for you right away, and the report goes to moderators.", hy: "Ձեզ մոտ այն անմիջապես թաքցվում է, իսկ բողոքն ուղարկվում է մոդերատորներին։", ko: "내 화면에서는 바로 숨겨지고, 신고는 운영팀에 전달돼요.", ja: "あなたの画面ではすぐに非表示になり、報告はモデレーターに届きます。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "hidden-words", title: GuideText(ru: "Скрытые слова и фильтр", en: "Hidden words and filter", hy: "Թաքցված բառեր և զտիչ", ko: "숨길 단어와 필터", ja: "非表示ワードとフィルター"),
            steps: [
                GuideText(ru: "Приватность → «Скрытые слова и фильтр»: добавьте слова — комментарии к вашим записям и сообщения с ними свернутся.", en: "Privacy → “Hidden words and filter”: add words — comments on your posts and messages containing them get collapsed.", hy: "Գաղտնիություն → «Թաքցված բառեր և զտիչ»․ ավելացրեք բառեր — դրանցով մեկնաբանություններն ու հաղորդագրությունները կծալվեն։", ko: "개인정보 보호 → ‘숨긴 단어 및 필터’: 단어를 추가하면 그 단어가 들어간 내 게시물의 댓글과 메시지가 접혀요.", ja: "プライバシー →「非表示ワードとフィルター」：ワードを追加すると、それを含む自分の投稿へのコメントやメッセージが折りたたまれます。"),
                GuideText(ru: "Там же — «Скрывать оскорбления» и «Скрывать спам». Свёрнутое можно открыть: «Показать».", en: "There you'll also find “Hide insults” and “Hide spam”. Collapsed items can be opened: “Show”.", hy: "Այնտեղ են նաև «Թաքցնել վիրավորանքները» և «Թաքցնել սպամը»։ Ծալվածը կարելի է բացել՝ «Ցույց տալ»։", ko: "‘욕설 숨기기’와 ‘스팸 숨기기’도 여기 있어요. 접힌 내용은 ‘보기’로 열 수 있어요.", ja: "「暴言を非表示」と「スパムを非表示」もここにあります。折りたたまれた内容は「表示」で開けます。"),
                GuideText(ru: "Свою запись можно закрыть от комментариев: в обсуждении — «Выключить комментарии».", en: "You can close your own post to comments: “Turn off comments” in the discussion.", hy: "Ձեր գրառումը կարելի է փակել մեկնաբանություններից՝ քննարկման մեջ «Անջատել մեկնաբանությունները»։", ko: "내 게시물은 댓글을 막을 수 있어요: 댓글 화면에서 ‘댓글 끄기’를 누르세요.", ja: "自分の投稿はコメントを受け付けないようにできます：コメント画面で「コメントをオフ」をタップします。"),
            ],
            tip: nil, action: .privacy
        ))
        topics.append(GuideTopic(
            id: "block", title: GuideText(ru: "Чёрный список", en: "Blocking", hy: "Սև ցուցակ", ko: "차단 목록", ja: "ブロックリスト"),
            steps: [
                GuideText(ru: "«⋯» на странице человека → «Заблокировать».", en: "“⋯” on a person’s page → “Block”.", hy: "«⋯» մարդու էջում → «Արգելափակել»։", ko: "상대 페이지의 ‘⋯’ → ‘차단’.", ja: "相手のページの「⋯」→「ブロック」。"),
                GuideText(ru: "Его записи, комментарии и сообщения больше не видны, писать ему нельзя.", en: "Their posts, comments and messages disappear, and you can’t message each other.", hy: "Նրա գրառումները, մեկնաբանությունները և հաղորդագրություններն այլևս չեն երևում, և նրան գրել հնարավոր չէ։", ko: "상대의 게시물, 댓글, 메시지가 더 이상 보이지 않고, 서로 메시지를 보낼 수 없어요.", ja: "相手の投稿、コメント、メッセージが表示されなくなり、お互いにメッセージを送れなくなります。"),
                GuideText(ru: "Разблокировать — в настройках, «Чёрный список».", en: "Unblock in Settings → “Blocked”.", hy: "Արգելաբացել կարող եք կարգավորումներում՝ «Սև ցուցակ»։", ko: "차단 해제는 설정 → ‘차단 목록’에서 할 수 있어요.", ja: "ブロック解除は設定 →「ブロックリスト」からできます。"),
            ],
            tip: nil, action: .blacklist
        ))
        topics.append(GuideTopic(
            id: "password", title: GuideText(ru: "Пароль, восстановление и удаление аккаунта", en: "Password, recovery and deleting your account", hy: "Գաղտնաբառ, վերականգնում և հաշվի ջնջում", ko: "비밀번호, 계정 복구와 삭제", ja: "パスワード、アカウントの復元と削除"),
            steps: [
                GuideText(ru: "Настройки → «Безопасность»: сменить пароль.", en: "Settings → “Security”: change your password.", hy: "Կարգավորումներ → «Անվտանգություն»՝ փոխել գաղտնաբառը։", ko: "설정 → ‘보안’: 비밀번호 변경.", ja: "設定 →「セキュリティ」：パスワードの変更。"),
                GuideText(ru: "Там же — коды восстановления (новые — по паролю) и почта: подтвердите её кодом из письма.", en: "Also there: recovery codes (new ones need your password) and email — confirm it with the code from the message.", hy: "Այնտեղ են նաև վերականգնման կոդերը (նորերը՝ գաղտնաբառով) և էլ. փոստը՝ հաստատեք այն նամակի կոդով։", ko: "복구 코드(새 코드는 비밀번호 필요)와 이메일도 여기 있어요. 이메일은 메일로 받은 코드로 인증하세요.", ja: "復元コード（新しいコードの発行にはパスワードが必要）とメールもここにあります。メールは届いたコードで認証してください。"),
                GuideText(ru: "И удалить аккаунт: всё ваше будет стёрто с телефона без возврата.", en: "And delete your account: everything of yours is erased from the phone for good.", hy: "Եվ ջնջել հաշիվը․ ձեր ամբողջ տվյալներն անվերադարձ կջնջվեն հեռախոսից։", ko: "계정 삭제도 여기서 해요. 내 모든 데이터가 휴대폰에서 영구히 지워져요.", ja: "アカウントの削除もここからです。あなたのデータはすべてスマホから完全に消去されます。"),
            ],
            tip: nil, action: .security
        ))
        topics.append(GuideTopic(
            id: "devices", title: GuideText(ru: "Мои устройства", en: "My devices", hy: "Իմ սարքերը", ko: "내 기기", ja: "マイデバイス"),
            steps: [
                GuideText(ru: "Настройки → «Безопасность» → «Устройства»: где вы вошли и когда там были в последний раз.", en: "Settings → Security → “Devices”: where you're signed in and when each was last active.", hy: "Կարգավորումներ → «Անվտանգություն» → «Սարքեր»՝ որտեղ եք մուտք գործել և երբ եք վերջին անգամ եղել։", ko: "설정 → ‘보안’ → ‘기기’: 로그인한 곳과 각 기기의 마지막 사용 시간을 볼 수 있어요.", ja: "設定 →「セキュリティ」→「デバイス」：ログイン中の場所と、それぞれの最終利用日時を確認できます。"),
                GuideText(ru: "«Выйти» у чужого устройства или «Выйти на всех, кроме этого» — если что-то не узнаёте.", en: "“Sign out” on a device you don't recognize, or “Sign out everywhere else”.", hy: "«Դուրս գալ» անծանոթ սարքից կամ «Դուրս գալ բոլոր մյուսներից»։", ko: "모르는 기기가 있으면 ‘로그아웃’을 누르거나 ‘다른 모든 기기에서 로그아웃’을 누르세요.", ja: "心当たりのないデバイスがあれば「ログアウト」か「他の端末からログアウト」をタップしてください。"),
            ],
            tip: GuideText(ru: "Профиль и настройки приватности одинаковые на всех ваших телефонах.", en: "Your profile and privacy settings are the same on all your phones.", hy: "Պրոֆիլը և գաղտնիության կարգավորումները նույնն են ձեր բոլոր հեռախոսներում։", ko: "프로필과 개인정보 보호 설정은 내 모든 휴대폰에서 같아요.", ja: "プロフィールとプライバシー設定は、あなたのすべてのスマホで共通です。"), action: .security
        ))
        topics.append(GuideTopic(
            id: "docs", title: GuideText(ru: "Документы", en: "Documents", hy: "Փաստաթղթեր", ko: "문서", ja: "ドキュメント"),
            steps: [
                GuideText(ru: "Соглашение, политика конфиденциальности, согласие на обработку, правила сообщества — в настройках, «Документы».", en: "Terms, privacy policy, data consent and community rules are in Settings → “Documents”.", hy: "Համաձայնագիրը, գաղտնիության քաղաքականությունը, մշակման համաձայնությունը, համայնքի կանոնները՝ կարգավորումներում, «Փաստաթղթեր»։", ko: "이용약관, 개인정보 처리방침, 개인정보 처리 동의, 커뮤니티 규칙은 설정 → ‘문서’에 있어요.", ja: "利用規約、プライバシーポリシー、個人情報の取り扱いへの同意、コミュニティルールは設定 →「ドキュメント」にあります。"),
                GuideText(ru: "Когда документы меняются, Memory попросит принять новую версию.", en: "When documents change, Memory asks you to accept the new version.", hy: "Երբ փաստաթղթերը փոխվում են, Memory-ն կխնդրի ընդունել նոր տարբերակը։", ko: "문서가 바뀌면 Memory가 새 버전에 동의해 달라고 요청해요.", ja: "ドキュメントが変更されると、Memoryから新しいバージョンへの同意をお願いします。"),
            ],
            tip: nil, action: .legal
        ))
        return GuideChapter(id: "privacy", emoji: "🛡",
                            title: GuideText(ru: "Приватность и безопасность", en: "Privacy and safety", hy: "Գաղտնիություն և անվտանգություն", ko: "개인정보 보호와 안전", ja: "プライバシーと安全"),
                            lead: GuideText(ru: "Кто что видит, жалобы, блокировка, пароль", en: "Who sees what, reports, blocking, password", hy: "Ով ինչ է տեսնում, բողոքներ, արգելափակում, գաղտնաբառ", ko: "공개 범위, 신고, 차단, 비밀번호", ja: "公開範囲、報告、ブロック、パスワード"),
                            topics: topics)
    }

    private static func chapter10() -> GuideChapter {
        var topics: [GuideTopic] = []
        topics.append(GuideTopic(
            id: "open", title: GuideText(ru: "Где настройки", en: "Where settings are", hy: "Որտեղ են կարգավորումները", ko: "설정 위치", ja: "設定の場所"),
            steps: [
                GuideText(ru: "Профиль → шестерёнка вверху.", en: "Profile → the gear at the top.", hy: "Պրոֆիլ → ատամնանիվը վերևում։", ko: "프로필 → 상단의 톱니바퀴.", ja: "プロフィール → 上部の歯車。"),
            ],
            tip: nil, action: .settings
        ))
        topics.append(GuideTopic(
            id: "notify", title: GuideText(ru: "Уведомления и звуки", en: "Notifications and sounds", hy: "Ծանուցումներ և ձայներ", ko: "알림과 사운드", ja: "通知とサウンド"),
            steps: [
                GuideText(ru: "Включайте и выключайте: сообщения, PRISM друзей, «нравится», группы, друзья, итоги.", en: "Toggle messages, friends’ PRISM, likes, groups, friends and recaps.", hy: "Միացրեք և անջատեք՝ հաղորդագրություններ, ընկերների PRISM, «հավանումներ», խմբեր, ընկերներ, ամփոփումներ։", ko: "메시지, 친구의 PRISM, 좋아요, 그룹, 친구, 돌아보기 알림을 켜고 끌 수 있어요.", ja: "メッセージ、友達のPRISM、いいね、グループ、友達、振り返りの通知をオン・オフできます。"),
                GuideText(ru: "У каждого вида — свой звук: кристалл, звёздная пыль, комета, луна, призма…", en: "Each kind has its own sound: crystal, stardust, comet, moon, prism…", hy: "Յուրաքանչյուր տեսակ ունի իր ձայնը՝ բյուրեղ, աստղափոշի, գիսաստղ, լուսին, պրիզմա…", ko: "종류마다 사운드가 달라요: 크리스털, 별가루, 혜성, 달, 프리즘…", ja: "種類ごとにサウンドがあります：クリスタル、星くず、彗星、月、プリズム…"),
            ],
            tip: nil, action: .sounds
        ))
        topics.append(GuideTopic(
            id: "text", title: GuideText(ru: "Язык и размер текста", en: "Language and text size", hy: "Լեզու և տեքստի չափ", ko: "언어와 글자 크기", ja: "言語と文字サイズ"),
            steps: [
                GuideText(ru: "Язык: как в системе, русский, English, Հայերեն, 한국어 или 日本語 — меняется сразу.", en: "Language: system, Russian, English, Armenian, Korean or Japanese — it switches instantly.", hy: "Լեզու՝ ինչպես համակարգում, ռուսերեն, English, հայերեն, 한국어 կամ 日本語․ փոխվում է անմիջապես։", ko: "언어: 시스템 설정, 러시아어, 영어, 아르메니아어, 한국어, 일본어 — 바로 바뀌어요.", ja: "言語：システム設定、ロシア語、英語、アルメニア語、韓国語、日本語 — すぐに切り替わります。"),
                GuideText(ru: "Размер текста — от мелкого до огромного.", en: "Text size — from small to huge.", hy: "Տեքստի չափ՝ մանրից մինչև հսկայական։", ko: "글자 크기: 작게부터 아주 크게까지.", ja: "文字サイズ：小から特大まで。"),
            ],
            tip: GuideText(ru: "Язык и размер текста хранятся на телефоне, остальное — в аккаунте.", en: "Language and text size are stored on the phone; everything else belongs to the account.", hy: "Լեզուն և տեքստի չափը պահվում են հեռախոսում, մնացածը՝ հաշվում։", ko: "언어와 글자 크기는 휴대폰에 저장되고, 나머지는 계정에 저장돼요.", ja: "言語と文字サイズはスマホに、それ以外はアカウントに保存されます。"), action: .language
        ))
        topics.append(GuideTopic(
            id: "theme", title: GuideText(ru: "Светлая и тёмная тема", en: "Light and dark theme", hy: "Բաց և մուգ թեմա", ko: "라이트 모드와 다크 모드", ja: "ライトテーマとダークテーマ"),
            steps: [
                GuideText(ru: "Настройки → «Оформление»: «Как в системе», «Тёмное» или «Светлое».", en: "Settings → “Look”: “System default”, “Dark” or “Light”.", hy: "Կարգավորումներ → «Տեսք»՝ «Ինչպես համակարգում», «Մուգ» կամ «Բաց»։", ko: "설정 → ‘테마’: ‘시스템 설정’, ‘어둡게’ 또는 ‘밝게’.", ja: "設定 →「外観」：「システム設定」「ダーク」または「ライト」。"),
            ],
            tip: GuideText(ru: "PRISM, эфиры, звонки, истории и фото на весь экран всегда тёмные — так лучше видно.", en: "PRISM, live streams, calls, stories and full-screen photos are always dark — they look better that way.", hy: "PRISM-ը, եթերները, զանգերը, պատմությունները և լիաէկրան լուսանկարները միշտ մուգ են՝ այդպես ավելի լավ է երևում։", ko: "PRISM, 라이브, 통화, 스토리, 전체 화면 사진은 항상 어두운 화면이에요. 그래야 더 잘 보여요.", ja: "PRISM、ライブ、通話、ストーリー、全画面の写真は常にダーク表示です。そのほうが見やすいからです。"), action: .settings
        ))
        topics.append(GuideTopic(
            id: "network", title: GuideText(ru: "Данные и сеть", en: "Data and network", hy: "Տվյալներ և ցանց", ko: "데이터와 네트워크", ja: "データとネットワーク"),
            steps: [
                GuideText(ru: "Настройки → «Данные и сеть»: качество фото и видео при отправке — «Стандартное», «Экономия трафика» или «Оригинал по Wi‑Fi».", en: "Settings → “Data and network”: photo and video quality when sending — “Standard”, “Data saver” or “Original on Wi‑Fi”.", hy: "Կարգավորումներ → «Տվյալներ և ցանց»՝ լուսանկարների և տեսանյութերի որակը ուղարկելիս՝ «Ստանդարտ», «Թրաֆիկի խնայում» կամ «Բնօրինակ Wi‑Fi-ով»։", ko: "설정 → ‘데이터 및 네트워크’: 사진·동영상 전송 화질 — ‘표준’, ‘데이터 절약’ 또는 ‘Wi‑Fi에서 원본’.", ja: "設定 →「データとネットワーク」：写真・動画の送信画質 —「標準」「データセーバー」または「Wi‑Fiでオリジナル」。"),
                GuideText(ru: "Там же — загрузки: пауза, продолжить, отменить; и сколько места занимает сохранённое для офлайна.", en: "There you'll also find uploads — pause, resume, cancel — and how much space offline content takes.", hy: "Այնտեղ են նաև վերբեռնումները՝ դադար, շարունակել, չեղարկել, և որքան տեղ է զբաղեցնում անցանցի համար պահպանվածը։", ko: "업로드(일시정지, 계속, 취소)와 오프라인용으로 저장한 콘텐츠가 차지하는 공간도 여기 있어요.", ja: "アップロード（一時停止、再開、キャンセル）と、オフライン用に保存したデータの容量もここで確認できます。"),
                GuideText(ru: "Закрыли приложение — фото и видео догрузятся и отправятся сами, когда будет сеть.", en: "Closed the app? Photos and videos keep uploading and send themselves once there's a network.", hy: "Փակե՞լ եք հավելվածը — լուսանկարներն ու տեսանյութերը կվերբեռնվեն և կուղարկվեն ինքնուրույն, երբ ցանց լինի։", ko: "앱을 닫아도 사진과 동영상은 계속 업로드되고, 네트워크가 연결되면 자동으로 전송돼요.", ja: "アプリを閉じても、写真や動画はアップロードが続き、ネットにつながると自動で送信されます。"),
            ],
            tip: GuideText(ru: "Оборвалась связь — загрузка продолжится с того же места, даже после перезапуска.", en: "Connection dropped? The upload resumes from the same place, even after a restart.", hy: "Կապը կտրվե՞ց։ Վերբեռնումը կշարունակվի նույն տեղից, նույնիսկ վերագործարկումից հետո։", ko: "연결이 끊겨도 업로드는 멈춘 곳부터 이어져요. 다시 시작해도 마찬가지예요.", ja: "接続が切れても、アップロードは途中から再開されます。再起動後も同じです。"), action: .settings
        ))
        topics.append(GuideTopic(
            id: "screen-reader", title: GuideText(ru: "Экранный диктор", en: "Screen reader", hy: "Էկրանի ընթերցիչ", ko: "스크린 리더", ja: "スクリーンリーダー"),
            steps: [
                GuideText(ru: "Memory работает с TalkBack на Android и VoiceOver на iPhone: у кнопок-значков есть названия.", en: "Memory works with TalkBack on Android and VoiceOver on iPhone: icon buttons have names.", hy: "Memory-ն աշխատում է TalkBack-ի (Android) և VoiceOver-ի (iPhone) հետ՝ պատկերակ-կոճակներն ունեն անուններ։", ko: "Memory는 Android의 TalkBack과 iPhone의 VoiceOver를 지원해요. 아이콘 버튼에도 이름이 있어요.", ja: "MemoryはAndroidのTalkBackとiPhoneのVoiceOverに対応しています。アイコンボタンにも名前があります。"),
                GuideText(ru: "Карточки записей читаются целиком, «нравится» и комментарии — с числом, переключатели — со словами «вкл.» и «выкл.».", en: "Post cards are read as a whole, likes and comments with their counts, switches as on or off.", hy: "Գրառումների քարտերը կարդացվում են ամբողջությամբ, հավանումներն ու մեկնաբանությունները՝ թվով, անջատիչները՝ միացված/անջատված։", ko: "게시물 카드는 한 번에 읽히고, 좋아요와 댓글은 개수와 함께, 스위치는 ‘켜짐’, ‘꺼짐’으로 읽혀요.", ja: "投稿カードはまとめて読み上げられ、いいねとコメントは数と一緒に、スイッチは「オン」「オフ」で読み上げられます。"),
                GuideText(ru: "Размер текста — Настройки → «Размер текста».", en: "Text size — Settings → “Text size”.", hy: "Տեքստի չափը՝ Կարգավորումներ → «Տեքստի չափը»։", ko: "글자 크기: 설정 → ‘글자 크기’.", ja: "文字サイズ：設定 →「文字サイズ」。"),
            ],
            tip: nil, action: .language
        ))
        topics.append(GuideTopic(
            id: "ideas", title: GuideText(ru: "Идеи и ошибки", en: "Ideas and bugs", hy: "Գաղափարներ և սխալներ", ko: "아이디어와 오류", ja: "アイデアと不具合"),
            steps: [
                GuideText(ru: "Настройки → «Друзья и идеи»: «Предложить идею» или «Сообщить об ошибке».", en: "Settings → “Friends & ideas”: “Suggest an idea” or “Report a bug”.", hy: "Կարգավորումներ → «Ընկերներ և գաղափարներ»՝ «Առաջարկել գաղափար» կամ «Հայտնել սխալի մասին»։", ko: "설정 → ‘친구와 아이디어’: ‘아이디어 제안’ 또는 ‘오류 신고’.", ja: "設定 →「友達とアイデア」：「アイデアを提案」または「不具合を報告」。"),
            ],
            tip: nil, action: .growth
        ))
        topics.append(GuideTopic(
            id: "logout", title: GuideText(ru: "Выйти", en: "Signing out", hy: "Դուրս գալ", ko: "로그아웃", ja: "ログアウト"),
            steps: [
                GuideText(ru: "Последняя строка настроек. Записи и переписка останутся на телефоне и вернутся, когда вы войдёте снова.", en: "The last row in settings. Your posts and chats stay on the phone and come back when you sign in again.", hy: "Կարգավորումների վերջին տողը։ Գրառումները և նամակագրությունը կմնան հեռախոսում և կվերադառնան, երբ նորից մուտք գործեք։", ko: "설정의 맨 아래 항목이에요. 게시물과 채팅은 휴대폰에 남아 있다가 다시 로그인하면 돌아와요.", ja: "設定のいちばん下の項目です。投稿とチャットはスマホに残り、再ログインすると元に戻ります。"),
            ],
            tip: nil, action: nil
        ))
        return GuideChapter(id: "settings", emoji: "⚙",
                            title: GuideText(ru: "Настройки", en: "Settings", hy: "Կարգավորումներ", ko: "설정", ja: "設定"),
                            lead: GuideText(ru: "Уведомления, звуки, язык, текст", en: "Notifications, sounds, language, text", hy: "Ծանուցումներ, ձայներ, լեզու, տեքստ", ko: "알림, 사운드, 언어, 텍스트", ja: "通知、サウンド、言語、テキスト"),
                            topics: topics)
    }

    private static func chapter11() -> GuideChapter {
        var topics: [GuideTopic] = []
        topics.append(GuideTopic(
            id: "where-data", title: GuideText(ru: "Где хранятся мои записи?", en: "Where are my posts stored?", hy: "Որտե՞ղ են պահվում իմ գրառումները", ko: "내 게시물은 어디에 저장되나요?", ja: "投稿はどこに保存されますか？"),
            steps: [
                GuideText(ru: "Пока на вашем телефоне — отдельно для каждого аккаунта. Они переживают перезапуск приложения.", en: "For now, on your phone — separately for each account. They survive app restarts.", hy: "Առայժմ՝ ձեր հեռախոսում, յուրաքանչյուր հաշվի համար առանձին։ Դրանք պահպանվում են հավելվածը վերագործարկելուց հետո։", ko: "지금은 휴대폰에 계정별로 따로 저장돼요. 앱을 다시 시작해도 남아 있어요.", ja: "今のところスマホに、アカウントごとに別々に保存されます。アプリを再起動しても消えません。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "offline", title: GuideText(ru: "Что работает без сети", en: "What works offline", hy: "Ինչ է աշխատում առանց ցանցի", ko: "오프라인에서 되는 기능", ja: "オフラインでできること"),
            steps: [
                GuideText(ru: "Лента, которую вы уже видели, открывается и без сети — сверху полоска «Нет сети».", en: "The feed you've already seen opens offline — a “No network” strip appears at the top.", hy: "Արդեն դիտված լրահոսը բացվում է նաև առանց ցանցի — վերևում «Ցանց չկա» շերտն է։", ko: "이미 본 피드는 오프라인에서도 열려요. 상단에 ‘네트워크 없음’ 표시가 나와요.", ja: "一度見たフィードはオフラインでも開けます。上部に「ネットワークなし」と表示されます。"),
                GuideText(ru: "Записи, «нравится» и сообщения можно отправлять как обычно: они встанут в очередь и уйдут сами, когда сеть появится.", en: "You can post, like and message as usual: everything queues up and sends itself once you're back online.", hy: "Կարող եք գրառել, հավանել և գրել ինչպես սովորաբար․ ամեն ինչ հերթագրվում է և ինքնուրույն ուղարկվում, երբ ցանցը հայտնվի։", ko: "게시물, 좋아요, 메시지는 평소처럼 보낼 수 있어요. 대기열에 쌓였다가 네트워크가 연결되면 자동으로 전송돼요.", ja: "投稿、いいね、メッセージはいつもどおり送れます。順番待ちになり、ネットにつながると自動で送信されます。"),
                GuideText(ru: "Пока не ушло — у записи «Ждёт сети», у сообщения 🕓.", en: "Until it's sent, a post shows “Waiting for network” and a message shows 🕓.", hy: "Մինչև ուղարկվելը գրառման մոտ գրված է «Սպասում է ցանցին», հաղորդագրության մոտ՝ 🕓։", ko: "전송 전에는 게시물에 ‘네트워크 대기 중’, 메시지에 🕓가 표시돼요.", ja: "送信されるまで、投稿には「ネットワーク待ち」、メッセージには🕓が表示されます。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "forgot", title: GuideText(ru: "Я забыл пароль", en: "I forgot my password", hy: "Մոռացել եմ գաղտնաբառը", ko: "비밀번호를 잊어버렸어요", ja: "パスワードを忘れました"),
            steps: [
                GuideText(ru: "На экране входа — «Забыли пароль?».", en: "On the sign-in screen tap “Forgot password?”.", hy: "Մուտքի էկրանին սեղմեք «Մոռացե՞լ եք գաղտնաբառը»։", ko: "로그인 화면에서 ‘비밀번호를 잊으셨나요?’를 누르세요.", ja: "ログイン画面で「パスワードをお忘れですか？」をタップします。"),
                GuideText(ru: "Введите логин и один из кодов восстановления, которые вы сохранили при регистрации, — и новый пароль.", en: "Enter your login, one of the recovery codes you saved when signing up, and a new password.", hy: "Մուտքագրեք մուտքանունը, գրանցվելիս պահպանած վերականգնման կոդերից մեկը և նոր գաղտնաբառ։", ko: "아이디, 가입할 때 저장한 복구 코드 중 하나, 새 비밀번호를 입력하세요.", ja: "ログインID、登録時に保存した復元コードのいずれか、新しいパスワードを入力します。"),
                GuideText(ru: "Нет кодов — «Письмо на почту», если вы подтвердили почту в «Безопасности».", en: "No codes? Choose “Email” if you confirmed your email in Security.", hy: "Կոդեր չկա՞ն — ընտրեք «Նամակ էլ. փոստին», եթե հաստատել եք էլ. փոստը «Անվտանգություն» բաժնում։", ko: "코드가 없다면? ‘보안’에서 이메일을 인증했다면 ‘이메일’을 선택하세요.", ja: "コードがない場合は、「セキュリティ」でメールを認証済みなら「メール」を選びます。"),
            ],
            tip: GuideText(ru: "Каждый код работает один раз. Новые коды — в «Безопасности».", en: "Each code works once. New codes are in Security.", hy: "Յուրաքանչյուր կոդ աշխատում է մեկ անգամ։ Նոր կոդերը՝ «Անվտանգություն» բաժնում։", ko: "코드는 한 번씩만 쓸 수 있어요. 새 코드는 ‘보안’에서 받을 수 있어요.", ja: "各コードは1回だけ使えます。新しいコードは「セキュリティ」で発行できます。"), action: nil
        ))
        topics.append(GuideTopic(
            id: "no-posts", title: GuideText(ru: "Почему я не вижу записи человека?", en: "Why can’t I see someone’s posts?", hy: "Ինչո՞ւ չեմ տեսնում մարդու գրառումները", ko: "왜 상대의 게시물이 안 보이나요?", ja: "相手の投稿が見られないのはなぜですか？"),
            steps: [
                GuideText(ru: "У него закрытый профиль — добавьте его в друзья.", en: "Their profile is private — add them as a friend.", hy: "Նրա պրոֆիլը փակ է․ ավելացրեք նրան ընկերներին։", ko: "비공개 프로필이에요. 친구로 추가해 보세요.", ja: "非公開プロフィールです。友達に追加してみてください。"),
                GuideText(ru: "Или он в вашем чёрном списке — проверьте настройки.", en: "Or they’re on your block list — check your settings.", hy: "Կամ նա ձեր սև ցուցակում է․ ստուգեք կարգավորումները։", ko: "또는 내 차단 목록에 있을 수 있어요. 설정을 확인해 보세요.", ja: "または、あなたのブロックリストに入っているかもしれません。設定を確認してください。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "gif-search", title: GuideText(ru: "Не работает поиск гифок", en: "GIF search doesn’t work", hy: "GIF-երի որոնումը չի աշխատում", ko: "GIF 검색이 안 돼요", ja: "GIF検索が使えません"),
            steps: [
                GuideText(ru: "Поиску нужен интернет. Встроенные гифки, недавние и свои из галереи работают и без него.", en: "Search needs the internet. Built-in, recent and gallery GIFs work offline.", hy: "Որոնման համար անհրաժեշտ է ինտերնետ։ Ներկառուցված, վերջին և պատկերասրահից ձեր GIF-երն աշխատում են նաև առանց դրա։", ko: "검색에는 인터넷이 필요해요. 기본 GIF, 최근 GIF, 갤러리의 내 GIF는 오프라인에서도 쓸 수 있어요.", ja: "検索にはインターネットが必要です。内蔵GIF、最近使ったGIF、ギャラリーのGIFはオフラインでも使えます。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "pay", title: GuideText(ru: "Как оплатить товар из витрины?", en: "How do I pay for a product?", hy: "Ինչպե՞ս վճարել ցուցափեղկի ապրանքի համար", ko: "쇼케이스 상품은 어떻게 결제하나요?", ja: "ショーケースの商品はどうやって支払いますか？"),
            steps: [
                GuideText(ru: "Внутри Memory оплаты нет. Напишите продавцу или купите на его сайте.", en: "There is no payment inside Memory. Message the seller or buy on their website.", hy: "Memory-ում վճարում չկա։ Գրեք վաճառողին կամ գնեք նրա կայքում։", ko: "Memory 안에서는 결제가 없어요. 판매자에게 메시지를 보내거나 판매자 사이트에서 구매하세요.", ja: "Memory内での決済はありません。出品者にメッセージを送るか、出品者のサイトで購入してください。"),
            ],
            tip: nil, action: nil
        ))
        topics.append(GuideTopic(
            id: "plus-free", title: GuideText(ru: "Что останется бесплатным?", en: "What stays free?", hy: "Ի՞նչն է մնալու անվճար", ko: "무료로 남는 건 뭔가요?", ja: "無料のまま使えるものは？"),
            steps: [
                GuideText(ru: "Всё общение и безопасность: лента, истории, PRISM, чаты, голосовые, друзья, группы, покупки в витринах, приватность, жалобы и удаление аккаунта.", en: "All communication and safety: feed, stories, PRISM, chats, voice notes, friends, groups, buying from shops, privacy, reports and account deletion.", hy: "Ամբողջ հաղորդակցությունը և անվտանգությունը՝ լրահոս, պատմություններ, PRISM, զրույցներ, ձայնային հաղորդագրություններ, ընկերներ, խմբեր, գնումներ ցուցափեղկերից, գաղտնիություն, բողոքներ և հաշվի ջնջում։", ko: "모든 소통과 안전 기능: 피드, 스토리, PRISM, 채팅, 음성 메시지, 친구, 그룹, 쇼케이스 구매, 개인정보 보호, 신고, 계정 삭제.", ja: "コミュニケーションと安全に関わるすべて：フィード、ストーリー、PRISM、チャット、ボイスメッセージ、友達、グループ、ショーケースでの購入、プライバシー、報告、アカウント削除。"),
            ],
            tip: nil, action: .premium
        ))
        topics.append(GuideTopic(
            id: "guide-again", title: GuideText(ru: "Как снова найти этот гид?", en: "How do I find this guide again?", hy: "Ինչպե՞ս կրկին գտնել այս ուղեցույցը", ko: "이 가이드는 어디서 다시 볼 수 있나요?", ja: "このガイドはどこで見られますか？"),
            steps: [
                GuideText(ru: "Профиль → шестерёнка → «Гид по Memory».", en: "Profile → gear → “Memory guide”.", hy: "Պրոֆիլ → ատամնանիվ → «Memory ուղեցույց»։", ko: "프로필 → 톱니바퀴 → ‘Memory 가이드’.", ja: "プロフィール → 歯車 →「Memory ガイド」。"),
            ],
            tip: nil, action: nil
        ))
        return GuideChapter(id: "faq", emoji: "❓",
                            title: GuideText(ru: "Частые вопросы", en: "FAQ", hy: "Հաճախ տրվող հարցեր", ko: "자주 묻는 질문", ja: "よくある質問"),
                            lead: GuideText(ru: "Короткие ответы", en: "Short answers", hy: "Կարճ պատասխաններ", ko: "짧은 답변", ja: "かんたんな回答"),
                            topics: topics)
    }
}
