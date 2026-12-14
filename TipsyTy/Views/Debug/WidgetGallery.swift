#if DEBUG
import SwiftUI
import WidgetKit

/// Debug-only screen that draws the widgets at their real sizes, so they can be checked
/// in a screenshot without adding them to the Home Screen. Launch with `-widgetGallery`.
struct WidgetGallery: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Widget gallery").font(.largeTitle.bold())
                HStack(spacing: 16) {
                    small(.sample(today: nil))
                    small(.sample(today: 0))
                }
                HStack(spacing: 16) {
                    small(.sample(today: 2))
                    small(.sample(today: 6))
                }
                frame(width: 338, height: 158) {
                    RecentWeeksWidgetContent(snapshot: .sample())
                } background: { Color(.tertiarySystemFill) }

                HStack(spacing: 16) {
                    TodayWidgetContent(snapshot: .sample(), family: .accessoryCircular)
                        .frame(width: 72, height: 72)
                    TodayWidgetContent(snapshot: .sample(), family: .accessoryRectangular)
                        .frame(width: 172, height: 76)
                }
                .padding()
                .background(.black.gradient, in: .rect(cornerRadius: 20))
                .environment(\.colorScheme, .dark)
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
    }

    private func small(_ snapshot: WidgetSnapshot) -> some View {
        frame(width: 158, height: 158) {
            TodayWidgetContent(snapshot: snapshot, family: .systemSmall)
        } background: {
            TodayWidgetBackground(snapshot: snapshot, family: .systemSmall)
        }
    }

    private func frame<Content: View, Background: View>(
        width: CGFloat, height: CGFloat,
        @ViewBuilder content: () -> Content, @ViewBuilder background: () -> Background
    ) -> some View {
        content()
            .padding(16)
            .frame(width: width, height: height)
            .background(background())
            .clipShape(.rect(cornerRadius: 22))
    }
}
#endif
