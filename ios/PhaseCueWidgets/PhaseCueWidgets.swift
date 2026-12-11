import WidgetKit
import SwiftUI

private let appGroupId = "group.com.phasecue.widgets"

struct Top5EntryItem: Identifiable {
    let id: String
    let serial: String
    let name: String
    let dateText: String
    let daysText: String
    let statusLabel: String
}

struct PhaseCueWidgetEntry: TimelineEntry {
    let date: Date
    let top5Title: String
    let top5Empty: String
    let nextExamId: String
    let nextExamName: String
    let nextExamDays: Int
    let nextExamDaysLabel: String
    let nextExamDate: String
    let hasNextExam: Bool
    let top5: [Top5EntryItem]
    let stagePercent: Int
    let stageExamId: String
    let stageExamName: String
    let stageSummary: String
    let themeMode: String
    let accentHex: String
}

struct PhaseCueProvider: TimelineProvider {
    func placeholder(in context: Context) -> PhaseCueWidgetEntry {
        PhaseCueWidgetEntry(
            date: Date(),
            top5Title: "TOP 5 UPCOMING EXAMS",
            top5Empty: "Add exams with upcoming dates to populate Top 5.",
            nextExamId: "",
            nextExamName: "PhaseCue",
            nextExamDays: 42,
            nextExamDaysLabel: "Days Left",
            nextExamDate: "15 Mar 2027",
            hasNextExam: true,
            top5: [],
            stagePercent: 50,
            stageExamId: "",
            stageExamName: "Upcoming Exam",
            stageSummary: "2/4 Stages",
            themeMode: "dark",
            accentHex: ""
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (PhaseCueWidgetEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PhaseCueWidgetEntry>) -> Void) {
        let now = Date()
        let entry = loadEntry(referenceDate: now)
        let thirtyMinutes = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now.addingTimeInterval(1800)
        let tomorrowStart = Calendar.current.startOfDay(
            for: Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now.addingTimeInterval(86400)
        )
        let nextRefresh = min(thirtyMinutes, tomorrowStart)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadEntry(referenceDate: Date = Date()) -> PhaseCueWidgetEntry {
        let defaults = UserDefaults(suiteName: appGroupId)
        guard let raw = defaults?.string(forKey: "phasecue_widget_state"),
              let data = raw.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return PhaseCueWidgetEntry(
                date: referenceDate,
                top5Title: "TOP 5 UPCOMING EXAMS",
                top5Empty: "No Exams Added Yet",
                nextExamId: "",
                nextExamName: "No Exams Added Yet",
                nextExamDays: 0,
                nextExamDaysLabel: "Days Left",
                nextExamDate: "",
                hasNextExam: false,
                top5: [],
                stagePercent: 0,
                stageExamId: "",
                stageExamName: "",
                stageSummary: "0/0",
                themeMode: "dark",
                accentHex: ""
            )
        }

        let strings = json["strings"] as? [String: Any] ?? [:]
        let nextExam = json["nextExam"] as? [String: Any] ?? [:]
        let stageProg = json["stageProgress"] as? [String: Any] ?? [:]
        let rawTop5 = json["top5"] as? [[String: Any]] ?? []
        let widgetConfigs = (json["widgetConfigByType"] as? [String: Any])
            ?? (json["widgetConfigs"] as? [String: Any])
            ?? [:]
        let primaryConfig = (widgetConfigs["top5"] as? [String: Any])
            ?? (widgetConfigs["countdown"] as? [String: Any])
            ?? [:]
        let themeMode = (primaryConfig["themeMode"] as? String)
            ?? (json["themeMode"] as? String)
            ?? "dark"
        let accentHex = (primaryConfig["accentHex"] as? String) ?? ""

        let todayLabel = strings["today"] as? String ?? "Today"
        let pastLabel = strings["pastLabel"] as? String ?? "Past"
        let dayUnitShort = strings["dayUnitShort"] as? String ?? "d"

        let items = rawTop5.prefix(5).map { dict in
            let computed = computeDaysLeft(isoDate: dict["examDateIso"] as? String, referenceDate: referenceDate)
            let daysText: String
            if let days = computed {
                if days == 0 {
                    daysText = todayLabel
                } else if days < 0 {
                    daysText = pastLabel
                } else {
                    daysText = "\(days)\(dayUnitShort)"
                }
            } else {
                daysText = dict["daysText"] as? String ?? ""
            }
            return Top5EntryItem(
                id: dict["id"] as? String ?? UUID().uuidString,
                serial: dict["serial"] as? String ?? "01",
                name: dict["name"] as? String ?? "",
                dateText: dict["dateText"] as? String ?? "",
                daysText: daysText,
                statusLabel: dict["statusLabel"] as? String ?? ""
            )
        }

        let computedNextDays = computeDaysLeft(
            isoDate: nextExam["examDateIso"] as? String,
            referenceDate: referenceDate
        ) ?? (nextExam["daysLeft"] as? Int ?? 0)
        let daysLabel: String
        if computedNextDays < 0 {
            daysLabel = pastLabel
        } else if computedNextDays == 0 {
            daysLabel = todayLabel
        } else {
            daysLabel = strings["daysLeft"] as? String ?? "Days Left"
        }

        return PhaseCueWidgetEntry(
            date: referenceDate,
            top5Title: strings["top5Title"] as? String ?? "TOP 5 UPCOMING EXAMS",
            top5Empty: strings["top5Empty"] as? String ?? "No Exams Added Yet",
            nextExamId: nextExam["id"] as? String ?? "",
            nextExamName: nextExam["name"] as? String ?? (strings["noExamsYet"] as? String ?? "No Exams Added Yet"),
            nextExamDays: max(0, computedNextDays),
            nextExamDaysLabel: daysLabel,
            nextExamDate: nextExam["dateText"] as? String ?? "",
            hasNextExam: nextExam["hasExam"] as? Bool ?? false,
            top5: items,
            stagePercent: stageProg["percent"] as? Int ?? 0,
            stageExamId: stageProg["examId"] as? String ?? "",
            stageExamName: stageProg["examName"] as? String ?? "",
            stageSummary: "\(stageProg["completedCount"] as? Int ?? 0)/\(stageProg["totalCount"] as? Int ?? 0)",
            themeMode: themeMode,
            accentHex: accentHex
        )
    }

    private func computeDaysLeft(isoDate: String?, referenceDate: Date) -> Int? {
        guard let isoDate, isoDate.count >= 10 else { return nil }
        let datePart = String(isoDate.prefix(10))
        let parts = datePart.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2]) else {
            return nil
        }
        var targetComps = DateComponents()
        targetComps.year = year
        targetComps.month = month
        targetComps.day = day
        let cal = Calendar.current
        guard let targetDay = cal.date(from: targetComps) else { return nil }
        let todayStart = cal.startOfDay(for: referenceDate)
        return cal.dateComponents([.day], from: todayStart, to: targetDay).day
    }
}

