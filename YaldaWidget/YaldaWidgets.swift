import SwiftUI
import WidgetKit

@main
struct YaldaWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        WeekWidget()
        MoonWidget()
        NextEventWidget()
        MoonPhaseWidget()
    }
}
