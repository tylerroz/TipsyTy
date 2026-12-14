import Foundation
import SwiftData
import Testing
@testable import TipsyTy

private let utc: Calendar = {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "UTC")!
    return cal
}()

private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ min: Int = 0) -> Date {
    utc.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
}

@Suite struct DayKeyTests {
    @Test func formatsZeroPadded() {
        #expect(DayKey.key(for: date(2026, 3, 7), calendar: utc) == "2026-03-07")
    }

    @Test func lateNightCountsTowardPreviousDay() {
        #expect(DayKey.loggingKey(for: date(2026, 12, 13, 1, 30), dayStartHour: 4, calendar: utc) == "2026-12-12")
        #expect(DayKey.loggingKey(for: date(2026, 12, 13, 4, 0), dayStartHour: 4, calendar: utc) == "2026-12-13")
        #expect(DayKey.loggingKey(for: date(2026, 12, 13, 23, 59), dayStartHour: 4, calendar: utc) == "2026-12-13")
    }

    @Test func addsAcrossMonthAndYearBoundaries() {
        #expect(DayKey.adding(1, to: "2026-12-31", calendar: utc) == "2027-01-01")
        #expect(DayKey.adding(-1, to: "2028-03-01", calendar: utc) == "2028-02-29")
    }

    @Test func roundTrips() {
        let d = DayKey.date(from: "2026-07-04", calendar: utc)!
        #expect(DayKey.key(for: d, calendar: utc) == "2026-07-04")
        #expect(DayKey.date(from: "garbage", calendar: utc) == nil)
    }

    @Test func keysSortChronologically() {
        #expect("2026-09-30" < "2026-10-01")
    }
}

@Suite struct ColorScaleTests {
    let scale = ColorScale.standard

    @Test(arguments: [
        (nil, DrinkLevel.unlogged), (0, .none), (1, .light), (2, .light),
        (3, .moderate), (4, .moderate), (5, .heavy), (12, .heavy),
    ] as [(Int?, DrinkLevel)])
    func levels(drinks: Int?, expected: DrinkLevel) {
        #expect(scale.level(for: drinks) == expected)
    }

    @Test func legendLabels() {
        #expect(scale.label(for: .none) == "0")
        #expect(scale.label(for: .light) == "1–2")
        #expect(scale.label(for: .moderate) == "3–4")
        #expect(scale.label(for: .heavy) == "5+")
        #expect(ColorScale(lightMax: 1, moderateMax: 2).label(for: .moderate) == "2")
    }
}

@Suite struct StatsTests {
    @Test func currentStreakCountsBackFromToday() {
        let data = ["2026-12-10": 2, "2026-12-11": 0, "2026-12-12": 0, "2026-12-13": 0]
        #expect(StatsCalculator.currentAlcoholFreeStreak(data, today: "2026-12-13", calendar: utc) == 3)
    }

    @Test func currentStreakStartsYesterdayWhenTodayUnlogged() {
        let data = ["2026-12-11": 0, "2026-12-12": 0]
        #expect(StatsCalculator.currentAlcoholFreeStreak(data, today: "2026-12-13", calendar: utc) == 2)
    }

    @Test func drinkingTodayResetsStreak() {
        let data = ["2026-12-12": 0, "2026-12-13": 1]
        #expect(StatsCalculator.currentAlcoholFreeStreak(data, today: "2026-12-13", calendar: utc) == 0)
    }

    @Test func unloggedDayBreaksStreak() {
        let data = ["2026-12-10": 0, "2026-12-12": 0, "2026-12-13": 0]
        #expect(StatsCalculator.currentAlcoholFreeStreak(data, today: "2026-12-13", calendar: utc) == 2)
    }

    @Test func longestStreakAcrossMonths() {
        let data = ["2026-01-30": 0, "2026-01-31": 0, "2026-02-01": 0, "2026-02-02": 3,
                    "2026-02-03": 0, "2026-02-04": 0]
        #expect(StatsCalculator.longestAlcoholFreeStreak(data, calendar: utc) == 3)
        #expect(StatsCalculator.longestAlcoholFreeStreak([:], calendar: utc) == 0)
    }

    @Test func summaryIgnoresUnloggedDays() {
        let data = ["2026-12-01": 0, "2026-12-02": 3, "2026-12-03": 2]
        let summary = StatsCalculator.summary(data, days: ["2026-12-01", "2026-12-02", "2026-12-03", "2026-12-04"])
        #expect(summary == PeriodSummary(drinks: 5, loggedDays: 3, alcoholFreeDays: 1))
    }

    @Test func weekHasSevenConsecutiveDays() {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 2 // Monday
        let days = StatsCalculator.weekDays(containing: "2026-12-13", displayCalendar: cal) // a Sunday
        #expect(days.count == 7)
        #expect(days.first == "2026-12-07")
        #expect(days.last == "2026-12-13")
    }
}

