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
    let nextExamName: String
    let nextExamDays: Int
    let nextExamDaysLabel: String
    let nextExamDate: String
    let hasNextExam: Bool
    let top5: [Top5EntryItem]
    let stagePercent: Int
    let stageExamName: String
    let stageSummary: String
}

struct PhaseCueProvider: TimelineProvider {
    func placeholder(in context: Context) -> PhaseCueWidgetEntry {
        PhaseCueWidgetEntry(
            date: Date(),
            top5Title: "TOP 5 UPCOMING EXAMS",
            top5Empty: "Add exams with upcoming dates to populate Top 5.",
            nextExamName: "PhaseCue",
            nextExamDays: 42,
            nextExamDaysLabel: "Days Left",
            nextExamDate: "15 Mar 2027",
            hasNextExam: true,
            top5: [],
            stagePercent: 50,
            stageExamName: "Upcoming Exam",
            stageSummary: "2/4 Stages"
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (PhaseCueWidgetEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PhaseCueWidgetEntry>) -> Void) {
        let entry = loadEntry()
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadEntry() -> PhaseCueWidgetEntry {
        let defaults = UserDefaults(suiteName: appGroupId)
        guard let raw = defaults?.string(forKey: "phasecue_widget_state"),
              let data = raw.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return PhaseCueWidgetEntry(
                date: Date(),
                top5Title: "TOP 5 UPCOMING EXAMS",
                top5Empty: "No Exams Added Yet",
                nextExamName: "No Exams Added Yet",
                nextExamDays: 0,
                nextExamDaysLabel: "Days Left",
                nextExamDate: "",
                hasNextExam: false,
                top5: [],
                stagePercent: 0,
                stageExamName: "",
                stageSummary: "0/0"
            )
        }

        let strings = json["strings"] as? [String: Any] ?? [:]
        let nextExam = json["nextExam"] as? [String: Any] ?? [:]
        let stageProg = json["stageProgress"] as? [String: Any] ?? [:]
        let rawTop5 = json["top5"] as? [[String: Any]] ?? []

        let items = rawTop5.prefix(5).map { dict in
            Top5EntryItem(
                id: dict["id"] as? String ?? UUID().uuidString,
                serial: dict["serial"] as? String ?? "01",
                name: dict["name"] as? String ?? "",
                dateText: dict["dateText"] as? String ?? "",
                daysText: dict["daysText"] as? String ?? "",
                statusLabel: dict["statusLabel"] as? String ?? ""
            )
        }

        return PhaseCueWidgetEntry(
            date: Date(),
            top5Title: strings["top5Title"] as? String ?? "TOP 5 UPCOMING EXAMS",
            top5Empty: strings["top5Empty"] as? String ?? "No Exams Added Yet",
            nextExamName: nextExam["name"] as? String ?? (strings["noExamsYet"] as? String ?? "No Exams Added Yet"),
            nextExamDays: nextExam["daysLeft"] as? Int ?? 0,
            nextExamDaysLabel: strings["daysLeft"] as? String ?? "Days Left",
            nextExamDate: nextExam["dateText"] as? String ?? "",
            hasNextExam: nextExam["hasExam"] as? Bool ?? false,
            top5: items,
            stagePercent: stageProg["percent"] as? Int ?? 0,
            stageExamName: stageProg["examName"] as? String ?? "",
            stageSummary: "\(stageProg["completedCount"] as? Int ?? 0)/\(stageProg["totalCount"] as? Int ?? 0)"
        )
    }
}

struct PhaseCueWidgetView: View {
    @Environment(\.widgetFamily) var family
    var entry: PhaseCueWidgetEntry

    var body: some View {
        ZStack {
            LinearGradient(
                gradient: Gradient(colors: [Color(red: 0.08, green: 0.12, blue: 0.27), Color(red: 0.03, green: 0.05, blue: 0.13)]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            if family == .systemSmall {
                VStack(spacing: 4) {
                    Text("PhaseCue").font(.caption2).bold().foregroundColor(Color(red: 0.78, green: 0.65, blue: 1.0))
                    Text(entry.nextExamName).font(.caption).bold().foregroundColor(.white).lineLimit(2).multilineTextAlignment(.center)
                    Text(entry.hasNextExam ? "\(entry.nextExamDays)" : "--").font(.largeTitle).bold().foregroundColor(Color(red: 0.59, green: 0.36, blue: 1.0))
                    Text(entry.hasNextExam ? entry.nextExamDaysLabel : "").font(.caption2).foregroundColor(Color(red: 0.96, green: 0.77, blue: 0.37))
                }.padding(10)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text(entry.top5Title).font(.caption).bold().foregroundColor(Color(red: 0.78, green: 0.65, blue: 1.0))
                    if entry.top5.isEmpty {
                        Text(entry.top5Empty).font(.caption).foregroundColor(.gray)
                    } else {
                        ForEach(entry.top5.prefix(family == .systemMedium ? 3 : 5)) { item in
                            HStack {
                                Text(item.serial).font(.caption2).bold().foregroundColor(.white)
                                    .padding(4).background(Color(red: 0.40, green: 0.22, blue: 0.91)).clipShape(Circle())
                                Text(item.name).font(.caption).bold().foregroundColor(.white).lineLimit(1)
                                Spacer()
                                Text(item.daysText).font(.caption2).bold().foregroundColor(Color(red: 0.96, green: 0.77, blue: 0.37))
                            }
                        }
                    }
                    if !entry.stageExamName.isEmpty {
                        Divider().background(Color.white.opacity(0.15))
                        HStack(spacing: 6) {
                            Text(entry.stageExamName).font(.caption2).foregroundColor(.white.opacity(0.85)).lineLimit(1)
                            Spacer()
                            Text("\(entry.stagePercent)% (\(entry.stageSummary))")
                                .font(.caption2).bold()
                                .foregroundColor(Color(red: 0.96, green: 0.77, blue: 0.37))
                        }
                    }
                    Spacer(minLength: 0)
                }.padding(12)
            }
        }
        .widgetURL(URL(string: "phasecue://section/myExams"))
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
    }
}
