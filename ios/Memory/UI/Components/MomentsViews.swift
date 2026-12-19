import SwiftUI

// «Капсулы встречи», «Продолжение следует», «Созвездие». То же — MomentsViews.kt на Android.

private func minutesAgo(_ at: Date?) -> Int {
    guard let at else { return 0 }
    return max(0, Int(Date().timeIntervalSince(at) / 60))
}

// MARK: - «Капсулы встречи»

/// Написать капсулу другу: запечатается до следующей встречи.
struct CapsuleSheet: View {
    let friend: User
    let onSeal: (String) -> String?
    let onClose: () -> Void
    @State private var text = ""
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(tf("Капсула для %s", friend.name))
                .textStyle(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(t("Напишите то, что хочется сказать при встрече. Капсула откроется у вас обоих, когда вы увидитесь и отметите это в чек-ине «вместе с»."))
                .textStyle(.bodySmall, Palette.mist)
                .fixedSize(horizontal: false, vertical: true)
            GlassField(placeholder: t("Что положить в капсулу"), text: $text, limit: Capsules.maxText, maxLines: 8)
            if let error {
                Text(error).textStyle(.bodySmall, Palette.error)
            }
            HStack(spacing: 10) {
                GhostButton(title: t("Отмена"), action: onClose)
                Spacer()
                GlowButton(title: t("Запечатать"), enabled: !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                    error = onSeal(text)
                    if error == nil { onClose() }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.night.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationBackground(Palette.night)
        .presentationCornerRadius(28)
    }
}

/// Раздел «Капсулы встречи»: ждут меня, открытые, мои запечатанные.
struct CapsulesList: View {
    let model: AppModel

    var body: some View {
        let state = model.state
        let me = state.me.id
        let waiting = state.capsules.filter { $0.sealed && $0.toId == me }
        let opened = state.capsules.filter { !$0.sealed }
        let mine = state.capsules.filter { $0.sealed && $0.fromId == me }
        VStack(spacing: 12) {
            Text(t("Капсула — послание другу, которое откроется, когда вы встретитесь. Встреча — это чек-ин «вместе с», который друг подтвердил. Оставить капсулу можно на странице друга."))
                .textStyle(.bodySmall, Palette.mist)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
            if state.capsules.isEmpty {
                Text(t("Капсул пока нет.")).textStyle(.body, Palette.mist)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 24)
            }
            group(t("ЖДУТ ВСТРЕЧИ"), waiting)
            group(t("ОТКРЫТЫЕ"), opened)
            group(t("МОИ ЗАПЕЧАТАННЫЕ"), mine)
        }
    }

    @ViewBuilder
    private func group(_ title: String, _ list: [MeetingCapsule]) -> some View {
        if !list.isEmpty {
            Text("\(title) · \(list.count)")
                .textStyle(.label, Palette.mist)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 8)
            ForEach(list) { c in CapsuleCard(model: model, capsule: c) }
        }
    }
}

private struct CapsuleCard: View {
    let model: AppModel
    let capsule: MeetingCapsule

