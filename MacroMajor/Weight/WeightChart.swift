import Bedrock
import Charts
import MacroMajorKit
import SwiftUI

/// Daily weights as points with the Trend weight as a line, over a chosen range.
struct WeightChart: View {
    let history: WeightHistory
    let today: Day
    let units: UnitSystem
    let calendar: Calendar

    @State private var range = ChartRange.month
    @Environment(\.bedrockFontSet) private var fontSet
    @ScaledMetric(relativeTo: .body) private var chartHeight = 220.0

    private var firstDay: Day? {
        range.days.map { today.adding(days: -$0, calendar: calendar) }
    }

    private var dailyWeights: [DayWeight] {
        guard let firstDay else { return history.dailyWeights }
        return history.dailyWeights.filter { $0.day >= firstDay }
    }

    private var trend: [DayWeight] {
        guard let firstDay else { return history.trend }
        return history.trend.filter { $0.day >= firstDay }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Picker("Range", selection: $range) {
                ForEach(ChartRange.allCases) { range in
                    Text(range.title)
                        .accessibilityLabel(Text(range.accessibilityTitle))
                        .tag(range)
                }
            }
            .pickerStyle(.segmented)

            Chart {
                ForEach(trend) { point in
                    LineMark(
                        x: .value("Day", point.day.startDate(in: calendar), unit: .day),
                        y: .value("Weight", point.weight.bodyWeight(in: units).value)
                    )
                    .foregroundStyle(by: .value("Series", String(localized: "Trend weight")))
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    .interpolationMethod(.monotone)
                    .accessibilityLabel(Text(point.day.startDate(in: calendar), format: .dateTime.month().day()))
                    .accessibilityValue(Text(point.weight.bodyWeight(in: units), format: .bodyWeight))
                }
                ForEach(dailyWeights) { point in
                    PointMark(
                        x: .value("Day", point.day.startDate(in: calendar), unit: .day),
                        y: .value("Weight", point.weight.bodyWeight(in: units).value)
                    )
                    .foregroundStyle(by: .value("Series", String(localized: "Daily weight")))
                    .symbolSize(30)
                    .accessibilityLabel(Text(point.day.startDate(in: calendar), format: .dateTime.month().day()))
                    .accessibilityValue(Text(point.weight.bodyWeight(in: units), format: .bodyWeight))
                }
            }
            .chartForegroundStyleScale([
                String(localized: "Trend weight"): Colors.primary,
                String(localized: "Daily weight"): Palette.stone500,
            ])
            .chartYScale(domain: .automatic(includesZero: false))
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                        .font(.bedrock(.caption, fontSet: fontSet))
                }
            }
            .chartYAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                    AxisGridLine()
                    // Sitting above its grid line keeps the lowest label clear of the dates.
                    AxisValueLabel(anchor: .bottomLeading)
                        .font(.bedrock(.caption.numeric, fontSet: fontSet))
                }
            }
            .chartLegend(position: .bottom, alignment: .leading)
            .frame(height: chartHeight)
        }
        .padding(.vertical, Space.s2)
    }
}

#Preview("Light") {
    let logbook = Logbook.previewWithWeighIns()
    List {
        if let history = try? logbook.weightHistory() {
            WeightChart(history: history, today: logbook.today, units: .metric, calendar: logbook.calendar)
        }
    }
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.previewWithWeighIns()
    List {
        if let history = try? logbook.weightHistory() {
            WeightChart(history: history, today: logbook.today, units: .imperial, calendar: logbook.calendar)
        }
    }
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}
