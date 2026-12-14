import Foundation
import MacroMajorKit
import Testing

/// A link as an external app would write it.
private func logLink(_ query: String) throws -> URL {
    try #require(URL(string: "macromajor://log" + (query.isEmpty ? "" : "?\(query)")))
}

struct LogLinkParsingTests {
    @Test func aFullLinkCarriesEveryPart() throws {
        let link = try LogLink(
            url: logLink(
                "name=Shakshuka&calories=320&protein=18&carbs=24&fat=17&fiber=5&sugar=9"
                    + "&sodium=610&saturatedFat=3.5&servings=1.5&meal=lunch&day=2026-11-30"
                    + "&source=Cauldron&estimated=true"
            ),
            calendar: testCalendar
        )

        #expect(link.name == "Shakshuka")
        #expect(link.nutrition == Nutrition(
            macros: Macros(calories: 320, protein: 18, carbs: 24, fat: 17),
            fiber: 5,
            sugar: 9,
            sodium: 610,
            saturatedFat: 3.5
        ))
        #expect(link.servings == 1.5)
        #expect(link.meal == .lunch)
        #expect(link.day == Day(year: 2026, month: 11, day: 30))
        #expect(link.source == "Cauldron")
        #expect(link.estimated)
    }

    @Test func aLinkWithOnlyNutritionTakesTheDefaults() throws {
        let link = try LogLink(url: logLink("calories=320&protein=18"), calendar: testCalendar)

        #expect(link.name == nil)
        #expect(link.nutrition == Nutrition(macros: Macros(calories: 320, protein: 18, carbs: 0, fat: 0)))
        #expect(link.servings == 1)
        #expect(link.meal == nil)
        #expect(link.day == nil)
        #expect(link.source == nil)
        #expect(!link.estimated)
    }

    @Test func nameAndSourceAreTrimmedAndBlankOnesAreDropped() throws {
        let named = try LogLink(url: logLink("name=%20%20Mum%27s%20chili%20%20&source=%20Cauldron%20&calories=1"), calendar: testCalendar)
        let blank = try LogLink(url: logLink("name=%20%20&source=%20&calories=1"), calendar: testCalendar)

        #expect(named.name == "Mum's chili")
        #expect(named.source == "Cauldron")
        #expect(blank.name == nil)
        #expect(blank.source == nil)
    }

    @Test(arguments: ["true", "TRUE", "1"])
    func estimatedAcceptsTrueForms(value: String) throws {
        let link = try LogLink(url: logLink("calories=1&estimated=\(value)"), calendar: testCalendar)
        #expect(link.estimated)
    }

    @Test(arguments: ["false", "FALSE", "0"])
    func estimatedAcceptsFalseForms(value: String) throws {
        let link = try LogLink(url: logLink("calories=1&estimated=\(value)"), calendar: testCalendar)
        #expect(!link.estimated)
    }

    @Test func anEmptyValueCountsAsAbsent() throws {
        let link = try LogLink(url: logLink("name=&calories=320&meal=&day=&source=&estimated="), calendar: testCalendar)

        #expect(link.name == nil)
        #expect(link.meal == nil)
        #expect(link.day == nil)
        #expect(link.source == nil)
        #expect(!link.estimated)
    }
}

extension LogLinkParsingTests {
    @Test(arguments: [
        "https://log?calories=1",
        "macromajor://meal?calories=1",
        "macromajor://log/extra?calories=1",
        "macromajor:log?calories=1",
    ])
    func linksOutsideTheContractAreRejected(link: String) throws {
        #expect(throws: LogLinkError.notALogLink) {
            try LogLink(url: try #require(URL(string: link)), calendar: testCalendar)
        }
    }

