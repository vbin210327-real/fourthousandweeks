import SwiftUI
import WidgetKit

private let sharedSuiteName = "group.com.fourthousandweeks"
private let birthDateKey = "birthDateTimeInterval"

struct LifeProgressEntry: TimelineEntry {
    let date: Date
    let progress: WidgetLifeProgress
}

struct FourThousandWeeksProvider: TimelineProvider {
    func placeholder(in context: Context) -> LifeProgressEntry {
        LifeProgressEntry(date: .now, progress: WidgetLifeProgress(birthDate: SharedBirthDateStore.defaultBirthDate))
    }

    func getSnapshot(in context: Context, completion: @escaping (LifeProgressEntry) -> Void) {
        completion(LifeProgressEntry(date: .now, progress: WidgetLifeProgress(birthDate: SharedBirthDateStore.birthDate)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LifeProgressEntry>) -> Void) {
        let now = Date()
        let entry = LifeProgressEntry(date: now, progress: WidgetLifeProgress(birthDate: SharedBirthDateStore.birthDate, now: now))
        let nextRefresh = Calendar.current.date(byAdding: .hour, value: 6, to: now) ?? now.addingTimeInterval(21_600)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

struct FourThousandWeeksWidget: Widget {
    let kind = "FourThousandWeeksWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FourThousandWeeksProvider()) { entry in
            FourThousandWeeksWidgetView(entry: entry)
        }
        .configurationDisplayName("四千周")
        .description("查看你已经走过的人生周数。")
        .supportedFamilies([.systemSmall, .accessoryRectangular])
        .contentMarginsDisabled()
    }
}

@main
struct FourThousandWeeksWidgetBundle: WidgetBundle {
    var body: some Widget {
        FourThousandWeeksWidget()
    }
}

private struct FourThousandWeeksWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: LifeProgressEntry

    var body: some View {
        switch family {
        case .accessoryRectangular:
            LockScreenProgressWidget(progress: entry.progress)
                .containerBackground(.clear, for: .widget)
        default:
            HomeProgressWidget(progress: entry.progress)
                .containerBackground(for: .widget) {
                    WidgetPaperTexture()
                }
        }
    }
}

private struct HomeProgressWidget: View {
    let progress: WidgetLifeProgress

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            VStack(alignment: .leading, spacing: 0) {
                Text("人生进度")
                    .widgetHandwritten(size: side * 0.145, weight: .regular)
                    .foregroundStyle(Color.widgetInk.opacity(0.68))
                    .lineLimit(1)
                    .padding(.bottom, side * 0.060)

                Text("\(progress.elapsedWeeksText) / \(WidgetLifeProgress.totalWeeksText) 周")
                    .widgetHandwritten(size: side * 0.145, weight: .regular)
                    .foregroundStyle(Color.widgetInk)
                    .minimumScaleFactor(0.64)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, side * 0.080)

                Text("\(progress.progressPercent)%")
                    .widgetHandwritten(size: side * 0.215, weight: .regular)
                    .foregroundStyle(Color.widgetInk)
                    .padding(.bottom, side * 0.070)

                WidgetProgressBar(percent: progress.progressRatio)
                    .frame(height: side * 0.060)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(.horizontal, side * 0.145)
            .padding(.top, side * 0.130)
            .padding(.bottom, side * 0.100)
        }
    }
}

private struct LockScreenProgressWidget: View {
    let progress: WidgetLifeProgress

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let titleSize = min(13, max(10, width * 0.075))
            let weeksSize = min(15, max(11, width * 0.092))
            let percentSize = min(13, max(10, width * 0.075))
            let barWidth = max(42, width - 44)

