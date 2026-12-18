import SwiftUI
import CoreLocation
import OSLog

/// Pure policy helpers for `SocialFeedCardView` — extracted so unit tests
/// can pin delayed-publish and impression-threshold behavior without UI hosting.
enum SocialFeedCardDatePolicy {
    /// 24 hours between when the trip happened and when it entered the feed.
    static let delayedThresholdSeconds: TimeInterval = 86_400

    static func isDelayedPublish(startDate: Date, effectivePublishDate: Date?) -> Bool {
        guard let effectivePublishDate else { return false }
        return effectivePublishDate.timeIntervalSince(startDate) >= delayedThresholdSeconds
    }
}

enum FeedImpressionPolicy {
    /// Card counts as visible when at least 50% of its height intersects the
    /// feed scroll viewport (`0 ... viewportHeight`).
    static func isQualifying(frame: CGRect, viewportHeight: CGFloat) -> Bool {
        guard viewportHeight > 0, frame.height > 0 else { return false }
        let visibleTop = max(frame.minY, 0)
        let visibleBottom = min(frame.maxY, viewportHeight)
        let visibleHeight = max(0, visibleBottom - visibleTop)
        return visibleHeight >= frame.height * 0.5
    }
}

/// Strava-style feed card for social feed items (author's trips).
/// Visual layout mirrors FeedTripCardView but shows author row instead of vehicle,
/// plus an action bar with reactions + share.
struct SocialFeedCardView: View {
    let trip: SocialFeedTrip
    /// When true, the card is rendered for the signed-in user's own trip — hides the
    /// report menu and "Reaction" pill, and swaps the author row for a vehicle-style
    /// header that matches the look of trips in the "Мои" tab.
    var isOwn: Bool = false
    /// When true (the «Интересное» discovery stream), the card records a local
    /// `.viewed` impression once ≥50% of it stays in the viewport for 1.5s.
    var tracksImpressions: Bool = false
    var viewportHeight: CGFloat = 0
    var scrollCoordinateSpace: String = "feedScroll"
    var onTapCard: (() -> Void)?
    /// Comment bubble — opens the trip scrolled to the discussion. Falls
    /// back to a plain open when the host doesn't wire it.
    var onTapComments: (() -> Void)?
    var onTapAuthor: (() -> Void)?
    /// Long-press on a tally pill — host opens the "who reacted" list
    /// filtered to that emoji.
    var onPeekReactors: ((String) -> Void)?
    /// Owner-only «…» entries (canon: Редактировать / Поделиться / Сделать
    /// приватной / Удалить). Unwired on someone else's card, where the menu
    /// stays share-only.
    var onEdit: (() -> Void)?
    var onMakePrivate: (() -> Void)?
    var onDelete: (() -> Void)?
    /// Someone else's card: «Пожаловаться» (canon «02 · Лента · ··· чужой
    /// поездки»). Host presents the report sheet.
    var onReport: (() -> Void)?
    var onLongPress: (() -> Void)?
    var onReact: ((String) -> Void)?
    var onShare: (() -> Void)?
    /// «Часть путешествия «Грузия» · 6 дней» (S7, 0.6.8) — открывает чужое
    /// путешествие. `nil` on hosts that don't push it — the row stays
    /// unwired rather than dead-tapping (see `onOpenJourney` call sites).
    var onOpenJourney: ((UUID) -> Void)? = nil

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.distanceUnit) private var distanceUnit
    // Report flow paused until moderation UI exists; state intentionally omitted.
    /// «…» popover. Not a `Menu` — see `ActionPopoverList`.
    @State private var showActions = false
    @State private var isHalfVisible = false
    @State private var impressionRecorded = false

    private var firstPhotoURL: URL? {
        trip.firstPhotoThumbnailUrl.flatMap(URL.init(string:))
    }

    private var isDelayedPublish: Bool {
        SocialFeedCardDatePolicy.isDelayedPublish(
            startDate: trip.startDate,
            effectivePublishDate: trip.effectivePublishDate
        )
    }

    private var trimmedDescription: String? {
        guard let raw = trip.description?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty else { return nil }
        return raw
    }

    private var impressionTaskKey: String {
        "\(trip.id.uuidString)-\(tracksImpressions && isHalfVisible && !impressionRecorded)"
    }

    var body: some View {
        let c = AppTheme.colors(for: scheme)
        let lng = lang.language

        VStack(alignment: .leading, spacing: 0) {
            authorRow(c, lng: lng)
                .padding(.horizontal, 13)
                .padding(.top, 12)
                .padding(.bottom, 10)

            // Body is wrapped so we can attach both tap + long-press gestures.
            VStack(alignment: .leading, spacing: 0) {
                if isDelayedPublish {
                    Text(delayedTripMetaText(lng: lng))
                        .font(.inter(10.5, weight: .bold))
                        .tracking(0.45)
                        .textCase(.uppercase)
                        .foregroundStyle(c.textTertiary)
                        .lineLimit(1)
                        .padding(.horizontal, 13)
                        .padding(.bottom, 4)
                        .accessibilityIdentifier("feed_card_delayed_meta")
                }

                if let title = TripAutoTitle.localized(
                    trip.title, startDate: trip.startDate, language: lang.language
                ), !title.isEmpty {
                    Text(title)
                        .font(.inter(17, weight: .heavy))
                        .tracking(-0.085)
                        .foregroundStyle(c.text)
                        .lineLimit(2)
                        .padding(.horizontal, 13)
                        .padding(.bottom, trimmedDescription == nil ? 10 : 6)
                }

                if let desc = trimmedDescription {
                    Text(desc)
                        .font(.inter(13.5))
                        .lineSpacing(3)
                        .foregroundStyle(c.textSecondary)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                        .padding(.horizontal, 13)
                        .padding(.bottom, 10)
                        .accessibilityIdentifier("feed_card_description")
                }

                mapSection(c)

                metricsStrip(c)
                    .padding(.horizontal, 13)
                    .padding(.top, 12)
                    .padding(.bottom, 10)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                Haptics.tap()
                onTapCard?()
            }
            .onLongPressGesture(minimumDuration: 0.4) {
                Haptics.action()
                onLongPress?()
            }

            // Отдельный элемент ПОД телом карточки, не кнопка внутри кнопки:
            // тело выше целиком ловит тап через `.onTapGesture`, а вложенная
            // кнопка повторила бы баг «Вступить» из каталога клубов, где
            // внешний обработчик перехватывает тап (см. `TripMomentsTimeline`
            // чип у отметки — тот же приём).
            journeyRow(c, lng: lng)

            Rectangle()
                .fill(c.border)
                .frame(height: 1)

            actionBar(c)
                .padding(.horizontal, 13)
                .padding(.vertical, 12)
        }
        .surfaceCard(cornerRadius: 16)
        .accessibilityIdentifier("social_trip_card")
        .onAppear { logMapDiagnostics() }
        .onGeometryChange(for: Bool.self) { proxy in
            guard tracksImpressions else { return false }
            let frame = proxy.frame(in: .named(scrollCoordinateSpace))
            return FeedImpressionPolicy.isQualifying(frame: frame, viewportHeight: viewportHeight)
        } action: { qualifying in
            if qualifying != isHalfVisible {
                isHalfVisible = qualifying
            }
        }
        .task(id: impressionTaskKey) {
            guard tracksImpressions, isHalfVisible, !impressionRecorded else { return }
            try? await Task.sleep(for: .milliseconds(1500))
            guard !Task.isCancelled, tracksImpressions, isHalfVisible, !impressionRecorded else { return }
            impressionRecorded = true
            FeedSeenTracker.shared.record(tripId: trip.id, state: .viewed)
        }
    }

    // MARK: - Diagnostics

    /// Lands in the on-device journal (Я → журнал логов, com.triptrack
    /// subsystem) so «карта не отображается» reports come with data instead
    /// of guesswork: exactly what the canvas guard saw for each card.
    private static let mapLog = Logger(subsystem: "com.triptrack", category: "feedcard")
    private static var loggedTripIds = Set<UUID>()

    private func logMapDiagnostics() {
        guard !Self.loggedTripIds.contains(trip.id) else { return }
        Self.loggedTripIds.insert(trip.id)
        let coords = trip.previewCoordinates
        let shown = coords.count > 1
        Self.mapLog.info("card map \(trip.id.uuidString.prefix(8), privacy: .public) '\(trip.title ?? "—", privacy: .public)': polyB64=\(trip.previewPolyline?.count ?? -1) coords=\(coords.count) dist=\(Int(trip.distance)) map=\(shown ? "SHOWN" : "HIDDEN", privacy: .public)")
    }

    // MARK: - Author Row

    private func authorRow(_ c: AppTheme.Colors, lng: LanguageManager.Language) -> some View {
        // Unified author chrome — own and others' trips share the same layout
        // (Strava/Komoot/Garmin convention). Swapping the user's avatar for a
        // vehicle icon on own cards made the user feel like a ghost in their
        // own feed; identity recognition belongs on the avatar slot. The
        // vehicle now lives in the metrics row as metadata, not identity.
        let rawName = trip.author.displayName?.trimmingCharacters(in: .whitespaces) ?? ""
        let headerName = rawName.isEmpty ? (AppStrings.companionsNoName(lng)) : rawName
        return HStack(spacing: 10) {
            Circle()
                .fill(c.cardAlt)
                .frame(width: 36, height: 36)
                .overlay {
                    Text(trip.author.avatarEmoji ?? "🙂")
                        .font(.inter(19))
                }
                // Рамка «Плюса». Сервер присылает её только у аккаунта с
                // живой подпиской, поэтому здесь ничего не перепроверяется —
                // незнакомую строку `AvatarFrame.from` читает как «без рамки».
                .avatarFrame(AvatarFrame.from(trip.author.avatarFrame), lineWidth: 2)
                .onTapGesture {
                    Haptics.tap()
                    onTapAuthor?()
                }

            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(headerName)
                        .font(.inter(14, weight: .bold))
                        .foregroundStyle(c.text)
                        .lineLimit(1)
                        // `truncationMode: .tail` is the default but be explicit
                        // since a long name + "Вы" pill needs the truncation
                        // to land on the name, not somewhere weird in the pill.
                        .truncationMode(.tail)
                    // LVL tag — Handjet Black 13, baseline-aligned with the
                    // name: exact FeedCard spec (Components 115:45). The
                    // spec's gold varies per level, which is what the rank
                    // color already does. READ-ONLY use of `DriverRank`.
                    Text("LVL \(trip.author.profileLevel)")
                        // fixedSize — Dynamic Type must not rescale the tag
                        // (custom fonts scale with the text-size setting,
                        // the SF chrome around them doesn't).
                        .font(.custom("Handjet-Black", fixedSize: 13))
                        .foregroundStyle(DriverRank.from(level: trip.author.profileLevel).color)
                        .fixedSize()
                    // Значок «Плюс» — перед пилюлей «Вы»: он про аккаунт, а
                    // она про то, чья это карточка. Своя карточка спрашивает
                    // ещё и тумблер приватности — чужая не имеет права.
                    if PlusBadgeVisibility.shows(
                        isPlus: trip.author.isPlus, isOwn: isOwn,
                        showsOwnBadge: SettingsManager.shared.showPlusBadge) {
                        ProBadge(height: 16)
                    }
                    if isOwn {
                        // Subtle "this is you" badge — explicit signal that
                        // the card is yours without breaking the unified
                        // chrome. NN/g recognition heuristic. `fixedSize`
                        // stops the pill from being squeezed by a long name —
                        // the name truncates first, the pill stays full size.
                        Text(AppStrings.meGuestName(lng))
                            .font(.inter(10, weight: .bold))
                            .foregroundStyle(AppTheme.accent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(AppTheme.accentBg, in: Capsule())
                            .fixedSize()
                    }
                }
                HStack(spacing: 5) {
                    Text(dateRegionText(lng: lng))
                        .font(.inter(11))
                        .foregroundStyle(c.textTertiary)
                        .lineLimit(1)

                    // Карандаш у вписанной рукой поездки (0.8.0). Поле в
                    // ленте опционально — старый сервер его не шлёт, и тогда
                    // пометки просто нет.
                    if trip.source == .manual {
                        Image(systemName: "pencil.line")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(c.textTertiary)
                            .fixedSize()
                            .accessibilityLabel(AppStrings.manualTripBadge(lng))
                            .accessibilityIdentifier("feed_card_manual")
                    }
                }
            }
            // Claim every pixel of leftover horizontal space. Without this
            // the VStack sized to its intrinsic content, so a short name
            // left a giant gap that the optional photo pill filled with
            // wildly different alignment depending on whether the trip had
            // photos. Forcing maxWidth=.infinity normalises the layout: the
            // photo pill (when present) sits flush right; otherwise the row
            // ends cleanly at the trailing edge.
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture {
                Haptics.tap()
                onTapAuthor?()
            }
            // UI tests reach the author row by id — tapping it by geometry
            // lands on the card body (→ trip detail) on wider devices.
            .accessibilityIdentifier("feed_card_author")

            if trip.photoCount > 0, firstPhotoURL == nil {
                HStack(spacing: 4) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(c.textTertiary)
                    Text("+\(trip.photoCount)")
                        .font(.inter(12, weight: .bold))
                        .foregroundStyle(c.textTertiary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(c.cardAlt, in: Capsule())
                // Pin width — without this the pill could stretch when the
                // VStack on the left finds room, breaking the symmetry across
                // cards in the same scroll list.
                .fixedSize()
            }

            // «…» (Figma FeedCard trailing) — share lives here now; the
            // footer-right slot became the comment affordance. Report row
            // deferred until moderation UI exists. Anchored popover rather
            // than a `Menu` — see `ActionPopoverList` for the plate artifact
            // a Menu leaves behind when it closes.
            Button {
                Haptics.tap()
                showActions = true
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(c.textTertiary)
                    // ≥34pt hit target (project floor) — at 28×28 a leftward
                    // near-miss landed on the author-name tap area instead.
                    // Grown to the 44pt HIG circle without moving layout.
                    .frame(width: 34, height: 34)
                    .padding(5)
                    .contentShape(Circle())
                    .padding(-5)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("feed_card_menu")
            .accessibilityLabel(AppStrings.moreActions(lang.language))
            .popover(isPresented: $showActions, arrowEdge: .top) {
                ActionPopoverList(items: menuItems)
            }
        }
    }

    /// Every entry closes the popover first and acts a beat later —
    /// presenting a sheet or an alert while the popover is still dismissing
    /// drops one of the two.
    private var menuItems: [ActionPopoverList.Item] {
        func run(_ action: (() -> Void)?) {
            guard let action else { return }
            showActions = false
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 260_000_000)
                action()
            }
        }
        var items: [ActionPopoverList.Item] = []
        if isOwn, onEdit != nil {
            items.append(.init(title: AppStrings.edit(lang.language), systemImage: "pencil") {
                run(onEdit)
            })
        }
        items.append(.init(
            title: AppStrings.share(lang.language), systemImage: "square.and.arrow.up"
        ) { run(onShare) })
        if isOwn, onMakePrivate != nil {
            items.append(.init(
                title: AppStrings.makePrivateAction(lang.language), systemImage: "lock"
            ) { run(onMakePrivate) })
        }
        if isOwn, onDelete != nil {
            items.append(.init(
                title: AppStrings.delete(lang.language), systemImage: "trash", isDestructive: true
            ) { run(onDelete) })
        }
        if !isOwn, onReport != nil {
            items.append(.init(
                title: AppStrings.reportProfileAction(lang.language),
                systemImage: "exclamationmark.bubble"
            ) { run(onReport) })
        }
        return items
    }

    // MARK: - Map

    @ViewBuilder
    private func mapSection(_ c: AppTheme.Colors) -> some View {
        if let thumbURL = firstPhotoURL {
            HStack(spacing: 4) {
                mapCanvas(c)
                    .frame(maxWidth: .infinity)
                FeedPhotoThumbnailView(
                    url: thumbURL,
                    extraCount: max(0, trip.photoCount - 1)
                )
                .frame(width: 118, height: 178)
            }
            .frame(height: 178)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .accessibilityIdentifier("feed_card_media_split")
        } else {
            mapCanvas(c)
                .frame(height: 178)
                .frame(maxWidth: .infinity)
                // Figma: the canvas is full-card-width with 12pt rounded
                // corners (measured off the FeedCard render), not a hard
                // rectangle.
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    @ViewBuilder
    private func mapCanvas(_ c: AppTheme.Colors) -> some View {
        // Real street-map snapshot with the route on top — the release-app
        // look, restored by explicit user decision (2026-08-06): «надо
        // сделать так, как было до этого… мне реально надо показывать
        // настоящий маршрут своих поездок». The Figma beige cinema canvas
        // kept reading as a map that failed to load. MapSnapshotPreview
        // caches rendered tiles per trip+theme, so the feed stays cheap.
        let coords = trip.previewCoordinates
        if coords.count > 1 {
            MapSnapshotPreview(coordinates: coords, tripId: trip.id, breaks: trip.previewBreaks ?? [], height: 178)
                .frame(height: 178)
        } else if trip.previewBreaks != nil && trip.previewPolyline == nil && trip.distance > 0 {
            ZStack {
                Rectangle().fill(c.cardAlt)
                Text(AppStrings.routeHiddenByAuthor(lang.language))
                    .font(.inter(13, weight: .medium))
                    .foregroundStyle(c.textSecondary)
            }
            .frame(height: 178)
        } else {
            // A trip whose preview polyline is missing (or decodes to a single
            // point) used to drop the ENTIRE 178pt band, so the card silently
            // lost its picture and sat between neighbours as a stub. The
            // `count > 1` guard has to stay — MapSnapshotPreview bails before
            // it can set `failed`, leaving a shimmer that never resolves — so
            // the empty case gets its own placeholder wearing that view's own
            // failed chrome. The glyph centres rather than sitting in the
            // corner: there's no faded route under it to defer to.
            ZStack {
                Rectangle().fill(c.cardAlt)
                Image(systemName: "map.slash")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(c.textTertiary)
            }
            .frame(height: 178)
        }
    }

    // MARK: - Metrics

    private func metricsStrip(_ c: AppTheme.Colors) -> some View {
        // FeedCard spec 115:58: three equal flex columns, 4pt gap,
        // leading-aligned; time renders as number(19)+unit(11) runs
        // («4 ч 58 мин»), not one flat string. Nothing below the row —
        // the spec card carries no vehicle line and no badge strip
        // (user call 2026-08-06: «нет Your car… нет списка ачивок»).
        HStack(spacing: 4) {
            metricBlock(
                value: tripDistance.value,
                unit: tripDistance.unit,
                label: AppStrings.distance(lang.language),
                c: c
            )
            metricBlock(
                valueText: durationRuns(c),
                label: AppStrings.duration(lang.language),
                c: c
            )
            metricBlock(
                value: tripAvgSpeed.value,
                unit: tripAvgSpeed.unit,
                label: AppStrings.avgSpeedShort(lang.language),
                c: c
            )
        }
    }

    /// Big metric digits render in Inter ExtraBold — the design's actual
    /// typeface (115:61); SF Heavy is nominally the same 800 weight but
    /// visibly thinner, which the user flagged against the Figma render.
    private static let metricValueFont = Font.inter(19, weight: .heavy).monospacedDigit()

    private func metricBlock(value: String, unit: String, label: String, c: AppTheme.Colors) -> some View {
        metricBlock(
            valueText: Text(value)
                .font(Self.metricValueFont)
                .tracking(-0.19)
                .foregroundColor(c.text)
                + Text(unit.isEmpty ? "" : " \(unit)")
                .font(.inter(11, weight: .semibold))
                .foregroundColor(c.textSecondary),
            label: label,
            c: c
        )
    }

    /// Figma metric column: value runs, then 5pt, then the caps label.
    private func metricBlock(valueText: Text, label: String, c: AppTheme.Colors) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            valueText
                .lineLimit(1)

            Text(label)
                .font(.inter(11, weight: .bold))
                .tracking(0.55)
                .foregroundStyle(c.textTertiary)
                .textCase(.uppercase)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// «4 ч 58 мин» / "4 h 58 min" — numbers big (19 Inter ExtraBold),
    /// units small (11), matching the Figma metric canon instead of one
    /// flat string.
    private func durationRuns(_ c: AppTheme.Colors) -> Text {
        let big = Self.metricValueFont
        let small = Font.inter(11, weight: .semibold)
        let h = trip.duration / 3600
        let m = (trip.duration % 3600) / 60
        let minutes = Text("\(m)").font(big).foregroundColor(c.text)
            + Text(" \(AppStrings.minutesUnitShort(lang.language))")
                .font(small).foregroundColor(c.textSecondary)
        guard h > 0 else { return minutes }
        let hours = Text("\(h)").font(big).foregroundColor(c.text)
            + Text(" \(AppStrings.hoursUnitShort(lang.language))")
                .font(small).foregroundColor(c.textSecondary)
        // «4 ч», а не «4 ч 0 мин»: ноль минут ничего не сообщает.
        guard m > 0 else { return hours }
        return hours + Text(" ") + minutes
    }

    // MARK: - Journey row (S7, 0.6.8)

    /// «Часть путешествия «Грузия» · 6 дней» — показывается ТОЛЬКО когда эта
    /// поездка плечо публичного путешествия автора (`trip.journey != nil`).
    /// Название: у клиента нет плеч, чтобы собрать имя по умолчанию, как это
    /// делает `JourneyTitle` на самом экране путешествия, поэтому пустое имя
    /// падает на `AppStrings.journeyWord`.
    @ViewBuilder
    private func journeyRow(_ c: AppTheme.Colors, lng: LanguageManager.Language) -> some View {
        if let journey = trip.journey {
            JourneyLinkRow(title: journey.title, startDate: journey.startDate, endDate: journey.endDate) {
                onOpenJourney?(journey.id)
            }
            .padding(.horizontal, 13)
            .padding(.bottom, 10)
            .accessibilityIdentifier("feed_card_journey")
        }
    }

    // MARK: - Action Bar (Telegram-style: one pill per used emoji)

    private func actionBar(_ c: AppTheme.Colors) -> some View {
        HStack(spacing: 6) {
            reactionArea(c)
                // Scoped to the breakdown so the row re-flows (pills sliding
                // over, the empty-state copy fading back in when the last
                // reaction goes) without animating unrelated card churn like
                // map snapshots landing.
                .animation(.spring(response: 0.34, dampingFraction: 0.78),
                           value: trip.reactionBreakdown)

            Spacer(minLength: 6)

            // Comment affordance (Figma FeedCard footer-right) — comments
            // live in the trip detail, so this opens it already scrolled to
            // the discussion. Share moved to the card's «…» menu.
            Button {
                Haptics.tap()
                (onTapComments ?? onTapCard)?()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "bubble.right")
                        .font(.system(size: 16, weight: .medium))
                    Text("\(trip.commentCount)")
                        .font(.inter(12, weight: .bold).monospacedDigit())
                }
                .foregroundStyle(c.textSecondary)
                // ≥34pt hit target (project floor) — the icon + 4pt padding
                // alone measured ~24pt and vertical misses were dead taps.
                .frame(minWidth: 34, minHeight: 34)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(AppStrings.comments(lang.language))
            .accessibilityIdentifier("feed_card_comments")
        }
    }

    @ViewBuilder
    private func reactionArea(_ c: AppTheme.Colors) -> some View {
        Group {
            if trip.reactionBreakdown.isEmpty {
                if isOwn {
                    // Own trips can't be self-reacted (Strava rule). Replace
                    // the "React" CTA with quiet "no reactions yet" copy so
                    // the empty state isn't a button that does nothing.
                    HStack(spacing: 6) {
                        Image(systemName: "face.dashed")
                            .font(.system(size: 13, weight: .medium))
                        Text(AppStrings.socialFeedNoReactionsYet(lang.language))
                            .font(.inter(12, weight: .semibold))
                    }
                    .foregroundStyle(c.textTertiary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                } else {
                    Button {
                        Haptics.selection()
                        onLongPress?()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "face.smiling")
                                .font(.system(size: 13, weight: .medium))
                                .accessibilityHidden(true)
                            Text(AppStrings.socialFeedReact(lang.language))
                                .font(.inter(12, weight: .semibold))
                        }
                        .foregroundStyle(c.textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(c.cardAlt.opacity(0.6)))
                    }
                    .buttonStyle(.plain)
                }
            } else {
                // Show only the top-3 most popular reactions in the card — anything
                // extra lives in the trip detail's full reactions breakdown. Keeps the
                // action bar compact and removes the confusing horizontal scroll when
                // there are only a handful of reactions. Legacy prod emoji are
                // folded into their canonical keys BEFORE the top-3 cut, so a
                // trip with ❤️×2 + 👍×1 shows one 👍×3 pill, not two lookalikes.
                let top = ReactionEmoji.mergedTallies(trip.reactionBreakdown)
                    .prefix(3)
                HStack(spacing: 6) {
                    ForEach(Array(top), id: \.emoji) { tally in
                        reactionTallyPill(tally, c: c)
                            // A pill that reaches zero leaves by shrinking
                            // into the gap the neighbours close, instead of
                            // blinking out mid-row.
                            .transition(.asymmetric(
                                insertion: .scale(scale: 0.55).combined(with: .opacity),
                                removal: .scale(scale: 0.7).combined(with: .opacity)
                            ))
                    }
                    // "+" pill that opens the reaction palette is meaningless
                    // for owners — they can't react to their own trip. Hide it
                    // and let them tap any tally pill to see *who* reacted
                    // instead (handled below in `reactionTallyPill`).
                    if !isOwn {
                        Button {
                            Haptics.selection()
                            onLongPress?()
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(c.textSecondary)
                                .frame(width: 28, height: 28)
                                .background(Capsule().fill(c.cardAlt.opacity(0.6)))
                                // Visual capsule stays 28pt; the tappable
                                // area meets the ≥34pt project floor.
                                .frame(width: 34, height: 34)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func reactionTallyPill(_ tally: ReactionTally, c: AppTheme.Colors) -> some View {
        // Tallies arrive canonicalized (mergedTallies); my stored reaction
        // may still be a legacy emoji, so the ownership check must compare
        // through the same canonical lens.
        let isMine = trip.myReaction.map { ReactionEmoji.canonical($0) } == tally.emoji
        // Owner can't toggle their own reaction (Strava rule) — the pill
        // renders but stays inert instead of firing `onReact` and taking
        // a 4xx.
        return ReactionTallyPill(
            emoji: tally.emoji,
            count: tally.count,
            isMine: isMine,
            isEnabled: !isOwn,
            onLongPress: onPeekReactors,
            onTap: {
            // Removing must send the RAW stored emoji — the store's
            // same-emoji check is what turns the POST into an unreact.
            // Sending the canonical key for a legacy reaction would
            // silently REPLACE ❤️ with 👍 instead of removing it.
            onReact?(isMine ? (trip.myReaction ?? tally.emoji) : tally.emoji)
        })
    }

    // MARK: - Formatters

    /// Дистанция и средняя чужой поездки — из `Measure`, как у своей.
    ///
    /// Свой `oneDecimal` с точкой в любом языке (канон 115:61, подписано
    /// 2026-08-06) отсюда ушёл вместе с километрами: единицу выбирает
    /// смотрящий, и число, которое надо перевести, не может остаться
    /// собранным вручную.
    private var tripDistance: Measure.Parts {
        Measure.distanceParts(
            metres: trip.distance, unit: distanceUnit, lang: lang.language, style: .tenths)
    }

    private var tripAvgSpeed: Measure.Parts {
        Measure.speedParts(ms: trip.averageSpeedMS, unit: distanceUnit, lang: lang.language)
    }

    private func dateRegionText(lng: LanguageManager.Language) -> String {
        if isDelayedPublish, let published = trip.effectivePublishDate {
            return RelativeTripDate.string(from: published, language: lng)
        }
        var result = RelativeTripDate.string(from: trip.startDate, language: lng)
        if let r = RegionDisplay.localized(trip.region, language: lng), !r.isEmpty {
            result += " · \(r)"
        }
        return result
    }

    private func delayedTripMetaText(lng: LanguageManager.Language) -> String {
        var result = ProfileDateFormat.dayMonth(trip.startDate, lang: lng)
        if let r = RegionDisplay.localized(trip.region, language: lng), !r.isEmpty {
            result += " · \(r)"
        }
        return result
    }
}

/// First-photo preview pane for `SocialFeedCardView`. Uses `VehicleImageCache`
/// whose cache key strips signed R2 query parameters (`url.path`), so rotating
/// presigned URLs across feed refreshes hit memory/disk cache without flicker.
private struct FeedPhotoThumbnailView: View {
    let url: URL
    let extraCount: Int

    @Environment(\.colorScheme) private var scheme
    @State private var image: UIImage?

    private static let maxDecodeSize: CGFloat = 400

    init(url: URL, extraCount: Int) {
        self.url = url
        self.extraCount = extraCount
        let cached = VehicleImageCache.cached(VehicleImageCache.remoteKey(url, Self.maxDecodeSize))
        _image = State(initialValue: cached)
    }

    var body: some View {
        let c = AppTheme.colors(for: scheme)
        ZStack {
            Rectangle().fill(c.cardAlt)
            if let image {
                Color.clear
                    .overlay {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    }
                    .clipped()
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(c.textTertiary)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if extraCount > 0 {
                Text("+\(extraCount)")
                    .font(.inter(12, weight: .bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.black.opacity(0.62), in: Capsule())
                    .padding(8)
                    .accessibilityIdentifier("feed_card_photo_extra_badge")
            }
        }
        .task(id: url.absoluteString) {
            let key = VehicleImageCache.remoteKey(url, Self.maxDecodeSize)
            if let hit = VehicleImageCache.cached(key) {
                image = hit
                return
            }
            // Clear any image from a previous photo path before fetching so a
            // failed load of a replacement photo never leaves a deleted photo
            // visible on the card.
            image = nil
            let loaded = await VehicleImageCache.remote(url, maxSize: Self.maxDecodeSize)
            guard !Task.isCancelled else { return }
            image = loaded
        }
    }
}
