import SwiftUI

/// Общий герой своего и чужого профиля. Дорога живёт только у обычного
/// фона без фото; выбранное оформление по-прежнему заполняет всю карточку.
struct ProfileHeroCard: View {
    let background: ProfileBackground
    let avatarEmoji: String
    let name: String
    var isNamePlaceholder: Bool = false
    let level: Int
    let rankTitle: String
    let trips: Int
    let km: Double
    let regions: Int
    var showsStats: Bool = true
    var isForeign = false
    var isOwnProfilePreview = false
    var publicProfile: SocialProfile? = nil
    var publicVehicle: PublicVehicle? = nil
    var followTitle: String? = nil
    var followBusy = false
    var followEnabled = true
    var onFollow: () -> Void = {}
    var onFollowers: () -> Void = {}
    var onFollowing: () -> Void = {}
    var bio: String? = nil
    var country: String? = nil
    var privacyStats = false
    var detailsEnabled = true
    var onCopyName: (() -> Void)? = nil
    var onTapVehicle: (UUID) -> Void = { _ in }
    var onAddVehicle: () -> Void = {}
    let onTapProfile: () -> Void
    let onTapLevel: () -> Void
    let onTapStats: () -> Void
    let onTapSettings: () -> Void

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.distanceUnit) private var distanceUnit
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var scenePhase
    @State private var roadTime: RoadSceneTime = .day
    @ObservedObject private var settings = SettingsManager.shared
    @ObservedObject private var plus = PlusAccess.shared
    @ObservedObject private var photos = ProfilePhotoStore.shared

    private var hasPhotos: Bool { isForeign ? !(publicProfile?.photos ?? []).isEmpty : !photos.photos.isEmpty }

    /// Эффективное оформление для показа. Истёкший PRO возвращает обычный
    /// фон, сохраняя платный выбор в настройках.
    private var chosenCover: ProfileBackground? {
        let effective = background.effective(isPlus: paidCosmetics)
        return effective == .none ? nil : effective
    }
    private var hasCover: Bool { chosenCover != nil }
    private var showsRoad: Bool { !hasCover && !hasPhotos }
    private var colors: AppTheme.Colors { AppTheme.colors(for: scheme) }
    private var ink: Color { hasCover ? .white : colors.text }
    private var secondaryInk: Color { hasCover ? .white.opacity(0.85) : colors.textSecondary }
    private var rule: Color { hasCover ? .white.opacity(0.22) : AppTheme.accent.opacity(0.18) }

    private var paidCosmetics: Bool { isForeign ? publicProfile?.showsPaidCosmetics ?? false : plus.isPlus }
    private var frame: AvatarFrame {
        .effective(id: isForeign ? publicProfile?.avatarFrame : settings.avatarFrame, isPlus: paidCosmetics)
    }
    private var showsBadge: Bool {
        if isForeign {
            return isOwnProfilePreview
                ? PlusBadgeVisibility.shows(isPlus: paidCosmetics, isOwn: true, showsOwnBadge: settings.showPlusBadge)
                : publicProfile?.isPlus == true
        }
        return PlusBadgeVisibility.shows(isPlus: plus.isPlus, isOwn: true, showsOwnBadge: settings.showPlusBadge)
    }

    var body: some View {
        VStack(spacing: 0) {
            if hasPhotos {
                ProfileCoverPager(remotePhotos: publicProfile?.photos, isOwn: !isForeign,
                                  onSettings: isForeign ? nil : onTapSettings)
                coverPanel
            } else {
                Group {
                    if showsRoad { roadCard }
                    else { originalCard }
                }
                .padding(.horizontal, 16).padding(.top, 4)
                if !isForeign { ProfileCoverPager(isOwn: true) }
            }
        }
        .onAppear { roadTime = .current() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { roadTime = .current() }
        }
    }

    private var hasVehicle: Bool { isForeign ? publicVehicle != nil : !settings.recordableVehicles.isEmpty }

    private var coverPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            if hasVehicle {
                ProfileGarageHeader(isForeign: isForeign, onCoverEdge: true, publicVehicle: publicVehicle,
                                    showsPaidCosmetics: paidCosmetics, ink: ink, secondaryInk: secondaryInk,
                                    onTap: onTapVehicle, onAdd: onAddVehicle)
                    .padding(.top, -82)
            }
            identityRow
            if isForeign { followersLine }
            if let bio, !bio.isEmpty {
                Text(bio).font(.interScaled(15, relativeTo: .subheadline)).foregroundStyle(ink)
                    .fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("profile_bio")
            }
            if showsStats { statsRow.padding(.top, 4) }
        }
        .padding(.horizontal, 16).padding(.bottom, 12)
        .padding(.top, (isForeign ? publicVehicle != nil : !settings.recordableVehicles.isEmpty) ? 0 : 18)
        .background {
            if let chosenCover { chosenCover.view().overlay(.black.opacity(0.64)) }
            else { colors.bg }
        }
    }

    private var followersLine: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 4) { followerButtons }
            VStack(alignment: .leading, spacing: 4) { followerButtons }
        }.font(.interScaled(13, relativeTo: .footnote)).foregroundStyle(secondaryInk)
    }

    @ViewBuilder private var followerButtons: some View {
        let followers = publicProfile?.followerCount ?? 0
        let following = publicProfile?.followingCount ?? 0
        Button(action: onFollowers) {
            Text("\(followers) " + AppStrings.followersCaption(lang.language, n: followers)).frame(minHeight: 28)
        }.buttonStyle(PressableCardStyle()).accessibilityIdentifier("profile_followers")
        Text("·").accessibilityHidden(true)
        Button(action: onFollowing) {
            Text("\(following) " + AppStrings.followingCaption(lang.language, n: following)).frame(minHeight: 28)
        }.buttonStyle(PressableCardStyle()).accessibilityIdentifier("profile_following")
    }

    private var originalCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            identityRow
            if let bio, !bio.isEmpty {
                Text(bio).font(.interScaled(14, relativeTo: .subheadline))
                    .foregroundStyle(ink).lineLimit(3)
                    .accessibilityIdentifier("profile_bio")
            }
            ProfileGarageHeader(isForeign: isForeign, publicVehicle: publicVehicle,
                                showsPaidCosmetics: paidCosmetics, ink: ink, secondaryInk: secondaryInk,
                                onTap: onTapVehicle, onAdd: onAddVehicle)
            if isForeign { followersLine }
            if showsStats {
                Rectangle().fill(rule).frame(height: 1)
                statsRow
            }
        }
        .padding(20)
        .background {
            if let chosenCover {
                chosenCover.view()
                    .overlay(.black.opacity(0.64))
            } else {
                defaultBackdrop
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(hasCover ? .clear : AppTheme.accent.opacity(0.22), lineWidth: 1)
        }
    }

    private var roadCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 18) {
                identityRow
                if let bio, !bio.isEmpty {
                    Text(bio).font(.interScaled(14, relativeTo: .subheadline))
                        .foregroundStyle(ink).fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("profile_bio")
                }
            }
            .padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 14)
            ProfileGarageHeader(isForeign: isForeign, publicVehicle: publicVehicle,
                                showsPaidCosmetics: paidCosmetics, roadTime: roadTime,
                                ink: ink, secondaryInk: secondaryInk,
                                onTap: onTapVehicle, onAdd: onAddVehicle)
            VStack(alignment: .leading, spacing: 18) {
                if isForeign { followersLine }
                if showsStats {
                    Rectangle().fill(rule).frame(height: 1)
                    statsRow
                }
            }
            .padding(.horizontal, 20).padding(.top, 4).padding(.bottom, 20)
        }
        .background(colors.roadHeroCard)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(AppTheme.accent.opacity(0.22), lineWidth: 1)
        }
    }

    /// The card with a warm accent tint: set apart from the white cards under
    /// it, but still lighter than any paid cover.
    private var defaultBackdrop: some View {
        ZStack {
            colors.card
            AppTheme.accent.opacity(scheme == .dark ? 0.16 : 0.08)
        }
    }

    private var identityRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 12) {
                Button {
                    Haptics.tap()
                    onTapProfile()
                } label: {
                    Text(avatarEmoji)
                        .font(.inter(hasPhotos ? 26 : 32))
                        .frame(width: hasPhotos ? 46 : 60, height: hasPhotos ? 46 : 60)
                        .background(hasCover ? .white.opacity(0.16) : colors.cardAlt, in: Circle())
                        .avatarFrame(
                            frame,
                            lineWidth: 3)
                }
                .buttonStyle(PressableCardStyle())
                .accessibilityLabel(AppStrings.myProfileTitle(lang.language))
                .accessibilityIdentifier("profile_avatar")
                .disabled(isForeign)

                if !typeSize.isAccessibilitySize {
                    identityText
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Spacer(minLength: 0)
                }
                if let followTitle, !typeSize.isAccessibilitySize { followButton(followTitle) }
                if !isForeign && !hasPhotos {
                    Button {
                        Haptics.tap()
                        onTapSettings()
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 19, weight: .medium))
                            .foregroundStyle(secondaryInk)
                            .frame(width: 44, height: 44)
                            .contentShape(Circle())
                    }
                    .buttonStyle(PressableCardStyle())
                    .accessibilityLabel(AppStrings.settingsTitle(lang.language))
                    .accessibilityIdentifier("profile_gear")
                }
            }
            if typeSize.isAccessibilitySize {
                identityText
                if let followTitle { followButton(followTitle) }
            }
        }
    }

    private func nameText(_ scale: CGFloat, _ text: String? = nil) -> some View {
        Text(text ?? name)
            .font(.interScaled(21 * scale, weight: .bold, relativeTo: .title3))
            .tracking(-0.3 * scale)
            .foregroundStyle(isNamePlaceholder ? secondaryInk : ink)
    }

    private func twoLineName(_ lines: (String, String), _ scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            nameText(scale, lines.0).lineLimit(1)
            nameText(scale, lines.1).lineLimit(1)
        }
        .accessibilityElement(children: .combine)
    }

    /// The name split at the space that makes its two lines closest in
    /// length; nil for a single word.
    static func nameLines(_ name: String) -> (String, String)? {
        let words = name.split(separator: " ").map(String.init)
        guard words.count > 1 else { return nil }
        let split = (1..<words.count).min { a, b in
            abs(words[..<a].joined(separator: " ").count - words[a...].joined(separator: " ").count)
                < abs(words[..<b].joined(separator: " ").count - words[b...].joined(separator: " ").count)
        } ?? 1
        return (words[..<split].joined(separator: " "), words[split...].joined(separator: " "))
    }

    private var identityText: some View {
        VStack(alignment: .leading, spacing: 2) {
            Button {
                Haptics.tap()
                if isForeign { onCopyName?() } else { onTapProfile() }
            } label: {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    // One line that shrinks in steps to half size; a name too
                    // long even then wraps at the space, never inside a word.
                    // A long surname broke by letter onto a third line (owner,
                    // 5 Nov 2026).
                    ViewThatFits(in: .horizontal) {
                        nameText(1).lineLimit(1)
                        nameText(0.9).lineLimit(1)
                        nameText(0.8).lineLimit(1)
                        nameText(0.7).lineLimit(1)
                        nameText(0.6).lineLimit(1)
                        nameText(0.5).lineLimit(1)
                        if let lines = Self.nameLines(name) {
                            twoLineName(lines, 1)
                            twoLineName(lines, 0.9)
                            twoLineName(lines, 0.8)
                            twoLineName(lines, 0.7)
                            twoLineName(lines, 0.6)
                            twoLineName(lines, 0.5)
                        }
                        nameText(0.5).lineLimit(2)
                    }
                    .accessibilityIdentifier(isForeign ? "profile_display_name" : "profile_name_text")
                    if showsBadge {
                        ProBadge(height: 16)
                    }
                }
                .frame(minHeight: hasPhotos ? 26 : 32, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableCardStyle())
            .onLongPressGesture { onCopyName?() }
            .accessibilityIdentifier(isForeign ? "profile_copy_name" : "profile_name")

            Button {
                Haptics.tap()
                onTapLevel()
            } label: {
                HStack(spacing: 5) {
                    Text("LVL \(level)")
                        .font(.custom("Handjet-Black", size: 17, relativeTo: .subheadline))
                        .foregroundStyle(hasCover ? .white : showsRoad ? colors.roadHeroAccent : AppTheme.accent)
                    Text(rankTitle)
                        .font(.interScaled(12, weight: .medium, relativeTo: .caption))
                        .foregroundStyle(secondaryInk)
                    if detailsEnabled {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(secondaryInk)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: hasPhotos ? 18 : 26, alignment: .leading)
                .padding(.vertical, hasPhotos ? 13 : 9)
                .contentShape(Rectangle())
                .padding(.vertical, hasPhotos ? -13 : -9)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(isForeign ? "public_lvl_pill" : "profile_lvl_pill")
            .disabled(!detailsEnabled)
            if let country {
                Text(country).font(.inter(12)).foregroundStyle(secondaryInk)
                    .accessibilityIdentifier("profile_country")
            }
        }
    }

    private func followButton(_ title: String) -> some View {
        Button(action: onFollow) {
            HStack(spacing: 6) {
                if followBusy { ProgressView().tint(.white).scaleEffect(0.7) }
                Text(title).font(.interScaled(13, weight: .semibold, relativeTo: .footnote))
            }
            .foregroundStyle(.white).padding(.vertical, 8).padding(.horizontal, 12)
            .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 12))
            .padding(.vertical, 6).contentShape(Rectangle()).padding(.vertical, -6)
        }
        .buttonStyle(PressableCardStyle()).disabled(followBusy || !followEnabled)
        .accessibilityIdentifier("profile_follow")
    }

    /// Три числа во всю ширину карточки: первое у левого края, последнее у
    /// правого, промежутки поровну. Колонки по трети с выравниванием влево
    /// оставляли справа пустую треть под «регионами» (TestFlight 0.9.2 (96),
    /// 26 окт 2026: «справа пустое пространство в карточке»). Крупный шрифт
    /// доступности по-прежнему ставит их столбиком.
    private var statsRow: some View {
        Button {
            Haptics.tap()
            onTapStats()
        } label: {
            Group {
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 16) { statColumns(stretch: true) }
                } else {
                    HStack(alignment: .top, spacing: 12) {
                        statColumns(stretch: false)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityIdentifier("profile_stats_strip")
        .disabled(!detailsEnabled || (isForeign && privacyStats))
    }

    @ViewBuilder
    private func statColumns(stretch: Bool) -> some View {
        column(value: privacyStats ? "••••" : "\(trips)",
               label: privacyStats ? AppStrings.trips(lang.language) : AppStrings.nounTrips(lang.language, trips),
               stretch: stretch)
        if !stretch { Spacer(minLength: 0) }
        let distance = Measure.distanceParts(km: km, unit: distanceUnit, lang: lang.language)
        column(value: privacyStats ? "••••" : distance.value,
               label: privacyStats ? AppStrings.statsKmTotal(lang.language, unit: distanceUnit)
                                   : AppStrings.statsKmTotal(lang.language, unitLabel: distance.unit),
               stretch: stretch)
        if !stretch { Spacer(minLength: 0) }
        column(value: privacyStats ? "••••" : "\(regions)",
               label: privacyStats ? AppStrings.statsRegions(lang.language) : AppStrings.nounRegions(lang.language, regions),
               stretch: stretch)
    }

    private func column(value: String, label: String, stretch: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.interScaled(hasPhotos ? 19 : 22, weight: hasPhotos ? .heavy : .bold, relativeTo: .title3).monospacedDigit())
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.interScaled(11, weight: .medium, relativeTo: .caption))
                .foregroundStyle(secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: stretch ? .infinity : nil, alignment: .leading)
    }
}
