import SwiftUI
import WidgetKit

struct ContentView: View {
    @State private var isPressed = false
    @State private var showBirthDatePage = false
    @State private var savedBirthDate: Date?

    init() {
        _savedBirthDate = State(initialValue: BirthDateRecordStore.savedBirthDate)
    }

    var body: some View {
        NavigationStack {
            if let savedBirthDate {
                LifeProgressResultView(birthDate: savedBirthDate, animateGrid: false)
            } else {
                landingView
                    .navigationDestination(isPresented: $showBirthDatePage) {
                        BirthDateEntryView()
                            .navigationBarBackButtonHidden(true)
                    }
            }
        }
        .preferredColorScheme(.light)
    }

    private var landingView: some View {
        ZStack {
            PaperBackground()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer(minLength: 94)

                HeroCopy()
                    .padding(.horizontal, 44)

                Spacer(minLength: 22)

                PaperPlaneDoodle()
                    .frame(maxWidth: 330)
                    .aspectRatio(1.55, contentMode: .fit)
                    .padding(.horizontal, 28)

                Spacer(minLength: 40)

                Button {
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.7)) {
                        isPressed.toggle()
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                        showBirthDatePage = true
                    }
                } label: {
                    Text("开始计算我的 4000 周")
                        .handwritten(size: 15, weight: .semibold)
                        .foregroundStyle(.white)
                        .frame(width: 284)
                        .frame(height: 56)
                        .background {
                            HandDrawnButtonShape()
                                .fill(.black)
                                .overlay {
                                    HandDrawnButtonShape()
                                        .stroke(.white.opacity(0.16), lineWidth: 1.3)
                                        .padding(2)
                                }
                        }
                        .shadow(color: .black.opacity(0.14), radius: 4, y: 3)
                }
                .buttonStyle(.plain)
                .scaleEffect(isPressed ? 0.985 : 1)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 40)
                .padding(.bottom, 64)
            }
        }
    }
}

private enum BirthDateRecordStore {
    private static let didCompleteKey = "fourThousandWeeks.didCompleteBirthDateFlow"
    private static let birthDateKey = "fourThousandWeeks.birthDateTimestamp"
    private static let gridAnimationShownKey = "fourThousandWeeks.gridAnimationShown"
    private static let sharedSuiteName = "group.com.fourthousandweeks"
    private static let sharedBirthDateKey = "birthDateTimeInterval"

    static var savedBirthDate: Date? {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: didCompleteKey) else {
            return nil
        }

        let timestamp = defaults.double(forKey: birthDateKey)
        guard timestamp > 0 else {
            return nil
        }

        let birthDate = Date(timeIntervalSince1970: timestamp)
        saveSharedBirthDate(birthDate, reloadWidget: false)
        return birthDate
    }

    static func save(birthDate: Date) -> Bool {
        let defaults = UserDefaults.standard
        let shouldAnimateGrid = !defaults.bool(forKey: gridAnimationShownKey)
        defaults.set(true, forKey: didCompleteKey)
        defaults.set(birthDate.timeIntervalSince1970, forKey: birthDateKey)
        defaults.set(true, forKey: gridAnimationShownKey)
        saveSharedBirthDate(birthDate, reloadWidget: true)
        return shouldAnimateGrid
    }

    private static func saveSharedBirthDate(_ birthDate: Date, reloadWidget: Bool) {
        guard let defaults = UserDefaults(suiteName: sharedSuiteName) else {
            assertionFailure("Missing shared App Group defaults: \(sharedSuiteName)")
            return
        }

        defaults.set(birthDate.timeIntervalSince1970, forKey: sharedBirthDateKey)
        defaults.synchronize()

        if reloadWidget {
            WidgetCenter.shared.reloadTimelines(ofKind: "FourThousandWeeksWidget")
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}

private struct BirthDateEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var birthDate = Calendar.current.date(from: DateComponents(year: 1998, month: 5, day: 20)) ?? .now
    @State private var isChoosingDate = false
    @State private var showResultPage = false
    @State private var shouldAnimateResultGrid = false

    var body: some View {
        ZStack {
            PaperBackground()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 23, weight: .regular))
                            .foregroundStyle(Color.ink)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)

                    Spacer()
                }
                .padding(.top, 24)
                .padding(.horizontal, 24)

                Spacer(minLength: 68)

                Text("你的出生日期是？")
                    .handwritten(size: 23, weight: .regular)
                    .foregroundStyle(Color.ink)

                DateTapeField(date: birthDate) {
                    isChoosingDate = true
                }
                    .frame(width: 266, height: 72)
                    .padding(.top, 42)

                Spacer(minLength: 136)

                Button {
                    shouldAnimateResultGrid = BirthDateRecordStore.save(birthDate: birthDate)
                    showResultPage = true
                } label: {
                    Text("开始计算")
                        .handwritten(size: 19, weight: .semibold)
                        .foregroundStyle(.white)
                        .frame(width: 284, height: 58)
                        .background {
                            HandDrawnButtonShape()
                                .fill(.black)
                                .overlay {
                                    HandDrawnButtonShape()
                                        .stroke(.white.opacity(0.14), lineWidth: 1.2)
                                        .padding(2)
                                }
                        }
                        .shadow(color: .black.opacity(0.12), radius: 3, y: 2)
                }
                .buttonStyle(.plain)

                PrivacyNote()
                    .padding(.top, 24)

                Spacer(minLength: 52)
            }
        }
        .sheet(isPresented: $isChoosingDate) {
            DatePickerSheet(date: $birthDate)
                .presentationDetents([.height(360)])
                .presentationDragIndicator(.visible)
        }
        .navigationDestination(isPresented: $showResultPage) {
            LifeProgressResultView(birthDate: birthDate, animateGrid: shouldAnimateResultGrid)
                .navigationBarBackButtonHidden(true)
        }
    }
}