@Suite struct Phase2StatsTests {
    private var mondayFirst: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 2
        return cal
    }

    @Test func averagePerDrinkingDayIgnoresAlcoholFreeDays() {
        #expect(StatsCalculator.averagePerDrinkingDay(["a": 0, "b": 2, "c": 4]) == 3)
        #expect(StatsCalculator.averagePerDrinkingDay(["a": 0]) == nil)
    }

    @Test func weeklyTotalsAreOldestFirstAndEndThisWeek() {
        let data = ["2026-12-07": 2, "2026-12-13": 3, "2026-11-30": 5, "2026-12-02": 0]
        let weeks = StatsCalculator.weeklyTotals(data, endingWith: "2026-12-13", count: 3, displayCalendar: mondayFirst)
        #expect(weeks.count == 3)
        #expect(weeks.map(\.drinks) == [0, 5, 5])        // Nov 23, Nov 30, Dec 7 weeks
        #expect(weeks.map(\.loggedDays) == [0, 2, 2])
        #expect(DayKey.key(for: weeks.last!.start) == "2026-12-07")
    }

    @Test func weeklyAverageSkipsUnloggedWeeks() {
        let weeks = [WeekTotal(start: .now, drinks: 0, loggedDays: 0),
                     WeekTotal(start: .now, drinks: 4, loggedDays: 3),
                     WeekTotal(start: .now, drinks: 8, loggedDays: 7)]
        #expect(StatsCalculator.averagePerWeek(weeks) == 6)
        #expect(StatsCalculator.averagePerWeek([]) == nil)
    }

    @Test func yearAndMonthDayCounts() {
        let cal = Calendar(identifier: .gregorian)
        let leapDay = DayKey.date(from: "2028-02-10")!
        #expect(StatsCalculator.yearDays(containing: leapDay, displayCalendar: cal).count == 366)
        #expect(StatsCalculator.monthDays(containing: leapDay, displayCalendar: cal).count == 29)
        #expect(StatsCalculator.yearDays(containing: leapDay, displayCalendar: cal).first == "2028-01-01")
    }

    @Test func alcoholFreeShare() {
        #expect(PeriodSummary(drinks: 3, loggedDays: 4, alcoholFreeDays: 1).alcoholFreeShare == 0.25)
        #expect(PeriodSummary().alcoholFreeShare == nil)
    }

    @Test func calendarLayoutPadsToFirstWeekday() {
        var sundayFirst = Calendar(identifier: .gregorian)
        sundayFirst.firstWeekday = 1
        let dec2026 = DayKey.date(from: "2026-12-01")!        // a Tuesday
        let cells = CalendarLayout.cells(for: dec2026, calendar: sundayFirst)
        #expect(cells.prefix(2).allSatisfy { $0 == nil })
        #expect(cells[2] != nil)
        #expect(cells.count == 2 + 31)
        #expect(CalendarLayout.cells(for: dec2026, calendar: mondayFirst).prefix(while: { $0 == nil }).count == 1)
    }
}

