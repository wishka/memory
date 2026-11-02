// Сгенерировано scripts/make_sounds.py из scripts/sounds/catalog.py — не править руками.
import Foundation

/// Стили звуков — разделы в выборе звука.
enum SoundStyle: String, CaseIterable, Identifiable {
    case glass = "glass"
    case wood = "wood"
    case pop = "pop"
    case keys = "keys"
    case synth = "synth"
    case ambient = "ambient"
    case eightBit = "8bit"
    case minimal = "minimal"
    case nature = "nature"
    case phone = "phone"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .glass: return L10n.shared.pick(ru: "Стекло 2.0", en: "Glass", hy: "Ապակի", ko: "유리", ja: "ガラス")
        case .wood: return L10n.shared.pick(ru: "Маримба и калимба", en: "Marimba & kalimba", hy: "Մարիմբա և կալիմբա", ko: "마림바와 칼림바", ja: "マリンバとカリンバ")
        case .pop: return L10n.shared.pick(ru: "Поп и пузыри", en: "Pops & bubbles", hy: "Փոփ և պղպջակներ", ko: "팝과 버블", ja: "ポップとバブル")
        case .keys: return L10n.shared.pick(ru: "Электропиано и лоу-фай", en: "Keys & lo-fi", hy: "Էլեկտրադաշնամուր և լո-ֆայ", ko: "키보드와 로파이", ja: "キーボードとローファイ")
        case .synth: return L10n.shared.pick(ru: "Синт", en: "Synth", hy: "Սինթ", ko: "신스", ja: "シンセ")
        case .ambient: return L10n.shared.pick(ru: "Амбиент", en: "Ambient", hy: "Էմբիենթ", ko: "앰비언트", ja: "アンビエント")
        case .eightBit: return L10n.shared.pick(ru: "8-бит", en: "8-bit", hy: "8-բիթ", ko: "8비트", ja: "8ビット")
        case .minimal: return L10n.shared.pick(ru: "Минимал", en: "Minimal", hy: "Մինիմալ", ko: "미니멀", ja: "ミニマル")
        case .nature: return L10n.shared.pick(ru: "Природа", en: "Nature", hy: "Բնություն", ko: "자연", ja: "自然")
        case .phone: return L10n.shared.pick(ru: "Телефон", en: "Phone", hy: "Հեռախոս", ko: "휴대폰", ja: "端末")
        }
    }
}

/// Звуки уведомлений Memory. Файлы — Sounds/snd_<id>.caf. free — доступен
/// без Memory+ (звук по умолчанию для вида доступен всегда).
enum NotifySound: String, CaseIterable, Identifiable {
    case crystal = "crystal"
    case stardust = "stardust"
    case moon = "moon"
    case prism = "prism"
    case droplet = "droplet"
    case marimba = "marimba"
    case marimba3 = "marimba3"
    case kalimba = "kalimba"
    case vibes = "vibes"
    case bamboo = "bamboo"
    case pop = "pop"
    case bubble = "bubble"
    case bloop = "bloop"
    case taptap = "taptap"
    case boing = "boing"
    case swoosh = "swoosh"
    case rhodes = "rhodes"
    case lofi = "lofi"
    case jazz = "jazz"
    case fmbell = "fmbell"
    case spark = "spark"
    case neon = "neon"
    case pulse = "pulse"
    case future = "future"
    case glide = "glide"
    case dawn = "dawn"
    case aurora = "aurora"
    case deep = "deep"
    case coin = "coin"
    case levelup = "levelup"
    case powerup = "powerup"
    case pixel = "pixel"
    case tick = "tick"
    case knock = "knock"
    case softtap = "softtap"
    case ping = "ping"
    case waterdrop = "waterdrop"
    case bird = "bird"
    case windchime = "windchime"
    case stringSound = "string"
    case comet = "comet"
    case nebula = "nebula"
    case orbit = "orbit"
    case handpan = "handpan"
    case xylophone = "xylophone"
    case musicbox = "musicbox"
    case popchime = "popchime"
    case celesta = "celesta"
    case laser = "laser"
    case wave = "wave"
    case space = "space"
    case chipmsg = "chipmsg"
    case chest = "chest"
    case switchSound = "switch"
    case ding = "ding"
    case cricket = "cricket"
    case harp = "harp"
    case system = "system"
    case silent = "silent"

    var id: String { rawValue }