            VStack(alignment: .leading, spacing: 4) {
                Text("人生进度")
                    .font(.system(size: titleSize, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text("\(progress.elapsedWeeksText) / \(WidgetLifeProgress.totalWeeksText) 周")
                    .font(.system(size: weeksSize, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 6) {
                    Text("\(progress.progressPercent)%")
                        .font(.system(size: percentSize, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(minWidth: 32, alignment: .leading)

                    LockScreenProgressBar(percent: progress.progressRatio)
                        .frame(width: barWidth, height: 5)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
        .widgetAccentable()
        .dynamicTypeSize(.xSmall ... .large)
    }
}

private struct LockScreenProgressBar: View {
    let percent: Double

    var body: some View {
        GeometryReader { proxy in
            let ratio = max(0, min(1, percent))
            let fillWidth = max(6, proxy.size.width * ratio)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.primary.opacity(0.22))

                Capsule()
                    .fill(.primary.opacity(0.92))
                    .frame(width: fillWidth)
            }
        }
    }
}

private struct WidgetProgressBar: View {
    let percent: Double

    var body: some View {
        GeometryReader { proxy in
            let width = max(0, min(1, percent)) * proxy.size.width

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.widgetTrack.opacity(0.92))

                Capsule()
                    .fill(Color.widgetGreen.opacity(0.86))
                    .frame(width: max(10, width))
            }
        }
    }
}

private struct WidgetPaperTexture: View {
    var body: some View {
        ZStack {
            Color.widgetPaper

            Canvas { context, size in
                for index in 0..<70 {
                    let x = CGFloat((index * 37) % 211) / 211 * size.width
                    let y = CGFloat((index * 61) % 197) / 197 * size.height
                    let dotSize = CGFloat((index * 13) % 4 + 1) * 0.42
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: dotSize, height: dotSize)), with: .color(.widgetInk.opacity(0.015)))
                }

                for index in 0..<10 {
                    let y = CGFloat(index) / 9 * size.height
                    var fiber = Path()
                    fiber.move(to: CGPoint(x: -10, y: y + CGFloat((index * 5) % 7) - 3))
                    fiber.addQuadCurve(
                        to: CGPoint(x: size.width + 10, y: y + CGFloat((index * 11) % 9) - 4),
                        control: CGPoint(x: size.width * 0.52, y: y + CGFloat((index * 17) % 13) - 6)
                    )
                    context.stroke(fiber, with: .color(.widgetInk.opacity(0.011)), lineWidth: 0.35)
                }
            }
        }
    }
}

struct WidgetLifeProgress {
    static let totalWeeks = 4000
    static let totalWeeksText = "4000"

    let elapsedWeeks: Int
    let progressPercent: Int
    let progressRatio: Double
    var elapsedWeeksText: String { String(elapsedWeeks) }

    init(birthDate: Date, now: Date = .now, calendar inputCalendar: Calendar = .current) {
        var calendar = inputCalendar
        calendar.timeZone = .current
        let startDate = calendar.startOfDay(for: birthDate)
        let endDate = calendar.startOfDay(for: now)
        let elapsedDays = max(0, calendar.dateComponents([.day], from: startDate, to: endDate).day ?? 0)
        let weeks = elapsedDays / 7
        let cappedWeeks = min(weeks, Self.totalWeeks)

        elapsedWeeks = weeks
        progressRatio = Double(cappedWeeks) / Double(Self.totalWeeks)
        progressPercent = min(100, Int((Double(weeks) / Double(Self.totalWeeks) * 100).rounded()))
    }
}

private enum SharedBirthDateStore {
    static let defaultBirthDate = Calendar(identifier: .gregorian).date(from: DateComponents(year: 1998, month: 5, day: 20)) ?? .now

    static var birthDate: Date {
        let defaults = UserDefaults(suiteName: sharedSuiteName) ?? .standard
        let storedValue = defaults.double(forKey: birthDateKey)
        guard storedValue > 0 else {
            return defaultBirthDate
        }
        return Date(timeIntervalSince1970: storedValue)
    }
}

private extension Text {
    func widgetHandwritten(size: CGFloat, weight: Font.Weight) -> some View {
        self
            .font(.custom("MaShanZheng-Regular", size: size).weight(weight))
            .tracking(0.7)
            .lineSpacing(4)
    }
}

private extension Color {
    static let widgetPaper = Color(red: 0.984, green: 0.970, blue: 0.944)
    static let widgetInk = Color(red: 0.065, green: 0.064, blue: 0.058)
    static let widgetGreen = Color(red: 0.604, green: 0.704, blue: 0.500)
    static let widgetTrack = Color(red: 0.820, green: 0.812, blue: 0.786)
}