private struct LifeProgressResultView: View {
    @Environment(\.scenePhase) private var scenePhase
    let birthDate: Date
    let animateGrid: Bool
    @State private var gridIsLit = false
    @State private var currentDate = Date.now

    private let refreshTimer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    private var progress: LifeProgress {
        LifeProgress(birthDate: birthDate, now: currentDate)
    }

    var body: some View {
        ZStack {
            PaperBackground()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Color.clear
                    .frame(height: 12)

                Text("你已经走过了")
                    .handwritten(size: 23, weight: .regular)
                    .foregroundStyle(Color.ink)

                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(verbatim: "\(progress.elapsedWeeks)")
                        .handwritten(size: 45, weight: .regular)
                        .foregroundStyle(Color.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)

                    Text("周")
                        .handwritten(size: 27, weight: .regular)
                        .foregroundStyle(Color.ink)
                }
                .padding(.top, 8)

                HStack(alignment: .center, spacing: 10) {
                    Text("人生进度")
                        .handwritten(size: 20, weight: .regular)
                        .foregroundStyle(Color.ink.opacity(0.82))

                    ZStack {
                        HandDrawnOval()
                            .stroke(Color.honey.opacity(0.86), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                            .frame(width: 66, height: 34)
                            .rotationEffect(.degrees(-5))

                        Text("\(progress.progressPercent)%")
                            .handwritten(size: 20, weight: .regular)
                            .foregroundStyle(Color.ink)
                            .offset(y: -1)
                    }
                }
                .padding(.top, 2)

                WeekProgressGrid(filledCells: progress.filledGridCells, isLit: gridIsLit)
                    .frame(width: 360, height: 242)
                    .padding(.top, 34)

                Color.clear
                    .frame(height: 78)

                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("还剩")
                        .handwritten(size: 27, weight: .regular)
                        .foregroundStyle(Color.ink.opacity(0.82))

                    RemainingWeeksBadge(progress: progress)

                    Text("周")
                        .handwritten(size: 27, weight: .regular)
                        .foregroundStyle(Color.ink.opacity(0.82))
                }
                .padding(.bottom, 64)
            }
        }
        .preferredColorScheme(.light)
        .onAppear {
            currentDate = .now
            guard animateGrid else {
                gridIsLit = true
                return
            }

            gridIsLit = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                gridIsLit = true
            }
        }
        .onReceive(refreshTimer) { date in
            currentDate = date
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                currentDate = .now
            }
        }
    }
}

private struct RemainingWeeksBadge: View {
    let progress: LifeProgress

    private let maxWidth: CGFloat = 166
    private let height: CGFloat = 78