    private var names: (ru: String, en: String, hy: String, ko: String, ja: String) {
        switch self {
        case .crystal: return ("Кристалл", "Crystal", "Բյուրեղ", "크리스털", "クリスタル")
        case .stardust: return ("Звёздная пыль", "Stardust", "Աստղափոշի", "별가루", "星くず")
        case .moon: return ("Луна", "Moon", "Լուսին", "달", "月")
        case .prism: return ("Призма", "Prism", "Պրիզմա", "프리즘", "プリズム")
        case .droplet: return ("Капля света", "Light drop", "Լույսի կաթիլ", "빛방울", "光のしずく")
        case .marimba: return ("Маримба", "Marimba", "Մարիմբա", "마림바", "マリンバ")
        case .marimba3: return ("Маримба: три ноты", "Marimba trio", "Մարիմբա․ երեք նոտա", "마림바: 세 음", "マリンバ：3音")
        case .kalimba: return ("Калимба", "Kalimba", "Կալիմբա", "칼림바", "カリンバ")
        case .vibes: return ("Вибрафон", "Vibes", "Վիբրաֆոն", "비브라폰", "ビブラフォン")
        case .bamboo: return ("Бамбук", "Bamboo", "Բամբուկ", "대나무", "竹")
        case .pop: return ("Поп", "Pop", "Փոփ", "팝", "ポップ")
        case .bubble: return ("Пузырь", "Bubble", "Պղպջակ", "버블", "バブル")
        case .bloop: return ("Блуп-блуп", "Bloop", "Բլուպ-բլուպ", "뽀글뽀글", "ぷくぷく")
        case .taptap: return ("Тап-тап", "Tap-tap", "Թափ-թափ", "톡톡", "トントン")
        case .boing: return ("Пружинка", "Spring", "Զսպանակ", "스프링", "ばね")
        case .swoosh: return ("Отправлено", "Sent", "Ուղարկված է", "보냄", "送信済み")
        case .rhodes: return ("Родес", "Rhodes", "Ռոդս", "로즈", "ローズ")
        case .lofi: return ("Лоу-фай", "Lo-fi", "Լո-ֆայ", "로파이", "ローファイ")
        case .jazz: return ("Джаз", "Jazz", "Ջազ", "재즈", "ジャズ")
        case .fmbell: return ("Цифровой колокол", "Digital bell", "Թվային զանգ", "디지털 벨", "デジタルベル")
        case .spark: return ("Искра", "Spark", "Կայծ", "불꽃", "火花")
        case .neon: return ("Неон", "Neon", "Նեոն", "네온", "ネオン")
        case .pulse: return ("Пульс", "Pulse", "Զարկ", "펄스", "パルス")
        case .future: return ("Фьючер", "Future", "Ֆյուչեր", "퓨처", "フューチャー")
        case .glide: return ("Скольжение", "Glide", "Սահք", "글라이드", "グライド")
        case .dawn: return ("Рассвет", "Dawn", "Արշալույս", "새벽", "夜明け")
        case .aurora: return ("Сияние", "Aurora", "Բևեռափայլ", "오로라", "オーロラ")
        case .deep: return ("Глубина", "Deep", "Խորություն", "깊은 바다", "深海")
        case .coin: return ("Монетка", "Coin", "Մետաղադրամ", "동전", "コイン")
        case .levelup: return ("Новый уровень", "Level up", "Նոր մակարդակ", "레벨 업", "レベルアップ")
        case .powerup: return ("Бонус", "Power-up", "Բոնուս", "파워업", "パワーアップ")
        case .pixel: return ("Пиксель", "Pixel", "Պիքսել", "픽셀", "ピクセル")
        case .tick: return ("Тик", "Tick", "Տիկ", "틱", "チック")
        case .knock: return ("Тук-тук", "Knock", "Թակ-թակ", "똑똑", "コンコン")
        case .softtap: return ("Мягкий тап", "Soft tap", "Փափուկ հպում", "부드러운 탭", "ソフトタップ")
        case .ping: return ("Пинг", "Ping", "Պինգ", "핑", "ピン")
        case .waterdrop: return ("Капля", "Water drop", "Կաթիլ", "물방울", "水滴")
        case .bird: return ("Птичка", "Bird", "Թռչնակ", "작은 새", "小鳥")
        case .windchime: return ("Колокольчики ветра", "Wind chimes", "Քամու զանգակներ", "풍경", "ウィンドチャイム")
        case .stringSound: return ("Струна", "String", "Լար", "현", "弦")
        case .comet: return ("Комета", "Comet", "Գիսաստղ", "혜성", "彗星")
        case .nebula: return ("Туманность", "Nebula", "Միգամածություն", "성운", "星雲")
        case .orbit: return ("Орбита", "Orbit", "Ուղեծիր", "궤도", "軌道")
        case .handpan: return ("Ханг", "Handpan", "Հանգ", "핸드팬", "ハンドパン")
        case .xylophone: return ("Ксилофон", "Xylophone", "Քսիլոֆոն", "실로폰", "木琴")
        case .musicbox: return ("Шкатулка", "Music box", "Երաժշտական տուփ", "오르골", "オルゴール")
        case .popchime: return ("Поп-звон", "Pop chime", "Փոփ-զանգ", "팝 차임", "ポップチャイム")
        case .celesta: return ("Челеста", "Celesta", "Չելեստա", "첼레스타", "チェレスタ")
        case .laser: return ("Лазер", "Laser", "Լազեր", "레이저", "レーザー")
        case .wave: return ("Волна", "Wave", "Ալիք", "파도", "波")
        case .space: return ("Космос", "Space", "Տիեզերք", "우주", "宇宙")
        case .chipmsg: return ("Пиксельное сообщение", "Pixel message", "Պիքսելային հաղորդագրություն", "픽셀 메시지", "ピクセルメッセージ")
        case .chest: return ("Сундук", "Treasure", "Սնդուկ", "보물상자", "宝箱")
        case .switchSound: return ("Переключатель", "Switch", "Անջատիչ", "스위치", "スイッチ")
        case .ding: return ("Дзынь", "Ding", "Զնգոց", "딩", "ディン")
        case .cricket: return ("Сверчок", "Cricket", "Ծղրիդ", "귀뚜라미", "コオロギ")
        case .harp: return ("Арфа", "Harp", "Տավիղ", "하프", "ハープ")
        case .system: return ("Как в телефоне", "Phone default", "Ինչպես հեռախոսում", "휴대폰 기본값", "端末の設定")
        case .silent: return ("Без звука", "Silent", "Առանց ձայնի", "무음", "サイレント")
        }
    }

