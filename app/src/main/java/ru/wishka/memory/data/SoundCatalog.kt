// Сгенерировано scripts/make_sounds.py из scripts/sounds/catalog.py — не править руками.
package ru.wishka.memory.data

import ru.wishka.memory.i18n.L10n

/** Стили звуков — разделы в выборе звука. */
enum class SoundStyle(val id: String, private val ru: String, private val en: String, private val hy: String, private val ko: String, private val ja: String) {
    Glass("glass", "Стекло 2.0", "Glass", "Ապակի", "유리", "ガラス"),
    Wood("wood", "Маримба и калимба", "Marimba & kalimba", "Մարիմբա և կալիմբա", "마림바와 칼림바", "マリンバとカリンバ"),
    Pop("pop", "Поп и пузыри", "Pops & bubbles", "Փոփ և պղպջակներ", "팝과 버블", "ポップとバブル"),
    Keys("keys", "Электропиано и лоу-фай", "Keys & lo-fi", "Էլեկտրադաշնամուր և լո-ֆայ", "키보드와 로파이", "キーボードとローファイ"),
    Synth("synth", "Синт", "Synth", "Սինթ", "신스", "シンセ"),
    Ambient("ambient", "Амбиент", "Ambient", "Էմբիենթ", "앰비언트", "アンビエント"),
    EightBit("8bit", "8-бит", "8-bit", "8-բիթ", "8비트", "8ビット"),
    Minimal("minimal", "Минимал", "Minimal", "Մինիմալ", "미니멀", "ミニマル"),
    Nature("nature", "Природа", "Nature", "Բնություն", "자연", "自然"),
    Phone("phone", "Телефон", "Phone", "Հեռախոս", "휴대폰", "端末"),
    ;

    val title: String get() = when {
        L10n.english -> en
        L10n.armenian -> hy
        L10n.korean -> ko
        L10n.japanese -> ja
        else -> ru
    }
}

/**
 * Звуки уведомлений Memory. Файлы — res/raw/snd_<id>.ogg. free — доступен
 * без Memory+ (звук по умолчанию для вида доступен всегда).
 */