    private var fillRatio: CGFloat {
        CGFloat(progress.remainingWeeks) / CGFloat(LifeProgress.totalWeeks)
    }

    private var fillWidth: CGFloat {
        max(18, maxWidth * min(1, max(0, fillRatio)))
    }

    private var fillGradient: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: Color.lifeGreen.opacity(0.48), location: 0),
                .init(color: Color.lifeGreen.opacity(0.30), location: 0.56),
                .init(color: Color.lifeGreen.opacity(0.06), location: 1)
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    var body: some View {
        ZStack(alignment: .leading) {
            fillGradient
                .frame(width: fillWidth, height: height)
                .mask(alignment: .leading) {
                    RemainingBadgeShape()
                        .frame(width: maxWidth, height: height)
                }

            RemainingBadgeShape()
                .stroke(Color.ink.opacity(0.10), style: StrokeStyle(lineWidth: 1.1, lineCap: .round, lineJoin: .round))
                .frame(width: maxWidth, height: height)

            Text(verbatim: "\(progress.remainingWeeks)")
                .handwritten(size: 46, weight: .regular)
                .tracking(4.2)
                .foregroundStyle(Color.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .frame(width: maxWidth, height: height)
        }
        .frame(width: maxWidth, height: height)
    }
}

private struct RemainingBadgeShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + rect.width * 0.08, y: rect.midY + rect.height * 0.02))
        path.addCurve(
            to: CGPoint(x: rect.minX + rect.width * 0.45, y: rect.minY + rect.height * 0.06),
            control1: CGPoint(x: rect.minX + rect.width * 0.12, y: rect.minY + rect.height * 0.20),
            control2: CGPoint(x: rect.minX + rect.width * 0.27, y: rect.minY + rect.height * 0.07)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX + rect.width * 0.95, y: rect.minY + rect.height * 0.23),
            control1: CGPoint(x: rect.minX + rect.width * 0.64, y: rect.minY - rect.height * 0.02),
            control2: CGPoint(x: rect.minX + rect.width * 0.87, y: rect.minY + rect.height * 0.03)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX + rect.width * 0.90, y: rect.minY + rect.height * 0.82),
            control1: CGPoint(x: rect.maxX + rect.width * 0.05, y: rect.minY + rect.height * 0.40),
            control2: CGPoint(x: rect.maxX + rect.width * 0.02, y: rect.minY + rect.height * 0.70)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX + rect.width * 0.18, y: rect.minY + rect.height * 0.86),
            control1: CGPoint(x: rect.minX + rect.width * 0.69, y: rect.maxY + rect.height * 0.07),
            control2: CGPoint(x: rect.minX + rect.width * 0.38, y: rect.maxY - rect.height * 0.02)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX + rect.width * 0.08, y: rect.midY + rect.height * 0.02),
            control1: CGPoint(x: rect.minX - rect.width * 0.02, y: rect.minY + rect.height * 0.80),
            control2: CGPoint(x: rect.minX - rect.width * 0.03, y: rect.minY + rect.height * 0.55)
        )
        return path
    }
}

private struct LifeProgress {
    static let totalWeeks = 4000
    static let gridCells = 260

    let elapsedWeeks: Int
    let remainingWeeks: Int
    let progressPercent: Int
    let filledGridCells: Int

    init(birthDate: Date, now: Date = .now, calendar inputCalendar: Calendar = .current) {
        var calendar = inputCalendar
        calendar.timeZone = .current

        let startDate = calendar.startOfDay(for: birthDate)
        let endDate = calendar.startOfDay(for: now)
        let elapsedDays = max(0, calendar.dateComponents([.day], from: startDate, to: endDate).day ?? 0)
        let weeks = elapsedDays / 7
        let cappedWeeks = min(weeks, Self.totalWeeks)

        elapsedWeeks = weeks
        remainingWeeks = max(0, Self.totalWeeks - weeks)
        progressPercent = min(100, Int((Double(weeks) / Double(Self.totalWeeks) * 100).rounded()))
        filledGridCells = min(Self.gridCells, Int((Double(cappedWeeks) / Double(Self.totalWeeks) * Double(Self.gridCells)).rounded(.down)))
    }
}