private struct WidgetThemePalette {
    let isDark: Bool
    let backgroundGradient: LinearGradient
    let primaryText: Color
    let secondaryText: Color
    let accentColor: Color
    let goldColor: Color
    let dividerColor: Color

    init(themeMode: String, accentHex: String, systemScheme: ColorScheme) {
        let dark: Bool
        switch themeMode.lowercased() {
        case "light":
            dark = false
        case "system":
            dark = (systemScheme == .dark)
        default:
            dark = true
        }
        self.isDark = dark
        if dark {
            self.backgroundGradient = LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.08, green: 0.12, blue: 0.27),
                    Color(red: 0.03, green: 0.05, blue: 0.13)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            self.primaryText = .white
            self.secondaryText = Color(red: 0.61, green: 0.65, blue: 0.76)
            self.accentColor = Color.fromHex(accentHex) ?? Color(red: 0.78, green: 0.65, blue: 1.0)
            self.goldColor = Color(red: 0.96, green: 0.77, blue: 0.37)
            self.dividerColor = Color.white.opacity(0.15)
        } else {
            self.backgroundGradient = LinearGradient(
                gradient: Gradient(colors: [
                    Color.white,
                    Color(red: 0.93, green: 0.95, blue: 0.99)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            self.primaryText = Color(red: 0.07, green: 0.09, blue: 0.15)
            self.secondaryText = Color(red: 0.32, green: 0.38, blue: 0.48)
            self.accentColor = Color.fromHex(accentHex) ?? Color(red: 0.40, green: 0.22, blue: 0.91)
            self.goldColor = Color(red: 0.62, green: 0.42, blue: 0.0)
            self.dividerColor = Color(red: 0.80, green: 0.84, blue: 0.92)
        }
    }
}

private extension Color {
    static func fromHex(_ raw: String) -> Color? {
        let hex = raw.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        guard hex.count == 6 || hex.count == 8, let value = UInt64(hex, radix: 16) else {
            return nil
        }
        let r, g, b: Double
        if hex.count == 8 {
            r = Double((value >> 16) & 0xFF) / 255.0
            g = Double((value >> 8) & 0xFF) / 255.0
            b = Double(value & 0xFF) / 255.0
        } else {
            r = Double((value >> 16) & 0xFF) / 255.0
            g = Double((value >> 8) & 0xFF) / 255.0
            b = Double(value & 0xFF) / 255.0
        }
        return Color(red: r, green: g, blue: b)
    }
}

private extension View {
    @ViewBuilder
    func phaseCueWidgetBackground(_ gradient: LinearGradient) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(for: .widget) {
                gradient
            }
        } else {
            ZStack {
                gradient
                self
            }
        }
    }
}