    @Test(arguments: ["-1", "nan", "inf", "-inf", "abc", "1,5"])
    func nutrientValuesMustBeFiniteNumbersOfZeroOrMore(value: String) throws {
        #expect(throws: LogLinkError.invalidNumber("calories")) {
            try LogLink(url: logLink("calories=\(value)&protein=1"), calendar: testCalendar)
        }
    }

    @Test(arguments: ["0", "-1", "nan", "inf", "abc"])
    func servingsMustBeAFinitePositiveNumber(value: String) throws {
        #expect(throws: LogLinkError.invalidServings) {
            try LogLink(url: logLink("calories=320&servings=\(value)"), calendar: testCalendar)
        }
    }

    @Test func anUnknownMealIsRejected() throws {
        #expect(throws: LogLinkError.invalidMeal("brunch")) {
            try LogLink(url: logLink("calories=320&meal=brunch"), calendar: testCalendar)
        }
    }

    @Test(arguments: ["2026-13-01", "2026-02-30", "2026-1-01", "26-01-01", "2026/01/01", "tomorrow"])
    func aDayMustBeAnISO8601Date(value: String) throws {
        #expect(throws: LogLinkError.invalidDay(value)) {
            try LogLink(url: logLink("calories=320&day=\(value)"), calendar: testCalendar)
        }
    }

    @Test(arguments: ["yes", "maybe", "2"])
    func anUnreadableEstimatedFlagIsRejected(value: String) throws {
        #expect(throws: LogLinkError.invalidFlag("estimated")) {
            try LogLink(url: logLink("calories=320&estimated=\(value)"), calendar: testCalendar)
        }
    }
}

extension LogLinkParsingTests {
    @Test(arguments: [
        "",
        "name=Shakshuka",
        "calories=0&protein=0&carbs=0&fat=0",
        "fiber=0&sugar=0&sodium=0&saturatedFat=0",
    ])
    func aLinkWithNoUsableNutritionIsRejected(query: String) throws {
        #expect(throws: LogLinkError.noNutrition) {
            try LogLink(url: logLink(query), calendar: testCalendar)
        }
    }

    @Test func extraNutrientsAloneAreUsable() throws {
        let link = try LogLink(url: logLink("name=Chili&fiber=5"), calendar: testCalendar)

        #expect(link.nutrition.macros == .zero)
        #expect(link.nutrition.fiber == 5)
    }

    @Test func someMacrosCanBeMissing() throws {
        let link = try LogLink(url: logLink("calories=320&fat=17"), calendar: testCalendar)

        #expect(link.nutrition.macros == Macros(calories: 320, protein: 0, carbs: 0, fat: 17))
    }

    @Test func theLinkRemembersWhichNutrientsItGave() throws {
        let link = try LogLink(url: logLink("calories=320&fat=17&fiber=5"), calendar: testCalendar)

        #expect(link.givenNutrients == [.calories, .fat, .fiber])
    }

    @Test func unknownParametersAreIgnored() throws {
        let link = try LogLink(url: logLink("calories=320&colour=red"), calendar: testCalendar)
        #expect(link.nutrition.macros.calories == 320)
    }
}

struct LogLinkNameTests {
    @Test(arguments: [
        (1.0, "Shakshuka"),
        (1.5, "Shakshuka (1.5 servings)"),
        (0.5, "Shakshuka (0.5 servings)"),
        (2.0, "Shakshuka (2 servings)"),
        (2.25, "Shakshuka (2.25 servings)"),
    ])
    func theDefaultNameSaysHowManyServingsWhenItIsNotOne(servings: Double, expected: String) throws {
        let link = try LogLink(url: logLink("name=Shakshuka&calories=320&servings=1"), calendar: testCalendar)

        #expect(link.entryName(for: servings, locale: Locale(identifier: "en_US_POSIX")) == expected)
    }

    @Test func anUnnamedLinkHasNoDefaultName() throws {
        let link = try LogLink(url: logLink("calories=320&servings=1.5"), calendar: testCalendar)

        #expect(link.defaultEntryName == nil)
        #expect(link.entryName(for: 2) == nil)
    }
}

struct LogLinkScalingTests {
    @Test func everyNutrientIsScaledByTheServings() throws {
        let link = try LogLink(
            url: logLink("calories=320&protein=18&carbs=24&fat=17&fiber=5&sugar=9&sodium=610&saturatedFat=3.5&servings=1.5"),
            calendar: testCalendar
        )

        let total = link.nutrition.scaled(by: link.servings)

        #expect(total == Nutrition(
            macros: Macros(calories: 480, protein: 27, carbs: 36, fat: 25.5),
            fiber: 7.5,
            sugar: 13.5,
            sodium: 915,
            saturatedFat: 5.25
        ))
    }

    @Test func anUnknownNutrientStaysUnknownWhenScaled() throws {
        let link = try LogLink(url: logLink("calories=320&fiber=5"), calendar: testCalendar)

        let total = link.nutrition.scaled(by: 3)

        #expect(total.sugar == nil)
        #expect(total.sodium == nil)
        #expect(total.saturatedFat == nil)
        #expect(total.fiber == 15)
    }
}