enum class NotifySound(val id: String, private val ru: String, private val en: String, private val hy: String, private val ko: String, private val ja: String, val style: SoundStyle, val free: Boolean) {
    Crystal("crystal", "Кристалл", "Crystal", "Բյուրեղ", "크리스털", "クリスタル", SoundStyle.Glass, true),
    Stardust("stardust", "Звёздная пыль", "Stardust", "Աստղափոշի", "별가루", "星くず", SoundStyle.Glass, false),
    Moon("moon", "Луна", "Moon", "Լուսին", "달", "月", SoundStyle.Glass, false),
    Prism("prism", "Призма", "Prism", "Պրիզմա", "프리즘", "プリズム", SoundStyle.Glass, false),
    Droplet("droplet", "Капля света", "Light drop", "Լույսի կաթիլ", "빛방울", "光のしずく", SoundStyle.Glass, true),
    Marimba("marimba", "Маримба", "Marimba", "Մարիմբա", "마림바", "マリンバ", SoundStyle.Wood, true),
    Marimba3("marimba3", "Маримба: три ноты", "Marimba trio", "Մարիմբա․ երեք նոտա", "마림바: 세 음", "マリンバ：3音", SoundStyle.Wood, false),
    Kalimba("kalimba", "Калимба", "Kalimba", "Կալիմբա", "칼림바", "カリンバ", SoundStyle.Wood, false),
    Vibes("vibes", "Вибрафон", "Vibes", "Վիբրաֆոն", "비브라폰", "ビブラフォン", SoundStyle.Wood, false),
    Bamboo("bamboo", "Бамбук", "Bamboo", "Բամբուկ", "대나무", "竹", SoundStyle.Wood, true),
    Pop("pop", "Поп", "Pop", "Փոփ", "팝", "ポップ", SoundStyle.Pop, true),
    Bubble("bubble", "Пузырь", "Bubble", "Պղպջակ", "버블", "バブル", SoundStyle.Pop, true),
    Bloop("bloop", "Блуп-блуп", "Bloop", "Բլուպ-բլուպ", "뽀글뽀글", "ぷくぷく", SoundStyle.Pop, false),
    Taptap("taptap", "Тап-тап", "Tap-tap", "Թափ-թափ", "톡톡", "トントン", SoundStyle.Pop, false),
    Boing("boing", "Пружинка", "Spring", "Զսպանակ", "스프링", "ばね", SoundStyle.Pop, false),
    Swoosh("swoosh", "Отправлено", "Sent", "Ուղարկված է", "보냄", "送信済み", SoundStyle.Pop, false),
    Rhodes("rhodes", "Родес", "Rhodes", "Ռոդս", "로즈", "ローズ", SoundStyle.Keys, true),
    Lofi("lofi", "Лоу-фай", "Lo-fi", "Լո-ֆայ", "로파이", "ローファイ", SoundStyle.Keys, false),
    Jazz("jazz", "Джаз", "Jazz", "Ջազ", "재즈", "ジャズ", SoundStyle.Keys, true),
    Fmbell("fmbell", "Цифровой колокол", "Digital bell", "Թվային զանգ", "디지털 벨", "デジタルベル", SoundStyle.Keys, false),
    Spark("spark", "Искра", "Spark", "Կայծ", "불꽃", "火花", SoundStyle.Synth, false),
    Neon("neon", "Неон", "Neon", "Նեոն", "네온", "ネオン", SoundStyle.Synth, false),
    Pulse("pulse", "Пульс", "Pulse", "Զարկ", "펄스", "パルス", SoundStyle.Synth, true),
    Future("future", "Фьючер", "Future", "Ֆյուչեր", "퓨처", "フューチャー", SoundStyle.Synth, false),
    Glide("glide", "Скольжение", "Glide", "Սահք", "글라이드", "グライド", SoundStyle.Synth, true),
    Dawn("dawn", "Рассвет", "Dawn", "Արշալույս", "새벽", "夜明け", SoundStyle.Ambient, true),
    Aurora("aurora", "Сияние", "Aurora", "Բևեռափայլ", "오로라", "オーロラ", SoundStyle.Ambient, false),
    Deep("deep", "Глубина", "Deep", "Խորություն", "깊은 바다", "深海", SoundStyle.Ambient, false),
    Coin("coin", "Монетка", "Coin", "Մետաղադրամ", "동전", "コイン", SoundStyle.EightBit, true),
    Levelup("levelup", "Новый уровень", "Level up", "Նոր մակարդակ", "레벨 업", "レベルアップ", SoundStyle.EightBit, false),
    Powerup("powerup", "Бонус", "Power-up", "Բոնուս", "파워업", "パワーアップ", SoundStyle.EightBit, false),
    Pixel("pixel", "Пиксель", "Pixel", "Պիքսել", "픽셀", "ピクセル", SoundStyle.EightBit, false),
    Tick("tick", "Тик", "Tick", "Տիկ", "틱", "チック", SoundStyle.Minimal, true),
    Knock("knock", "Тук-тук", "Knock", "Թակ-թակ", "똑똑", "コンコン", SoundStyle.Minimal, false),
    Softtap("softtap", "Мягкий тап", "Soft tap", "Փափուկ հպում", "부드러운 탭", "ソフトタップ", SoundStyle.Minimal, false),
    Ping("ping", "Пинг", "Ping", "Պինգ", "핑", "ピン", SoundStyle.Minimal, true),
    Waterdrop("waterdrop", "Капля", "Water drop", "Կաթիլ", "물방울", "水滴", SoundStyle.Nature, true),
    Bird("bird", "Птичка", "Bird", "Թռչնակ", "작은 새", "小鳥", SoundStyle.Nature, true),
    Windchime("windchime", "Колокольчики ветра", "Wind chimes", "Քամու զանգակներ", "풍경", "ウィンドチャイム", SoundStyle.Nature, false),
    GuitarString("string", "Струна", "String", "Լար", "현", "弦", SoundStyle.Nature, false),
    Comet("comet", "Комета", "Comet", "Գիսաստղ", "혜성", "彗星", SoundStyle.Glass, false),
    Nebula("nebula", "Туманность", "Nebula", "Միգամածություն", "성운", "星雲", SoundStyle.Glass, false),
    Orbit("orbit", "Орбита", "Orbit", "Ուղեծիր", "궤도", "軌道", SoundStyle.Glass, false),
    Handpan("handpan", "Ханг", "Handpan", "Հանգ", "핸드팬", "ハンドパン", SoundStyle.Wood, false),
    Xylophone("xylophone", "Ксилофон", "Xylophone", "Քսիլոֆոն", "실로폰", "木琴", SoundStyle.Wood, false),
    Musicbox("musicbox", "Шкатулка", "Music box", "Երաժշտական տուփ", "오르골", "オルゴール", SoundStyle.Wood, false),
    Popchime("popchime", "Поп-звон", "Pop chime", "Փոփ-զանգ", "팝 차임", "ポップチャイム", SoundStyle.Pop, false),
    Celesta("celesta", "Челеста", "Celesta", "Չելեստա", "첼레스타", "チェレスタ", SoundStyle.Keys, false),
    Laser("laser", "Лазер", "Laser", "Լազեր", "레이저", "レーザー", SoundStyle.Synth, false),
    Wave("wave", "Волна", "Wave", "Ալիք", "파도", "波", SoundStyle.Synth, false),
    Space("space", "Космос", "Space", "Տիեզերք", "우주", "宇宙", SoundStyle.Ambient, false),
    Chipmsg("chipmsg", "Пиксельное сообщение", "Pixel message", "Պիքսելային հաղորդագրություն", "픽셀 메시지", "ピクセルメッセージ", SoundStyle.EightBit, false),
    Chest("chest", "Сундук", "Treasure", "Սնդուկ", "보물상자", "宝箱", SoundStyle.EightBit, false),
    Toggle("switch", "Переключатель", "Switch", "Անջատիչ", "스위치", "スイッチ", SoundStyle.Minimal, false),
    Ding("ding", "Дзынь", "Ding", "Զնգոց", "딩", "ディン", SoundStyle.Minimal, false),
    Cricket("cricket", "Сверчок", "Cricket", "Ծղրիդ", "귀뚜라미", "コオロギ", SoundStyle.Nature, false),
    Harp("harp", "Арфа", "Harp", "Տավիղ", "하프", "ハープ", SoundStyle.Nature, false),
    System("system", "Как в телефоне", "Phone default", "Ինչպես հեռախոսում", "휴대폰 기본값", "端末の設定", SoundStyle.Phone, true),
    Silent("silent", "Без звука", "Silent", "Առանց ձայնի", "무음", "サイレント", SoundStyle.Phone, true),
    ;

    val title: String get() = when {
        L10n.english -> en
        L10n.armenian -> hy
        L10n.korean -> ko
        L10n.japanese -> ja
        else -> ru
    }

    /** Имя файла без расширения; null — звук телефона или тишина. */
    val file: String? get() = if (this == System || this == Silent) null else "snd_$id"

    companion object {
        fun of(id: String?): NotifySound? = entries.firstOrNull { it.id == id }

        /** Звук по умолчанию: у каждого вида — свой, чтобы различать на слух. */
        fun default(kind: NudgeKind): NotifySound = when (kind) {
            NudgeKind.Messages -> Crystal
            NudgeKind.Prism -> Prism
            NudgeKind.Reactions -> Stardust
            NudgeKind.Follows -> Orbit
            NudgeKind.Groups -> Moon
            NudgeKind.Friends -> Comet
            NudgeKind.Recap -> Nebula
        }

        /** Звуки стиля — в порядке каталога. */
        fun inStyle(style: SoundStyle): List<NotifySound> = entries.filter { it.style == style }
    }
}