    var body: some View {
        let me = model.state.me.id
        let c = capsule
        let peerId = c.peer(me)
        let peer = model.state.friends.first { $0.id == peerId } ?? Demo.person(peerId) ?? Directory.get(peerId)
        let name = peer?.name ?? t("Друг")
        GlassCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    if let peer { Avatar(user: peer, size: 36) } else { Text("✉️") }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(c.fromId == me ? tf("Для %s", name) : tf("От %s", name)).textStyle(.labelLarge, Palette.ink)
                        Text(c.sealed ? tf("запечатана %s", agoTitle(minutesAgo(c.createdAt))) : tf("открылась %s", agoTitle(minutesAgo(c.openedAt))))
                            .textStyle(.label, Palette.mist)
                    }
                    Spacer()
                    Text(c.sealed ? "🔒" : "✦").foregroundStyle(Palette.lilac)
                }
                if let text = c.text {
                    Text(text).textStyle(.body, c.sealed ? Palette.mist : Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(t("Откроется, когда вы встретитесь")).textStyle(.bodySmall, Palette.lilac)
                }
                // Свою можно забрать; полученную — убрать после того, как открылась
                if c.fromId == me || !c.sealed {
                    Button { model.deleteCapsule(c.id) } label: {
                        Text(c.fromId == me && c.sealed ? t("Забрать капсулу") : t("Удалить")).textStyle(.labelLarge, Palette.mist)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .padding(.horizontal, 16)
    }
}

// MARK: - «Продолжение следует»

/// Строка над текстом записи: «✦ «Дом у озера» · часть 2» — открывает серию.
struct SeriesLine: View {
    let series: SeriesRef
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            Text("✦ «\(series.title)» · " + tf("часть %s", series.part))
                .textStyle(.labelLarge, Palette.lilac)
                .lineLimit(1)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .glass(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityHint(t("Открыть серию"))
    }
}

/// Серия целиком: части по порядку, «Ждать продолжения».
struct SeriesSheet: View {
    let model: AppModel
    let id: Int64

    var body: some View {
        let state = model.state
        let parts = Series.parts(state.posts + state.olderFeed + state.seriesRemote, id: id)
        let title = parts.compactMap { $0.series?.title }.first ?? ""
        let mine = parts.contains { $0.author.id == state.me.id }
        let following = state.seriesKnown[id] != nil
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("✦ \(title)").textStyle(.headline).accessibilityAddTraits(.isHeader)
                if let head = parts.first { Text(head.author.name).textStyle(.labelLarge, Palette.mist) }
            }
            ScrollView {
                VStack(spacing: 6) {
                    if parts.isEmpty { Text(t("Загружаем части…")).textStyle(.bodySmall, Palette.mist) }
                    ForEach(parts) { p in
                        Button { model.openPost(p.id) } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text(tf("Часть %s", p.series?.part ?? 0)).textStyle(.labelLarge, Palette.lilac).frame(width: 76, alignment: .leading)
                                Text(preview(p)).textStyle(.bodySmall, Palette.ink).lineLimit(2)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(.vertical, 8)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    if !mine && !parts.isEmpty {
                        Text(following ? t("Вы ждёте продолжения — о новой части скажем") : t("Нажмите «Ждать продолжения» — скажем, когда выйдет новая часть"))
                            .textStyle(.bodySmall, Palette.mist)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 6)
                    }
                }
            }
            HStack(spacing: 10) {
                GhostButton(title: t("Закрыть")) { model.closeSeries() }
                Spacer()
                if !mine && !parts.isEmpty {
                    GlowButton(title: following ? t("Не ждать") : t("Ждать продолжения")) { model.toggleSeriesFollow(id) }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.night.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationBackground(Palette.night)
        .presentationCornerRadius(28)
    }

    private func preview(_ p: Post) -> String {
        let text = p.text.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces)
        if !text.isEmpty { return text }
        if !p.media.isEmpty { return "📷 \(p.media.count)" }
        if let c = p.checkIn { return "\(c.emoji) \(c.displayTitle)" }
        return "…"
    }
}

/// «Продолжение следует…» в поле записи: продолжить свою серию или начать новую.
struct SeriesPickerSheet: View {
    let mine: [SeriesRef]
    let onPick: (SeriesRef) -> Void
    let onClose: () -> Void
    @State private var title = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(t("Продолжение следует")).textStyle(.headline).accessibilityAddTraits(.isHeader)
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text(t("Запись станет частью серии. Читатели смогут нажать «Ждать продолжения» — и узнают, когда выйдет следующая часть."))
                        .textStyle(.bodySmall, Palette.mist)
                        .fixedSize(horizontal: false, vertical: true)
                    ForEach(mine, id: \.id) { s in
                        Button {
                            var next = s
                            next.part += 1
                            onPick(next)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("✦ \(s.title)").textStyle(.labelLarge, Palette.ink)
                                Text(tf("Продолжить — часть %s", s.part + 1)).textStyle(.bodySmall, Palette.lilac)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .glass(radius: 14)
                        }
                        .buttonStyle(.plain)
                    }
                    Text(t("НОВАЯ СЕРИЯ")).textStyle(.label, Palette.mist).padding(.top, 4)
                    GlassField(placeholder: t("Название: «Дом у озера»"), text: $title, limit: Series.maxTitle, singleLine: true)
                }
            }
            HStack(spacing: 10) {
                GhostButton(title: t("Отмена"), action: onClose)
                Spacer()
                GlowButton(title: t("Начать серию"), enabled: !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                    onPick(SeriesRef(id: 0, title: title.trimmingCharacters(in: .whitespacesAndNewlines), part: 1))
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.night.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationBackground(Palette.night)
        .presentationCornerRadius(28)
    }
}

// MARK: - «Созвездие»

/// Вы — в центре, ваши люди — звёзды вокруг. Чем больше общих моментов,
/// тем звезда ярче и ближе. Нажатие на звезду — что вас связывает.
struct ConstellationScreen: View {
    let model: AppModel
    @State private var picked: Int?
    @State private var capsuleFor: User?