private struct WeekProgressGrid: View {
    let filledCells: Int
    let isLit: Bool

    private let columns = Array(repeating: GridItem(.fixed(14), spacing: 4), count: 20)
    private let totalLightDuration: Double = 2.25
    private let cellLightDuration: Double = 0.18

    var body: some View {
        LazyVGrid(columns: columns, spacing: 4) {
            ForEach(0..<LifeProgress.gridCells, id: \.self) { index in
                let shouldLight = index < filledCells
                ZStack {
                    RoundedRectangle(cornerRadius: 1.3)
                        .fill(Color.gridEmpty.opacity(0.82))

                    if shouldLight {
                        RoundedRectangle(cornerRadius: 1.3)
                            .fill(Color.lifeGreen.opacity(0.76))
                            .opacity(isLit ? 1 : 0)
                            .scaleEffect(isLit ? 1 : 0.72)
                            .animation(
                                .easeOut(duration: cellLightDuration)
                                    .delay(lightDelay(for: index)),
                                value: isLit
                            )
                    }

                    RoundedRectangle(cornerRadius: 1.3)
                        .stroke(Color.white.opacity(shouldLight && isLit ? 0.54 : 0.46), lineWidth: 0.65)
                }
                .frame(width: 14, height: 14)
            }
        }
        .padding(.horizontal, 2)
    }

    private func lightDelay(for index: Int) -> Double {
        guard filledCells > 1 else {
            return 0
        }

        let clampedIndex = min(index, filledCells - 1)
        let normalized = Double(clampedIndex) / Double(filledCells - 1)
        return totalLightDuration * pow(normalized, 0.58)
    }
}

private struct DateTapeField: View {
    let date: Date
    let action: () -> Void

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy / MM / dd"
        return formatter.string(from: date)
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                TapeShape()
                    .fill(Color.tape.opacity(0.55))
                    .frame(width: 34, height: 18)
                    .rotationEffect(.degrees(-38))
                    .offset(x: -126, y: -30)

                TapeShape()
                    .fill(Color.tape.opacity(0.48))
                    .frame(width: 36, height: 18)
                    .rotationEffect(.degrees(-38))
                    .offset(x: 125, y: 31)

                HandDrawnRect()
                    .stroke(Color.ink.opacity(0.38), style: StrokeStyle(lineWidth: 1.35, lineCap: .round, lineJoin: .round))
                    .background(Color.paper.opacity(0.25))

                Text(formattedDate)
                    .handwritten(size: 24, weight: .regular)
                    .foregroundStyle(Color.ink)
                    .tracking(3)
            }
        }
        .buttonStyle(.plain)
        .contentShape(Rectangle())
    }
}

private struct DatePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var date: Date

    var body: some View {
        ZStack {
            PaperBackground()
                .ignoresSafeArea()

            VStack(spacing: 14) {
                Text("选择出生日期")
                    .handwritten(size: 20, weight: .regular)
                    .foregroundStyle(Color.ink)
                    .padding(.top, 8)

                DatePicker("", selection: $date, in: ...Date.now, displayedComponents: .date)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .environment(\.locale, Locale(identifier: "zh_CN"))
                    .frame(maxWidth: .infinity)
                    .clipped()

                Button {
                    dismiss()
                } label: {
                    Text("完成")
                        .handwritten(size: 17, weight: .semibold)
                        .foregroundStyle(.white)
                        .frame(width: 176, height: 46)
                        .background {
                            HandDrawnButtonShape()
                                .fill(.black)
                        }
                }
                .buttonStyle(.plain)
                .padding(.bottom, 12)
            }
            .padding(.horizontal, 24)
        }
        .preferredColorScheme(.light)
    }
}

private struct PrivacyNote: View {
    @State private var isExpanded = false

    var body: some View {
        VStack(spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 5) {
                    Text("隐私保护说明")
                        .handwritten(size: 13, weight: .regular)
                    Image(systemName: "info.circle")
                        .font(.system(size: 11, weight: .regular))
                }
                .foregroundStyle(Color.ink.opacity(0.45))
            }
            .buttonStyle(.plain)