@Suite struct CSVExportTests {
    @Test func sortsRowsAndEscapesNotes() {
        let export = CSVExport(rows: [
            .init(dayKey: "2026-12-02", drinks: 8, blackout: true, note: "wine, then \"one more\""),
            .init(dayKey: "2026-12-01", drinks: 0, note: nil),
        ])
        #expect(export.csv == """
        date,drinks,blackout,note
        2026-12-01,0,,
        2026-12-02,8,yes,"wine, then ""one more\"\"\"

        """)
    }
}

@Suite struct Phase3Tests {
    @Test func nextDayStartRespectsLateNights() {
        let expected = date(2026, 12, 14, 4)
        #expect(DayKey.nextDayStart(after: date(2026, 12, 13, 23), dayStartHour: 4, calendar: utc) == expected)
        // 2am on the 14th still belongs to the 13th, so the next day still starts at 4am on the 14th.
        #expect(DayKey.nextDayStart(after: date(2026, 12, 14, 2), dayStartHour: 4, calendar: utc) == expected)
        #expect(DayKey.nextDayStart(after: date(2026, 12, 14, 5), dayStartHour: 4, calendar: utc) == date(2026, 12, 15, 4))
    }

    @Test func recentWeeksEndWithThisWeek() {
        var mondayFirst = Calendar(identifier: .gregorian)
        mondayFirst.firstWeekday = 2
        let weeks = CalendarLayout.recentWeeks(endingWith: "2026-12-13", weeks: 5, calendar: mondayFirst)
        #expect(weeks.count == 5)
        #expect(weeks.allSatisfy { $0.count == 7 })
        #expect(weeks.last?.first == "2026-12-07")
        #expect(weeks.last?.last == "2026-12-13")
        #expect(weeks.first?.first == "2026-11-09")
    }

    @Test func remindersSkipLoggedDaysAndPastTimes() {
        let now = date(2026, 12, 13, 22)   // after today's 9pm reminder
        let plan = ReminderScheduler.plan(now: now, minutes: 21 * 60, dayStartHour: 4,
                                          loggedKeys: ["2026-12-15"], daysAhead: 3, calendar: utc)
        #expect(plan.map(\.dayKey) == ["2026-12-14", "2026-12-16"])
        #expect(plan.first?.fireDate == date(2026, 12, 14, 21))
    }

    @Test func remindersIncludeTodayWhenStillAhead() {
        let plan = ReminderScheduler.plan(now: date(2026, 12, 13, 18), minutes: 21 * 60 + 30, dayStartHour: 4,
                                          loggedKeys: [], daysAhead: 1, calendar: utc)
        #expect(plan == [PlannedReminder(dayKey: "2026-12-13", fireDate: date(2026, 12, 13, 21, 30)),
                         PlannedReminder(dayKey: "2026-12-14", fireDate: date(2026, 12, 14, 21, 30))])
    }

    @Test func afterMidnightReminderIsAboutThePreviousDay() {
        let plan = ReminderScheduler.plan(now: date(2026, 12, 13, 12), minutes: 60, dayStartHour: 4,
                                          loggedKeys: ["2026-12-13"], daysAhead: 2, calendar: utc)
        // 1am on the 14th is about the 13th, which is logged; only 1am on the 15th (about the 14th) remains.
        #expect(plan.map(\.dayKey) == ["2026-12-14"])
    }
}

@Suite struct BlackoutTests {
    @Test func blackoutWinsOverCountColor() {
        #expect(ColorScale.standard.level(for: 8, blackout: true) == .blackout)
        #expect(ColorScale.standard.level(for: 8) == .heavy)
        #expect(ColorScale.standard.level(for: nil, blackout: true) == .unlogged)
        #expect(ColorScale.standard.label(for: .blackout) == "Blackout")
    }

    @Test func blackoutCountOnlyCountsGivenDays() {
        let marked: Set = ["2026-12-01", "2026-12-05", "2026-11-30"]
        #expect(StatsCalculator.blackoutCount(marked, days: ["2026-12-01", "2026-12-02", "2026-12-05"]) == 2)
    }

    @MainActor @Test func savingKeepsOrDropsTheMark() throws {
        let container = try ModelContainer(for: DayEntry.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = container.mainContext
        let key = "2026-12-12"

        EntryStore.save(drinks: 8, note: "party", blackout: true, for: key, in: context)
        #expect(EntryStore.entry(for: key, in: context)?.blackout == true)

        // Adding a drink (widget, Siri) keeps the mark and the note.
        EntryStore.setDrinks(9, for: key, in: context)
        #expect(EntryStore.entry(for: key, in: context)?.blackout == true)
        #expect(EntryStore.entry(for: key, in: context)?.note == "party")

        // Dropping below 7 removes it.
        EntryStore.setDrinks(6, for: key, in: context)
        #expect(EntryStore.entry(for: key, in: context)?.blackout == false)

        // It can't be set below 7 in the first place.
        EntryStore.save(drinks: 3, note: nil, blackout: true, for: key, in: context)
        #expect(EntryStore.entry(for: key, in: context)?.blackout == false)

        #expect([DayEntry(dayKey: "a", drinks: 7, blackout: true)].blackoutDays == ["a"])
    }
}

@Suite struct GradientTests {
    @Test func anchorsLandOnTheThresholds() {
        let scale = ColorScale(lightMax: 2, moderateMax: 4)
        #expect(scale.gradient(at: 1) == .paleYellow)
        #expect(scale.gradient(at: 2) == .yellow)
        #expect(scale.gradient(at: 4) == .orange)
        #expect(scale.gradient(at: 5) == .red)
        #expect(scale.gradient(at: scale.gradientEnd) == .deepRed)
        #expect(scale.gradient(at: 40) == .deepRed)
    }

    @Test func thresholdsMoveTheAnchors() {
        let scale = ColorScale(lightMax: 3, moderateMax: 6)
        #expect(scale.gradient(at: 3) == .yellow)
        #expect(scale.gradient(at: 6) == .orange)
        #expect(scale.gradient(at: 7) == .red)
        // Halfway between yellow (3) and orange (6) is a blend, not either one.
        let mid = scale.gradient(at: 4.5)
        #expect(mid.g < RGB.yellow.g && mid.g > RGB.orange.g)
    }

    @Test func everyExtraDrinkIsRedder() {
        let scale = ColorScale.standard
        let greens = (1...10).map { scale.gradient(at: Double($0)).g }
        #expect(zip(greens, greens.dropFirst()).allSatisfy { $0 >= $1 })
        #expect(greens.first! > greens.last!)
    }

    @Test func singleDrinkThresholdsStillWork() {
        let scale = ColorScale(lightMax: 1, moderateMax: 2)
        #expect(scale.gradient(at: 1) == .yellow)
        #expect(scale.gradient(at: 2) == .orange)
        #expect(scale.gradient(at: 3) == .red)
    }

    @Test func textStaysReadable() {
        let scale = ColorScale.standard
        #expect(scale.style(for: 1).foreground == .black)
        #expect(scale.style(for: 5).foreground == .white)
        #expect(scale.style(for: 0).fill == RGB.green.color)
        #expect(scale.style(for: 9, blackout: true).fill == .black)
        #expect(scale.style(for: nil).level == .unlogged)
    }
}
