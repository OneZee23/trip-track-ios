import SwiftUI

// MARK: - Section Label

/// Heading above the account-page cards («Синхронизация», «Приватность»,
/// «Аккаунт»). Since 0.8.9 it is the house section heading, the same as «Я»
/// and the settings it opens from; it was 12 pt grey capitals. Kept as a
/// name so its callers read the same. Vertical rhythm (14–18pt above / 8pt
/// below) is handled by callers.
struct AccountSectionLabel: View {
    let text: String

    var body: some View {
        ProfileSectionLabel(text: text)
    }
}

// MARK: - Settings Row

/// Строка экрана «Аккаунт и синхронизация» — той же меры, что строки
/// «Настроек» (`SettingsRow`): название 16, подпись 13, поля 16 и 12, без
/// значка (0.9.6, решение владельца: у строк настроек значков нет). Своим
/// типом осталась ради кнопок экрана, которые оборачивают строку целиком и
/// красят название в красный у необратимых действий.
struct AccountSettingsRow<Trailing: View>: View {
    let title: String
    var titleColor: Color?
    var subtitle: String?
    var showsDivider: Bool = false
    @ViewBuilder var trailing: () -> Trailing

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let c = AppTheme.colors(for: scheme)
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.interScaled(16, weight: .medium))
                        .foregroundStyle(titleColor ?? c.text)
                        .fixedSize(horizontal: false, vertical: true)
                    if let subtitle {
                        Text(subtitle)
                            .font(.interScaled(13))
                            .foregroundStyle(c.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                trailing()
            }
            .padding(.horizontal, SettingsRowMetrics.inset)
            .padding(.vertical, 12)
            .frame(minHeight: SettingsRowMetrics.minHeight)
            .contentShape(Rectangle())

            if showsDivider {
                SettingsRowDivider()
            }
        }
    }
}

// MARK: - Formatting

enum AccountFormat {
    /// «a•••@icloud.com» — first character of the local part + bullet mask +
    /// full domain (Figma F11). Pure and total: degenerate inputs (empty,
    /// no `@`, `@`-first, single-char local part) return safely instead of
    /// crashing or leaking the full address.
    static func maskedEmail(_ email: String) -> String {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return "" }
        guard let atIndex = trimmed.firstIndex(of: "@") else {
            // Not an email shape — still never echo the raw string back.
            return "\(first)•••"
        }
        let domain = trimmed[trimmed.index(after: atIndex)...]
        guard atIndex != trimmed.startIndex else {
            // "@domain" — no local part to take a first character from.
            return "•••@\(domain)"
        }
        return "\(first)•••@\(domain)"
    }
}
