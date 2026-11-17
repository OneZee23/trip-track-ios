import SwiftUI

// MARK: - Строки и группы экранов настроек (0.9.6)

/// Группа экрана настроек: заголовок над карточкой, строки, подпись под ней.
///
/// Решение владельца 17 ноября 2026 («настройки выбиваются из общего удобного
/// дизайна», выбран вариант B): настройки и всё, что из них открывается, —
/// обычные экраны стека «Я», собранные тем же языком, что сам «Я». Заголовок
/// группы — `ProfileSectionLabel`, тот же, что «Черновики»; карточка —
/// `surfaceCard`; подпись — 13 вторичным цветом. Плиток со значками у строк
/// нет нигде: из двенадцати плиток подряд и складывался вид системного
/// приложения «Настройки».
///
/// Разделители между строками ставит зовущий (`SettingsRowDivider`), а не
/// группа: строки внутри бывают условными, и группа не знает, какая из них
/// окажется последней.
struct SettingsGroup<Content: View>: View {
    var title: String?
    /// Строка-пояснение между заголовком и карточкой («Что видно в профиле»).
    var intro: String?
    var footnote: String?
    @ViewBuilder var content: () -> Content

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let c = AppTheme.colors(for: scheme)
        VStack(alignment: .leading, spacing: 0) {
            if let title {
                ProfileSectionLabel(text: title)
                    .accessibilityAddTraits(.isHeader)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, intro == nil ? 10 : 4)
            }
            if let intro {
                Text(intro)
                    .font(.interScaled(13))
                    .foregroundStyle(c.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 10)
            }
            VStack(spacing: 0) { content() }
                // Подсветка нажатой строки не вылезает за скругление карточки.
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .surfaceCard(cornerRadius: 16)
            if let footnote {
                Text(footnote)
                    .font(.interScaled(13))
                    .foregroundStyle(c.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Линия между строками: от начала текста строки до правого края карточки.
struct SettingsRowDivider: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Rectangle()
            .fill(AppTheme.colors(for: scheme).borderBright)
            .frame(height: 1)
            .padding(.leading, SettingsRowMetrics.inset)
    }
}

enum SettingsRowMetrics {
    /// Поле строки по горизонтали; от него же отступает разделитель.
    static let inset: CGFloat = 16
    /// Строка с переключателем — 31 pt системного тумблера и воздух вокруг.
    static let minHeight: CGFloat = 52
}

/// Строка настроек: название 16, подпись 13, справа значение, стрелка или
/// переключатель.
///
/// Правило стрелки прежнее (11 октября 2026): стрелка — у строки, которая
/// ОТКРЫВАЕТ экран; строка выбора значения (язык, тема, единицы) показывает
/// значение без стрелки, потому что открывает лист с вариантами, а не экран.
struct SettingsRow<Trailing: View>: View {
    let title: String
    var subtitle: String?
    var titleColor: Color?
    /// Готовый текст «?»-подсказки у названия; nil — подсказки нет.
    var hint: String?
    /// False, пока значение не приехало с сервера: строка бледнеет и не
    /// принимает нажатий, чтобы не сохранить догадку.
    var isEnabled = true
    /// На крупном шрифте значение уходит под название, а не сжимает его.
    /// Переключателю это не нужно: он узкий и остаётся справа.
    var stacksTrailingAtAccessibilitySize = true
    var action: (() -> Void)?
    @ViewBuilder var trailing: () -> Trailing

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let c = AppTheme.colors(for: scheme)
        let stacked = dynamicTypeSize.isAccessibilitySize && stacksTrailingAtAccessibilitySize
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))

        let row = layout {
            labels(c)
                .frame(maxWidth: .infinity, alignment: .leading)
            trailing()
        }
        .padding(.horizontal, SettingsRowMetrics.inset)
        .padding(.vertical, 12)
        .frame(minHeight: SettingsRowMetrics.minHeight)
        .contentShape(Rectangle())
        .opacity(isEnabled ? 1 : 0.55)
        .animation(.easeOut(duration: 0.2), value: isEnabled)

        if let action {
            Button {
                Haptics.tap()
                action()
            } label: {
                row
            }
            .buttonStyle(SettingsRowButtonStyle())
            .disabled(!isEnabled)
        } else {
            row
        }
    }

    private func labels(_ c: AppTheme.Colors) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.interScaled(16, weight: .medium))
                    .foregroundStyle(titleColor ?? c.text)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if let hint {
                    SettingsHintButton(text: hint)
                }
            }
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.interScaled(13))
                    .foregroundStyle(c.textSecondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

extension SettingsRow where Trailing == EmptyView {
    init(
        title: String,
        subtitle: String? = nil,
        titleColor: Color? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.titleColor = titleColor
        self.action = action
        self.trailing = { EmptyView() }
    }
}

/// Значение справа в строке: «Русский», «Светлая», «км».
struct SettingsValueText: View {
    let text: String
    var tint: Color?

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Text(text)
            .font(.interScaled(15))
            .foregroundStyle(tint ?? AppTheme.colors(for: scheme).textSecondary)
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Системный переключатель в цвете приложения, без уменьшения: прежние
/// 0.9 от системного размера и были частью «мелко и плотно».
struct SettingsSwitch: View {
    /// Имя для VoiceOver: подпись у самого переключателя скрыта, её роль
    /// играет название строки слева.
    let title: String
    let isOn: Binding<Bool>
    var isEnabled = true

    var body: some View {
        Toggle(title, isOn: isOn)
            .labelsHidden()
            .tint(AppTheme.accent)
            .disabled(!isEnabled)
    }
}

/// Отклик строки под пальцем: подсветка на всю ширину карточки, без
/// уменьшения. `PressableCardStyle` сжимает всю карточку, а здесь нажата одна
/// строка из нескольких, и сжатие одной строки внутри карточки читалось бы
/// как сбой вёрстки.
struct SettingsRowButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var scheme

    func makeBody(configuration: Configuration) -> some View {
        let c = AppTheme.colors(for: scheme)
        configuration.label
            .background(c.text.opacity(configuration.isPressed ? 0.06 : 0))
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

extension String {
    /// Первая буква заглавная по правилам языка (турецкое «i» → «İ»),
    /// остальные не трогаются. Подписи строк настроек жили строчными
    /// («отзывы и идеи»), а на «Я» подписи пишутся с заглавной.
    func sentenceCased(_ lang: LanguageManager.Language) -> String {
        guard let first = first else { return self }
        return String(first).uppercased(with: lang.locale) + dropFirst()
    }
}