            if isExpanded {
                Text("出生日期仅保存在本机，用来计算已走过和剩余的周数；不会上传、不会分享，也不会用于追踪。")
                    .handwritten(size: 10.5, weight: .regular)
                    .foregroundStyle(Color.ink.opacity(0.50))
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
                    .frame(width: 260)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

private struct HeroCopy: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 42) {
            VStack(alignment: .leading, spacing: 14) {
                Text("你的一生，")
                    .handwritten(size: 28, weight: .regular)

                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("大约有")
                        .handwritten(size: 28, weight: .regular)

                    ZStack(alignment: .bottom) {
                        YellowUnderline()
                            .stroke(Color.honey, style: StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round))
                            .frame(width: 80, height: 9)
                            .offset(y: 3)

                        Text("4000")
                            .handwritten(size: 29, weight: .medium)
                    }

                    Text("周。")
                        .handwritten(size: 28, weight: .regular)
                }
                .fixedSize(horizontal: true, vertical: false)
            }

            VStack(alignment: .leading, spacing: 17) {
                Text("现在的你，")
                    .handwritten(size: 25, weight: .regular)
                Text("正在哪一周呢？")
                    .handwritten(size: 25, weight: .regular)
            }
        }
        .foregroundStyle(Color.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PaperPlaneDoodle: View {
    var body: some View {
        Canvas { context, size in
            drawFlightPath(in: &context, size: size)
            drawSparkles(in: &context, size: size)
            drawPaperPlane(in: &context, size: size)
        }
    }

    private func drawFlightPath(in context: inout GraphicsContext, size: CGSize) {
        var path = Path()
        path.move(to: CGPoint(x: size.width * 0.08, y: size.height * 0.62))
        path.addCurve(
            to: CGPoint(x: size.width * 0.25, y: size.height * 0.45),
            control1: CGPoint(x: size.width * 0.11, y: size.height * 0.44),
            control2: CGPoint(x: size.width * 0.21, y: size.height * 0.72)
        )
        path.addCurve(
            to: CGPoint(x: size.width * 0.49, y: size.height * 0.42),
            control1: CGPoint(x: size.width * 0.31, y: size.height * 0.16),
            control2: CGPoint(x: size.width * 0.42, y: size.height * 0.48)
        )
        path.addCurve(
            to: CGPoint(x: size.width * 0.78, y: size.height * 0.32),
            control1: CGPoint(x: size.width * 0.58, y: size.height * 0.35),
            control2: CGPoint(x: size.width * 0.68, y: size.height * 0.48)
        )
        path.addCurve(
            to: CGPoint(x: size.width * 0.90, y: size.height * 0.24),
            control1: CGPoint(x: size.width * 0.83, y: size.height * 0.22),
            control2: CGPoint(x: size.width * 0.87, y: size.height * 0.23)
        )
        context.stroke(
            path,
            with: .color(Color.ink.opacity(0.34)),
            style: StrokeStyle(lineWidth: 1.45, lineCap: .round, lineJoin: .round, dash: [2.0, 7.0])
        )
    }

    private func drawPaperPlane(in context: inout GraphicsContext, size: CGSize) {
        let origin = CGPoint(x: size.width * 0.52, y: size.height * 0.15)
        let scale = size.width / 330
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: origin.x + x * scale, y: origin.y + y * scale)
        }

        var outer = Path()
        outer.move(to: point(-44, 34))
        outer.addLine(to: point(50, -2))
        outer.addLine(to: point(7, 79))
        outer.addLine(to: point(-9, 45))
        outer.closeSubpath()
        context.fill(outer, with: .color(Color.paperPlane.opacity(0.88)))
        context.stroke(outer, with: .color(Color.ink.opacity(0.58)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))

        var wing = Path()
        wing.move(to: point(-44, 34))
        wing.addLine(to: point(-3, 48))
        wing.addLine(to: point(50, -2))
        context.stroke(wing, with: .color(Color.ink.opacity(0.48)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))

        var fold = Path()
        fold.move(to: point(-3, 48))
        fold.addLine(to: point(7, 79))
        fold.addLine(to: point(18, 33))
        fold.addLine(to: point(50, -2))
        context.stroke(fold, with: .color(Color.ink.opacity(0.46)), style: StrokeStyle(lineWidth: 1.35, lineCap: .round, lineJoin: .round))

        var lowerWing = Path()
        lowerWing.move(to: point(-3, 48))
        lowerWing.addLine(to: point(18, 33))
        lowerWing.addLine(to: point(7, 79))
        lowerWing.closeSubpath()
        context.fill(lowerWing, with: .color(Color.warmYellow.opacity(0.22)))
    }

    private func drawSparkles(in context: inout GraphicsContext, size: CGSize) {
        let sparkles: [(CGFloat, CGFloat, CGFloat)] = [
            (0.08, 0.35, 5.5),
            (0.15, 0.68, 3.4),
            (0.84, 0.12, 5.2),
            (0.92, 0.30, 3.0),
            (0.76, 0.46, 2.8)
        ]

        for sparkle in sparkles {
            let center = CGPoint(x: size.width * sparkle.0, y: size.height * sparkle.1)
            var star = Path()
            star.move(to: CGPoint(x: center.x, y: center.y - sparkle.2))
            star.addLine(to: CGPoint(x: center.x + sparkle.2 * 0.38, y: center.y - sparkle.2 * 0.38))
            star.addLine(to: CGPoint(x: center.x + sparkle.2, y: center.y))
            star.addLine(to: CGPoint(x: center.x + sparkle.2 * 0.38, y: center.y + sparkle.2 * 0.38))
            star.addLine(to: CGPoint(x: center.x, y: center.y + sparkle.2))
            star.addLine(to: CGPoint(x: center.x - sparkle.2 * 0.38, y: center.y + sparkle.2 * 0.38))
            star.addLine(to: CGPoint(x: center.x - sparkle.2, y: center.y))
            star.addLine(to: CGPoint(x: center.x - sparkle.2 * 0.38, y: center.y - sparkle.2 * 0.38))
            star.closeSubpath()
            context.fill(star, with: .color(Color.honey.opacity(0.76)))
        }

        for index in 0..<9 {
            let x = size.width * (0.13 + CGFloat(index) * 0.082)
            let y = size.height * (0.56 + sin(CGFloat(index) * 1.7) * 0.16)
            let dot = CGRect(x: x, y: y, width: 2.2, height: 2.2)
            context.fill(Path(ellipseIn: dot), with: .color(Color.honey.opacity(index % 2 == 0 ? 0.64 : 0.34)))
        }
    }

    private func drawFlowers(in context: inout GraphicsContext, size: CGSize, hillY: CGFloat) {
        let flowers: [(CGFloat, CGFloat, CGFloat)] = [
            (0.14, 0, 1),
            (0.24, -10, 0.8),
            (0.82, -4, 0.9),
            (0.90, 5, 0.75)
        ]

        for flower in flowers {
            let x = size.width * flower.0
            let y = hillY + flower.1
            let scale = flower.2
            var stem = Path()
            stem.move(to: CGPoint(x: x, y: y))
            stem.addCurve(to: CGPoint(x: x + 5 * scale, y: y - 48 * scale), control1: CGPoint(x: x - 5 * scale, y: y - 16 * scale), control2: CGPoint(x: x + 9 * scale, y: y - 26 * scale))
            context.stroke(stem, with: .color(Color.leaf.opacity(0.8)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))

            var leaf = Path()
            leaf.move(to: CGPoint(x: x + 1 * scale, y: y - 18 * scale))
            leaf.addQuadCurve(to: CGPoint(x: x - 13 * scale, y: y - 25 * scale), control: CGPoint(x: x - 9 * scale, y: y - 12 * scale))
            context.stroke(leaf, with: .color(Color.leaf.opacity(0.75)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))

            let blossomCenter = CGPoint(x: x + 5 * scale, y: y - 48 * scale)
            for angle in stride(from: 0.0, to: .pi * 2, by: .pi / 2) {
                let petal = CGRect(
                    x: blossomCenter.x + cos(angle) * 7 * scale - 3.5 * scale,
                    y: blossomCenter.y + sin(angle) * 7 * scale - 3.5 * scale,
                    width: 7 * scale,
                    height: 7 * scale
                )
                context.stroke(Path(ellipseIn: petal), with: .color(Color.flower.opacity(0.82)), lineWidth: 1.2)
            }
        }
    }

    private func drawGrass(in context: inout GraphicsContext, size: CGSize, hillY: CGFloat) {
        for index in 0..<8 {
            let baseX = size.width * (0.10 + CGFloat(index) * 0.105)
            let baseY = hillY + CGFloat(index % 3) * 6
            var grass = Path()
            grass.move(to: CGPoint(x: baseX, y: baseY))
            grass.addLine(to: CGPoint(x: baseX + 4, y: baseY - 10))
            grass.move(to: CGPoint(x: baseX + 9, y: baseY + 1))
            grass.addLine(to: CGPoint(x: baseX + 14, y: baseY - 8))
            context.stroke(grass, with: .color(Color.leaf.opacity(0.5)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
        }
    }
}

private struct PaperBackground: View {
    var body: some View {
        ZStack {
            Color.paper

            Canvas { context, size in
                for index in 0..<9 {
                    let x = CGFloat((index * 89) % 337) / 337 * size.width
                    let y = CGFloat((index * 131) % 463) / 463 * size.height
                    let width = size.width * (0.20 + CGFloat(index % 3) * 0.08)
                    let height = width * (0.36 + CGFloat(index % 2) * 0.18)
                    let rect = CGRect(x: x - width / 2, y: y - height / 2, width: width, height: height)
                    context.fill(Path(ellipseIn: rect), with: .color(Color.warmPaper.opacity(index % 2 == 0 ? 0.055 : 0.035)))
                }

                for index in 0..<460 {
                    let x = CGFloat((index * 47) % 389) / 389 * size.width
                    let y = CGFloat((index * 83) % 521) / 521 * size.height
                    let dotSize = CGFloat((index * 17) % 4 + 1) * 0.55
                    let opacity = 0.010 + Double((index * 7) % 6) * 0.003
                    let dot = CGRect(x: x, y: y, width: dotSize, height: dotSize)
                    context.fill(Path(ellipseIn: dot), with: .color(.ink.opacity(opacity)))
                }

                for index in 0..<34 {
                    let y = CGFloat(index) / 33 * size.height
                    var fiber = Path()
                    fiber.move(to: CGPoint(x: -20, y: y + CGFloat((index * 3) % 9) - 4))
                    fiber.addQuadCurve(
                        to: CGPoint(x: size.width + 20, y: y + CGFloat((index * 7) % 13) - 6),
                        control: CGPoint(x: size.width * 0.47, y: y + CGFloat((index * 13) % 19) - 9)
                    )
                    context.stroke(fiber, with: .color(.ink.opacity(index % 3 == 0 ? 0.011 : 0.006)), lineWidth: 0.45)
                }

                for index in 0..<90 {
                    let startX = CGFloat((index * 71) % 401) / 401 * size.width
                    let startY = CGFloat((index * 113) % 607) / 607 * size.height
                    let length = CGFloat((index * 19) % 28 + 8)
                    let drift = CGFloat((index * 11) % 9) - 4
                    var shortFiber = Path()
                    shortFiber.move(to: CGPoint(x: startX, y: startY))
                    shortFiber.addQuadCurve(
                        to: CGPoint(x: startX + length, y: startY + drift),
                        control: CGPoint(x: startX + length * 0.5, y: startY + drift * 0.35)
                    )
                    context.stroke(shortFiber, with: .color(.ink.opacity(0.018)), style: StrokeStyle(lineWidth: 0.55, lineCap: .round))
                }
            }
        }
    }
}

private struct HandDrawnOval: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + rect.width * 0.52, y: rect.minY + 2))
        path.addCurve(
            to: CGPoint(x: rect.maxX - 3, y: rect.minY + rect.height * 0.43),
            control1: CGPoint(x: rect.minX + rect.width * 0.78, y: rect.minY - 1),
            control2: CGPoint(x: rect.maxX + 1, y: rect.minY + rect.height * 0.14)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX + rect.width * 0.49, y: rect.maxY - 1),
            control1: CGPoint(x: rect.maxX - 3, y: rect.maxY + 1),
            control2: CGPoint(x: rect.minX + rect.width * 0.74, y: rect.maxY + 4)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX + 2, y: rect.minY + rect.height * 0.52),
            control1: CGPoint(x: rect.minX + rect.width * 0.22, y: rect.maxY - 1),
            control2: CGPoint(x: rect.minX - 2, y: rect.maxY - rect.height * 0.20)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX + rect.width * 0.52, y: rect.minY + 2),
            control1: CGPoint(x: rect.minX + 1, y: rect.minY + rect.height * 0.14),
            control2: CGPoint(x: rect.minX + rect.width * 0.25, y: rect.minY)
        )
        return path
    }
}