    var title: String { L10n.shared.pick(ru: names.ru, en: names.en, hy: names.hy, ko: names.ko, ja: names.ja) }

    var style: SoundStyle {
        switch self {
        case .crystal, .stardust, .moon, .prism, .droplet, .comet, .nebula, .orbit: return .glass
        case .marimba, .marimba3, .kalimba, .vibes, .bamboo, .handpan, .xylophone, .musicbox: return .wood
        case .pop, .bubble, .bloop, .taptap, .boing, .swoosh, .popchime: return .pop
        case .rhodes, .lofi, .jazz, .fmbell, .celesta: return .keys
        case .spark, .neon, .pulse, .future, .glide, .laser, .wave: return .synth
        case .dawn, .aurora, .deep, .space: return .ambient
        case .coin, .levelup, .powerup, .pixel, .chipmsg, .chest: return .eightBit
        case .tick, .knock, .softtap, .ping, .switchSound, .ding: return .minimal
        case .waterdrop, .bird, .windchime, .stringSound, .cricket, .harp: return .nature
        case .system, .silent: return .phone
        }
    }

    var free: Bool {
        switch self {
        case .crystal, .droplet, .marimba, .bamboo, .pop, .bubble, .rhodes, .jazz, .pulse, .glide, .dawn, .coin, .tick, .ping, .waterdrop, .bird, .system, .silent: return true
        default: return false
        }
    }

    /// Имя файла без расширения; nil — звук телефона или тишина.
    var file: String? { self == .system || self == .silent ? nil : "snd_\(rawValue)" }

    static func of(_ id: String?) -> NotifySound? { allCases.first { $0.rawValue == id } }

    /// Звуки стиля — в порядке каталога.
    static func inStyle(_ style: SoundStyle) -> [NotifySound] { allCases.filter { $0.style == style } }

    /// Звук по умолчанию: у каждого вида — свой, чтобы различать на слух.
    static func `default`(_ kind: NudgeKind) -> NotifySound {
        switch kind {
        case .messages: return .crystal
        case .prism: return .prism
        case .reactions: return .stardust
        case .follows: return .orbit
        case .groups: return .moon
        case .friends: return .comet
        case .recap: return .nebula
        }
    }
}
