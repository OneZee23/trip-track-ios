import SwiftUI
import CoreLocation

/// «История» entry in LIST mode (Figma 1864:321). The canon draws the exact
/// FeedCard master here, so this is `SocialFeedCardView`'s geometry rebuilt
/// around a LOCAL `Trip` instead of a server `SocialFeedTrip`: same 13pt
/// gutter, same Inter runs, same three-column metric strip.
///
/// The track slot is a REAL map. Figma paints it as a flat beige plate only
/// because Figma can't render tiles — porting that beige would ship the
/// "map failed to load" look the user rejected on the feed (2026-08-06).
struct ProfileTripCardView: View {
    let trip: Trip
    let level: Int
    /// The vehicle this trip was driven in, when it still exists in the garage.
    /// Nil for trips recorded without one, and for a vehicle since deleted.
    var vehicle: Vehicle? = nil
    /// Отклик под пальцем. `.hold` там, где на карточке ещё и долгий тап
    /// («Мои»): без тянущегося сжатия удержание неотличимо от промаха.
    var pressResponse: CardPressResponse = .tap
    var isPinned = false
    /// Journal cards use a shorter map; drafts retain their established size.
    var mapHeight: CGFloat = 178
    /// Чужая поездка — закреплённая в публичном профиле. Её превью уже прошло
    /// фильтр автора на сервере, а точек у неё на этом телефоне нет: режим
    /// съёмки и скрытые участки зрителя к ней не относятся. Без этого флага
    /// режим съёмки ждал маршрута, который не мог появиться, и карточка
    /// стояла с пустой полосой вместо карты (17 ноября 2026).
    var isForeign = false
    /// Нажатие ЦЕЛИКОМ, вместе с щелчком.
    ///
    /// Щелчок раньше бился здесь, а вызывающий решал уже после него, открывать
    /// ли поездку, — и в «Моих», где тап после долгого нажатия погашен,
    /// одно нажатие отвечало дважды: раз на удержании (`Haptics.action`) и
    /// второй раз на отпускании, о переходе, которого не было. Отклик обязан
    /// описывать то, что произошло, поэтому его бьёт тот, кто знает.
    let onTap: () -> Void

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.distanceUnit) private var distanceUnit
    /// Which average speed the user asked for (overall vs moving-only) is a
    /// setting, and the trip detail this card opens honours it. Observing the
    /// singleton — ProfileView's own pattern for it — keeps the card from
    /// printing a different number than the screen one tap deeper.
    @ObservedObject private var settings = SettingsManager.shared
    @ObservedObject private var filmingMode = FilmingModeManager.shared
    /// The masked route a filming viewer sees. The history keeps trips
    /// without their points, so it is read from the full trip; until it is
    /// ready the card shows no route at all.
    @State private var filmingRoute: FilmingCardRoute?

    var body: some View {
        let c = AppTheme.colors(for: scheme)

        Button {
            onTap()
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                authorRow(c)
                    .padding(.horizontal, 13)
                    .padding(.top, 12)
                    .padding(.bottom, 10)

                Text(titleText)
                    .font(.inter(17, weight: .heavy))
                    .tracking(-0.085)
                    .foregroundStyle(c.text)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 13)
                    .padding(.bottom, 10)

                mapSection(c)
                    .task(id: FilmingCardRouteKey(active: filmingMode.isActive, tripId: trip.id, parts: trip.hiddenParts)) {
                        guard filmingMode.isActive, !isForeign else { filmingRoute = nil; return }
                        let repository = CoreDataTripRepository(persistenceController: .shared)
                        let route = await FilmingCardRoute.make(for: trip) { id in await repository.fetchTripDetailAsync(id: id) }
                        guard !Task.isCancelled else { return }
                        filmingRoute = route
                    }

                metricsStrip(c)
                    .padding(.horizontal, 13)
                    .padding(.top, 12)
                    .padding(.bottom, 10)

                // Canon closes the card with a reaction + comment footer. Both
                // counts live on the server, and a local trip — one that was
                // never published, or published from another device — has none
                // to read, so the footer could only ever print a fabricated
                // «0». The card ends at the metric strip instead.
            }
            // Canon is drawn on a 360pt artboard; the card has to breathe out
            // to whatever width the device gives it, never pin to 332.
            .frame(maxWidth: .infinity, alignment: .leading)
            .surfaceCard(cornerRadius: 16)
            .contentShape(Rectangle())
        }
        .cardPressStyle(pressResponse)
        .accessibilityIdentifier("profile_trip_card")
    }

    // MARK: - Author Row

    /// One line: the level held when this was driven, the date and place, and
    /// what it was driven in. No avatar and no name.
    ///
    /// This card is a port of the FeedCard master, where that chrome tells you
    /// about a stranger. In your OWN history it tells you who you are, which
    /// you know — a tester put it exactly that way. The level survives only
    /// because it is now the level held AT THE TIME: a drive from two years ago
    /// says LVL 3 while yesterday says LVL 9. That is a fact about the drive
    /// rather than about the account, and reading down the list is the one
    /// place the app shows growth as a shape instead of a number.
    private func authorRow(_ c: AppTheme.Colors) -> some View {
        HStack(spacing: 7) {
            Text("LVL \(level)")
                // fixedSize twice over: the FONT must not rescale with Dynamic
                // Type (custom faces do, the SF chrome beside them does not),
                // and the LAYOUT must not compress — the line truncates on the
                // place name before the tag gives up a point.
                .font(.custom("Handjet-Black", fixedSize: 13))
                .foregroundStyle(AppTheme.gold)
                .fixedSize()

            Text(dateRegionText)
                .font(.inter(11))
                .foregroundStyle(c.textTertiary)
                .lineLimit(1)

            // Карандаш у вписанной рукой поездки (0.8.0). Значок без слова:
            // строка и так тесная, а подпись для озвучки едет отдельно.
            if trip.source == .manual {
                Image(systemName: "pencil.line")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(c.textTertiary)
                    .fixedSize()
                    .accessibilityLabel(AppStrings.manualTripBadge(lang.language))
                    .accessibilityIdentifier("profile_trip_manual")
            }

            if let vehicle, let asset = vehicle.avatarImageName {
                // «Which car was this?» is a caption-weight fact, so it rides
                // on this line rather than growing the card a row of its own.
                Text("·")
                    .font(.inter(11))
                    .foregroundStyle(c.textTertiary)
                    .fixedSize()
                Image(asset)
                    .resizable()
                    // After `resizable()`, as at every pixel-art call site.
                    .interpolation(.none)
                    .scaledToFit()
                    .frame(width: 22, height: 14)
                    .fixedSize()
                Text(vehicleLabel(vehicle))
                    .font(.inter(11, weight: .semibold))
                    .foregroundStyle(c.textSecondary)
                    .lineLimit(1)
                    .layoutPriority(1)
            }

            Spacer(minLength: 6)

            // Canon hangs a «⋯» menu off this slot. Everything that menu opens
            // on the feed (edit / share / make private / delete) is either
            // already one tap deeper in the trip detail or meaningless for a
            // local trip, so the slot would open an empty sheet. It carries the
            // privacy state instead — the one fact the ProfileTripRow this card
            // replaces showed and that would otherwise be lost from История.
            if isPinned {
                Text("● " + AppStrings.profilePinned(lang.language))
                    .font(.inter(11, weight: .semibold)).foregroundStyle(AppTheme.accent)
                    .fixedSize().accessibilityIdentifier("profile_trip_pinned")
            } else if trip.isPrivate {
                Image(systemName: "lock.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(c.textTertiary)
            } else {
                Image(systemName: "globe")
                    .font(.system(size: 14))
                    .foregroundStyle(AppTheme.green)
            }
        }
    }

    // MARK: - Map

    @ViewBuilder
    private func mapSection(_ c: AppTheme.Colors) -> some View {
        let coords = trip.previewCoordinates
        if coords.count > 1, isForeign {
            MapSnapshotPreview(coordinates: coords, tripId: trip.id, breaks: trip.previewBreaks ?? [], height: mapHeight)
                .frame(height: mapHeight)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        } else if coords.count > 1, filmingMode.isActive {
            // The stored preview carries the hidden parts; filming shows only
            // the visible runs of the full trip (TestFlight 101 drew no route).
            if let route = filmingRoute, route.points.count > 1 {
                MapSnapshotPreview(coordinates: route.points, tripId: trip.id, breaks: route.breaks, height: mapHeight)
                    .frame(height: mapHeight)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else if filmingRoute == nil {
                Rectangle().fill(c.cardAlt)
                    .frame(height: mapHeight)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                noMapBand(c)
            }
        } else if coords.count > 1 {
            let privacy = HiddenPartsResolver.resolve(
                points: trip.trackPoints,
                recordingBreaks: trip.recordingBreaks,
                startMetres: trip.hiddenParts?.startMetres ?? PrivacySettings.load().edgeMetres ?? 0,
                endMetres: trip.hiddenParts?.endMetres ?? PrivacySettings.load().edgeMetres ?? 0,
                sections: trip.hiddenParts?.sections ?? [],
                zone: HomeSettings.load().activeZone
            )
            let hidePrivateGeometry = filmingMode.isActive
            MapSnapshotPreview(
                coordinates: hidePrivateGeometry ? privacy.previewPoints : coords,
                tripId: trip.id,
                breaks: hidePrivateGeometry ? privacy.previewBreaks : (trip.previewBreaks ?? []),
                hiddenRuns: hidePrivateGeometry ? [] : privacy.hiddenRuns.map { $0.map(\.coordinate) },
                hiddenLockPoints: hidePrivateGeometry ? [] : privacy.lockPoints,
                height: mapHeight
            )
                .frame(height: mapHeight)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        } else {
            // The `count > 1` guard has to stay: with fewer points
            // MapSnapshotPreview bails BEFORE it can mark itself failed, so it
            // would shimmer forever. Dropping the whole map band instead is
            // worse — the card collapses into a stub between full-height
            // neighbours — so the empty case gets that view's own failed
            // chrome, glyph centred since there's no faded route to defer to.
            noMapBand(c)
        }
    }

    private func noMapBand(_ c: AppTheme.Colors) -> some View {
        ZStack {
            Rectangle().fill(c.cardAlt)
            Image(systemName: "map.slash")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(c.textTertiary)
        }
        .frame(height: mapHeight)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Metrics

    private func metricsStrip(_ c: AppTheme.Colors) -> some View {
        // 4, matching the FeedCard master this card is ported from — the same
        // trip is laid out by both, and a 1pt disagreement shows when you
        // scroll from the feed into your own history.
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

    /// The garage name, or the silhouette's own word when the vehicle was
    /// never named — «Кроссовер» beats an empty gap.
    private func vehicleLabel(_ vehicle: Vehicle) -> String {
        let name = vehicle.name.trimmingCharacters(in: .whitespaces)
        guard name.isEmpty else { return name }
        return AppStrings.avatarStyleName(lang.language, style: vehicle.avatarStyle)
    }

    /// Inter ExtraBold, not SF Heavy: nominally the same 800 weight, visibly
    /// thinner against the Figma render (the feed metrics bit us on exactly
    /// this). Static so a long history doesn't rebuild a Font per row.
    private static let metricValueFont = AppType.statValue.monospacedDigit()

    private func metricBlock(value: String, unit: String, label: String, c: AppTheme.Colors) -> some View {
        metricBlock(
            valueText: Text(value)
                .font(Self.metricValueFont)
                .tracking(AppType.statValueTracking)
                .foregroundColor(c.text)
                + Text(unit.isEmpty ? "" : " \(unit)")
                .font(AppType.statUnit)
                .foregroundColor(c.textSecondary),
            label: label,
            c: c
        )
    }

    /// One metric column: value runs, 5pt, then the caps caption.
    private func metricBlock(valueText: Text, label: String, c: AppTheme.Colors) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            valueText
                .lineLimit(1)

            Text(label)
                .font(AppType.statCaption)
                .tracking(AppType.statCaptionTracking)
                .foregroundStyle(c.textTertiary)
                .textCase(.uppercase)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// «18 ч 05 мин» / "18 h 05 min" — numbers big (19), unit words small
    /// (11), one `Text` so the runs share a baseline. Minutes are zero-padded
    /// ONLY next to an hours run, the way canon 1864:321 prints them; a
    /// sub-hour trip must read «42 мин», never «05 мин».
    private func durationRuns(_ c: AppTheme.Colors) -> Text {
        let big = Self.metricValueFont
        let small = AppType.statUnit
        let total = Int(trip.duration)
        let h = total / 3600
        let m = (total % 3600) / 60
        guard h > 0 else {
            return Text("\(m)").font(big).foregroundColor(c.text)
                + Text(" \(AppStrings.minutesUnitShort(lang.language))")
                    .font(small).foregroundColor(c.textSecondary)
        }
        let hours = Text("\(h)").font(big).foregroundColor(c.text)
            + Text(" \(AppStrings.hoursUnitShort(lang.language))")
                .font(small).foregroundColor(c.textSecondary)
        // «3 ч», а не «3 ч 00 мин»: ноль минут ничего не сообщает.
        guard m > 0 else { return hours }
        return hours + Text(" ")
            + Text(String(format: "%02d", m)).font(big).foregroundColor(c.text)
            + Text(" \(AppStrings.minutesUnitShort(lang.language))")
                .font(small).foregroundColor(c.textSecondary)
    }

    // MARK: - Text

    /// Дистанция и средняя карточки — из `Measure`, как везде.
    ///
    /// Здесь стоял свой `oneDecimal` с ТОЧКОЙ в любом языке: «316.4» нарисован
    /// в каноне, и владелец подписал его 2026-08-06, чтобы эта карточка и
    /// карточка ленты не разошлись на один глиф. Разойтись они и не могут —
    /// обе теперь считает одна функция, — но разделитель с 0.6.7 берёт язык,
    /// как и во всём остальном приложении, а число ещё и переводится в мили.
    private var tripDistance: Measure.Parts {
        Measure.distanceParts(
            metres: trip.distance, unit: distanceUnit, lang: lang.language, style: .tenths)
    }

    private var tripAvgSpeed: Measure.Parts {
        Measure.speedParts(
            ms: trip.displayAverageSpeedMS(settings.avgSpeedMode),
            unit: distanceUnit, lang: lang.language)
    }

    /// The same answer `TripDetailView` gives, so a card and the screen it opens
    /// can never name one trip two ways. An unnamed trip is headed by its
    /// region — repeating the date here, in the heading AND in the meta line
    /// under it, is what the detail screen already refuses to do.
    /// `TripAutoTitle.localized` re-renders titles frozen in the recording
    /// locale; real user titles pass through untouched.
    private var titleText: String {
        if trip.hasDisplayableName,
           let t = TripAutoTitle.localized(trip.title, startDate: trip.startDate, language: lang.language),
           !t.isEmpty {
            return t
        }
        if let region = RegionDisplay.localized(trip.region, language: lang.language), !region.isEmpty {
            return region
        }
        return ProfileDateFormat.dayMonth(trip.startDate, lang: lang.language)
    }

    /// «6 апр · Кабардино-Балкария». The region run is dropped whole when the
    /// trip has none, so the line never ends on a dangling separator — and
    /// also when the trip is unnamed, because then the region IS the heading
    /// two lines below and printing it twice tells the reader nothing new.
    private var dateRegionText: String {
        var parts = [ProfileDateFormat.dayMonth(trip.startDate, lang: lang.language)]
        if trip.hasDisplayableName,
           let region = RegionDisplay.localized(trip.region, language: lang.language), !region.isEmpty {
            parts.append(region)
        }
        return parts.joined(separator: " · ")
    }
}

private struct FilmingCardRouteKey: Equatable {
    let active: Bool
    let tripId: UUID
    let parts: TripHiddenParts?
}

/// The route a history card shows in filming mode: the visible runs of the
/// full trip. The stored preview carries the hidden parts, and the history's
/// trips come without points (5 Nov 2026).
struct FilmingCardRoute {
    let points: [CLLocationCoordinate2D]
    let breaks: [Int]

    static func make(for trip: Trip, load: (UUID) async -> Trip?) async -> FilmingCardRoute {
        let source = trip.trackPoints.isEmpty ? await load(trip.id) : trip
        guard let full = source, !full.trackPoints.isEmpty else { return FilmingCardRoute(points: [], breaks: []) }
        let edge = PrivacySettings.load().edgeMetres
        let zone = HomeSettings.load().activeZone
        let resolution = await Task.detached(priority: .userInitiated) {
            HiddenPartsResolver.resolve(
                points: full.trackPoints, recordingBreaks: full.recordingBreaks,
                startMetres: full.hiddenParts?.startMetres ?? edge ?? 0,
                endMetres: full.hiddenParts?.endMetres ?? edge ?? 0,
                sections: full.hiddenParts?.sections ?? [], zone: zone)
        }.value
        return FilmingCardRoute(points: resolution.previewPoints, breaks: resolution.previewBreaks)
    }
}