private struct YellowUnderline: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + 4, y: rect.midY + 2))
        path.addCurve(
            to: CGPoint(x: rect.maxX - 3, y: rect.midY - 1),
            control1: CGPoint(x: rect.minX + rect.width * 0.28, y: rect.maxY + 1),
            control2: CGPoint(x: rect.minX + rect.width * 0.66, y: rect.minY + 2)
        )
        return path
    }
}

private struct HandDrawnRect: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + 3, y: rect.minY + 5))
        path.addLine(to: CGPoint(x: rect.maxX - 5, y: rect.minY + 3))
        path.addQuadCurve(to: CGPoint(x: rect.maxX - 2, y: rect.maxY - 5), control: CGPoint(x: rect.maxX + 1, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.minX + 4, y: rect.maxY - 2))
        path.addQuadCurve(to: CGPoint(x: rect.minX + 3, y: rect.minY + 5), control: CGPoint(x: rect.minX - 2, y: rect.midY))
        return path
    }
}

private struct TapeShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + 2, y: rect.minY + 2))
        path.addLine(to: CGPoint(x: rect.maxX - 3, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - 1, y: rect.maxY - 3))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - 1))
        path.closeSubpath()
        return path
    }
}

private struct HandDrawnButtonShape: Shape {
    func path(in rect: CGRect) -> Path {
        let radius: CGFloat = 11
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + radius + 3, y: rect.minY + 2))
        path.addLine(to: CGPoint(x: rect.maxX - radius - 2, y: rect.minY + 1))
        path.addQuadCurve(to: CGPoint(x: rect.maxX - 1, y: rect.minY + radius + 4), control: CGPoint(x: rect.maxX + 1, y: rect.minY + 2))
        path.addLine(to: CGPoint(x: rect.maxX - 3, y: rect.maxY - radius - 1))
        path.addQuadCurve(to: CGPoint(x: rect.maxX - radius - 4, y: rect.maxY - 1), control: CGPoint(x: rect.maxX - 1, y: rect.maxY + 1))
        path.addLine(to: CGPoint(x: rect.minX + radius + 5, y: rect.maxY - 2))
        path.addQuadCurve(to: CGPoint(x: rect.minX + 1, y: rect.maxY - radius - 3), control: CGPoint(x: rect.minX - 2, y: rect.maxY - 1))
        path.addLine(to: CGPoint(x: rect.minX + 2, y: rect.minY + radius + 2))
        path.addQuadCurve(to: CGPoint(x: rect.minX + radius + 3, y: rect.minY + 2), control: CGPoint(x: rect.minX + 1, y: rect.minY + 2))
        return path
    }
}