    var body: some View {
        let state = model.state
        let stars = Constellation.build(meId: state.me.id, friends: state.friends, posts: state.posts, chats: state.chats,
                                        witnessed: state.witnessed, capsules: state.capsules)
        ScrollView {
            VStack(spacing: 12) {
                HStack(spacing: 14) {
                    RoundGlyphButton(icon: .back) { model.closeProfileSection() }
                    ScreenTitle(title: t("Созвездие"), subtitle: t("Ваши люди и общие моменты"))
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 4)

                if stars.isEmpty {
                    Text(t("Здесь появятся ваши друзья — звёздами. Чем больше общих моментов, тем ярче звезда."))
                        .textStyle(.body, Palette.mist)
                        .multilineTextAlignment(.center)
                        .padding(24)
                } else {
                    sky(state.me, stars)
                    if let id = picked, let s = stars.first(where: { $0.id == id }) { starCard(s) }
                    Text(t("Звезда ярче и ближе, когда вы встречаетесь (чек-ин «вместе с»), переписываетесь, комментируете друг друга, отмечаете на фото и открываете капсулы. Считается только на этом телефоне."))
                        .textStyle(.bodySmall, Palette.mist)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 24)
                }
            }
            .padding(.top, 12)
            .padding(.bottom, tabBarSpace)
        }
        .sheet(item: $capsuleFor) { friend in
            CapsuleSheet(friend: friend, onSeal: { model.sealCapsule(friend.id, text: $0) }, onClose: { capsuleFor = nil })
        }
    }

    private func sky(_ me: User, _ stars: [Star]) -> some View {
        GeometryReader { geo in
            let side = geo.size.width
            let c = side / 2
            let point = { (s: Star) in CGPoint(x: c + s.x * c * 0.9, y: c + s.y * c * 0.9) }
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in
                    let center = CGPoint(x: c, y: c)
                    // Нити от вас к каждому: чем больше общего, тем заметнее
                    for s in stars {
                        var path = Path()
                        path.move(to: center)
                        path.addLine(to: point(s))
                        ctx.stroke(path, with: .color(Palette.lilac.opacity(0.08 + 0.35 * s.brightness * s.brightness)), lineWidth: 1 + 1.5 * s.brightness)
                    }
                    for s in stars {
                        let p = point(s)
                        let r = 3 + 7 * s.brightness
                        let tint = Color(hue: s.user.hue.truncatingRemainder(dividingBy: 1), saturation: 0.35, brightness: 1)
                        let glow = CGRect(x: p.x - r * 3.2, y: p.y - r * 3.2, width: r * 6.4, height: r * 6.4)
                        ctx.fill(Path(ellipseIn: glow), with: .radialGradient(Gradient(colors: [tint.opacity(0.55 * s.brightness), .clear]),
                                                                            center: p, startRadius: 0, endRadius: r * 3.2))
                        ctx.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)), with: .color(tint.opacity(0.5 + 0.5 * s.brightness)))
                        if picked == s.id {
                            ctx.stroke(Path(ellipseIn: CGRect(x: p.x - r - 5, y: p.y - r - 5, width: (r + 5) * 2, height: (r + 5) * 2)), with: .color(Palette.ink), lineWidth: 1.5)
                        }
                    }
                    // Вы — в центре
                    let halo = CGRect(x: c - 34, y: c - 34, width: 68, height: 68)
                    ctx.fill(Path(ellipseIn: halo), with: .radialGradient(Gradient(colors: [Palette.lilac.opacity(0.6), .clear]), center: center, startRadius: 0, endRadius: 34))
                    ctx.fill(Path(ellipseIn: CGRect(x: c - 7, y: c - 7, width: 14, height: 14)), with: .color(Palette.ink))
                }
                // Имена самых ярких — подписи у звёзд
                ForEach(Array(stars.prefix(6))) { s in
                    let p = point(s)
                    Text(s.user.firstName).textStyle(.label, Palette.ink.opacity(0.55 + 0.45 * s.brightness))
                        .fixedSize()
                        .offset(x: p.x + 10, y: p.y + 6)
                        .allowsHitTesting(false)
                }
                Text(me.firstName).textStyle(.label, Palette.ink)
                    .fixedSize()
                    .frame(width: side, height: side + 68, alignment: .center)
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
            .gesture(SpatialTapGesture().onEnded { tap in
                let hit = stars.min { a, b in dist(point(a), tap.location) < dist(point(b), tap.location) }
                if let hit, dist(point(hit), tap.location) < 48 { picked = hit.id }
            })
        }
        .aspectRatio(1, contentMode: .fit)
        .background(RadialGradient(colors: [Palette.night.opacity(0.6), Palette.night], center: .center, startRadius: 0, endRadius: 300))
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .padding(.horizontal, 16)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(t("Созвездие: ваши друзья вокруг вас"))
    }

    private func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }

    private func starCard(_ s: Star) -> some View {
        var facts: [String] = []
        if s.together > 0 { facts.append(tf("встречи: %s", s.together)) }
        if s.messages > 0 { facts.append(tf("сообщения: %s", s.messages)) }
        if s.comments > 0 { facts.append(tf("комментарии: %s", s.comments)) }
        if s.tags > 0 { facts.append(tf("отметки на фото: %s", s.tags)) }
        if s.capsules > 0 { facts.append(tf("открытые капсулы: %s", s.capsules)) }
        return GlassCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    Avatar(user: s.user, size: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.user.name).textStyle(.title)
                        Text(s.lastAt != nil ? tf("последний общий момент — %s", agoTitle(minutesAgo(s.lastAt))) : t("общих моментов пока нет"))
                            .textStyle(.label, Palette.mist)
                    }
                }
                Text(facts.isEmpty ? t("Отметьте встречу в чек-ине «вместе с» — и звезда станет ярче") : facts.joined(separator: " · "))
                    .textStyle(.bodySmall, Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    GhostButton(title: t("Профиль")) { model.openPerson(s.user.id) }
                    GhostButton(title: t("Капсула встречи")) { capsuleFor = s.user }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 16)
    }
}