private extension WidgetConfiguration {
    func phaseCueContentMarginsDisabled() -> some WidgetConfiguration {
        if #available(iOSApplicationExtension 17.0, *) {
            return self.contentMarginsDisabled()
        } else {
            return self
        }
    }
}

struct PhaseCueWidgetView: View {
    @Environment(\.widgetFamily) var family
    @Environment(\.colorScheme) var colorScheme
    var entry: PhaseCueWidgetEntry

    var body: some View {
        let palette = WidgetThemePalette(
            themeMode: entry.themeMode,
            accentHex: entry.accentHex,
            systemScheme: colorScheme
        )
        let defaultUrl: URL = {
            if family == .systemSmall && entry.hasNextExam && !entry.nextExamId.isEmpty {
                return URL(string: "phasecue://exam/\(entry.nextExamId)?homeWidget=true")!
            }
            return URL(string: "phasecue://section/myExams?homeWidget=true")!
        }()

        Group {
            if family == .systemSmall {
                VStack(spacing: 4) {
                    Text("PhaseCue")
                        .font(.caption2)
                        .bold()
                        .foregroundColor(palette.accentColor)
                    Text(entry.nextExamName)
                        .font(.caption)
                        .bold()
                        .foregroundColor(palette.primaryText)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                    Text(entry.hasNextExam ? "\(entry.nextExamDays)" : "--")
                        .font(.largeTitle)
                        .bold()
                        .foregroundColor(palette.accentColor)
                    Text(entry.hasNextExam ? entry.nextExamDaysLabel : "")
                        .font(.caption2)
                        .foregroundColor(palette.goldColor)
                }
                .padding(12)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text(entry.top5Title)
                        .font(.caption)
                        .bold()
                        .foregroundColor(palette.accentColor)
                    if entry.top5.isEmpty {
                        Text(entry.top5Empty)
                            .font(.caption)
                            .foregroundColor(palette.secondaryText)
                    } else {
                        ForEach(entry.top5.prefix(family == .systemMedium ? 3 : 5)) { item in
                            let rowUrl = URL(string: "phasecue://exam/\(item.id)?homeWidget=true") ?? defaultUrl
                            Link(destination: rowUrl) {
                                HStack {
                                    Text(item.serial)
                                        .font(.caption2)
                                        .bold()
                                        .foregroundColor(.white)
                                        .padding(4)
                                        .background(Color(red: 0.40, green: 0.22, blue: 0.91))
                                        .clipShape(Circle())
                                    Text(item.name)
                                        .font(.caption)
                                        .bold()
                                        .foregroundColor(palette.primaryText)
                                        .lineLimit(1)
                                    Spacer()
                                    Text(item.daysText)
                                        .font(.caption2)
                                        .bold()
                                        .foregroundColor(palette.goldColor)
                                }
                            }
                        }
                    }
                    if !entry.stageExamName.isEmpty {
                        Divider().background(palette.dividerColor)
                        HStack(spacing: 6) {
                            Text(entry.stageExamName)
                                .font(.caption2)
                                .foregroundColor(palette.secondaryText)
                                .lineLimit(1)
                            Spacer()
                            Text("\(entry.stagePercent)% (\(entry.stageSummary))")
                                .font(.caption2)
                                .bold()
                                .foregroundColor(palette.goldColor)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(14)
            }
        }
        .phaseCueWidgetBackground(palette.backgroundGradient)
        .widgetURL(defaultUrl)
    }
}

@main
struct PhaseCueWidgetBundle: WidgetBundle {
    var body: some Widget {
        PhaseCueWidget()
    }
}

struct PhaseCueWidget: Widget {
    let kind: String = "PhaseCueWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PhaseCueProvider()) { entry in
            PhaseCueWidgetView(entry: entry)
        }
        .configurationDisplayName("PhaseCue Exams")
        .description("Track your upcoming exams, countdowns, and Top 5 list offline.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .phaseCueContentMarginsDisabled()
    }
}