private extension Text {
    func handwritten(size: CGFloat, weight: Font.Weight) -> some View {
        self
            .font(.custom("MaShanZheng-Regular", size: size).weight(weight))
            .tracking(1.0)
            .lineSpacing(5)
    }
}

private extension Color {
    static let paper = Color(red: 0.982, green: 0.966, blue: 0.934)
    static let warmPaper = Color(red: 0.925, green: 0.846, blue: 0.680)
    static let tape = Color(red: 0.680, green: 0.685, blue: 0.660)
    static let ink = Color(red: 0.065, green: 0.064, blue: 0.058)
    static let honey = Color(red: 0.877, green: 0.679, blue: 0.245)
    static let warmYellow = Color(red: 0.874, green: 0.686, blue: 0.329)
    static let lifeGreen = Color(red: 0.612, green: 0.698, blue: 0.505)
    static let gridEmpty = Color(red: 0.830, green: 0.823, blue: 0.792)
    static let softBlue = Color(red: 0.548, green: 0.716, blue: 0.794)
    static let paperPlane = Color(red: 0.925, green: 0.882, blue: 0.782)
    static let leaf = Color(red: 0.400, green: 0.550, blue: 0.305)
    static let flower = Color(red: 0.842, green: 0.369, blue: 0.283)
}

#Preview {
    ContentView()
}
