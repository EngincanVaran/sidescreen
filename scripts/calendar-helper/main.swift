// Sidescreen Calendar: prints events from the Mac's calendars as JSON (EventKit).
// It's a tiny app (not a script) because macOS only asks for calendar access on behalf of apps
// that say why they need it (NSCalendarsFullAccessUsageDescription in Info.plist).
//   sidescreen-calendar <days_ahead> '["Calendar name", ...]'   (no names = every calendar)
//   sidescreen-calendar reminders '["List name", ...]'          (open reminders; no names = every list)
import EventKit
import Foundation

func emit(_ obj: Any) {
    let data = (try? JSONSerialization.data(withJSONObject: obj)) ?? Data("{}".utf8)
    FileHandle.standardOutput.write(data)
}

let args = CommandLine.arguments

// Reminders mode: sidescreen-calendar reminders '["List name", ...]'
// Reads open reminders straight from the reminders store, so the Reminders app never opens.
if args.count > 1 && args[1] == "reminders" {
    var lists: [String] = []
    if args.count > 2, let d = args[2].data(using: .utf8), let names = try? JSONSerialization.jsonObject(with: d) as? [String] {
        lists = names
    }
    let rstore = EKEventStore()
    let asked = DispatchSemaphore(value: 0)
    var ok = false
    if #available(macOS 14.0, *) {
        rstore.requestFullAccessToReminders { g, _ in ok = g; asked.signal() }
    } else {
        rstore.requestAccess(to: .reminder) { g, _ in ok = g; asked.signal() }
    }
    _ = asked.wait(timeout: .now() + 180)
    guard ok else { emit(["error": "no reminders access"]); exit(0) }
    var cals = rstore.calendars(for: .reminder)
    if !lists.isEmpty { cals = cals.filter { lists.contains($0.title) } }
    var found: [EKReminder] = []
    if !cals.isEmpty {
        let fetched = DispatchSemaphore(value: 0)
        rstore.fetchReminders(matching: rstore.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: cals)) {
            found = $0 ?? []; fetched.signal()
        }
        _ = fetched.wait(timeout: .now() + 60)
    }
    let iso = ISO8601DateFormatter()
    let items: [[String: Any]] = found.map { r in
        let dc = r.dueDateComponents
        let due = dc.flatMap { Calendar.current.date(from: $0) }
        return [
            "id": r.calendarItemIdentifier,
            "name": (r.title ?? "").isEmpty ? "(no title)" : r.title!,
            "list": r.calendar?.title ?? "",
            "flagged": r.priority == 1,  // EventKit has no "flagged"; high priority is the closest
            "due": due.map { iso.string(from: $0) } ?? NSNull(),
            "all_day": dc != nil && dc!.hour == nil,
        ]
    }
    emit(["items": items])
    exit(0)
}

let days = max(1, Int(args.count > 1 ? args[1] : "2") ?? 2)
var want: [String] = []
if args.count > 2, let d = args[2].data(using: .utf8), let names = try? JSONSerialization.jsonObject(with: d) as? [String] {
    want = names
}

let store = EKEventStore()
let done = DispatchSemaphore(value: 0)
var granted = false
if #available(macOS 14.0, *) {
    store.requestFullAccessToEvents { ok, _ in granted = ok; done.signal() }
} else {
    store.requestAccess(to: .event) { ok, _ in granted = ok; done.signal() }
}
_ = done.wait(timeout: .now() + 180)  // the first time, this waits for the person to answer the prompt
guard granted else {
    emit(["error": "no calendar access"])
    exit(0)
}

let start = Calendar.current.startOfDay(for: Date())
let end = start.addingTimeInterval(Double(days) * 86400)
var calendars = store.calendars(for: .event)
if !want.isEmpty { calendars = calendars.filter { want.contains($0.title) } }
let iso = ISO8601DateFormatter()
var events: [[String: Any]] = []
if !calendars.isEmpty {
    for e in store.events(matching: store.predicateForEvents(withStart: start, end: end, calendars: calendars)) {
        if e.status == .canceled { continue }
        events.append([
            "title": (e.title ?? "").isEmpty ? "(no title)" : e.title!,
            "location": e.location ?? "",
            "start": iso.string(from: e.startDate),
            "end": iso.string(from: e.endDate ?? e.startDate),
            "all_day": e.isAllDay,
            "calendar": e.calendar?.title ?? "",
        ])
    }
}
emit(["events": events])
