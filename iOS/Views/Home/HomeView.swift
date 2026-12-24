//
//  HomeView.swift
//
//  This view holds the app's home screen.
//
import SwiftUI
import SwiftData

struct HomeView: View {
    // Track our navigation manager component
    @Bindable var navigationManager: NavigationManager

    @Query(sort: \Episode.onset, order: .reverse) private var episodes: [Episode]
    @Query(sort: \Meal.date, order: .reverse) private var meals: [Meal]
    
    // Get current theme color stored by the user
    @AppStorage("appTheme") private var appThemeRawValue: String = AppTheme.system.rawValue
    
    // Get the system's theme color in case user has app match to system color
    @Environment(\.colorScheme) private var colorScheme
    
    // State to keep track if we played the animation on the graphics
    @State private var dropped: Bool = false

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                welcomeCard

                HStack(spacing: 12) {
                    homeStat(
                        value: episodes.count,
                        title: "Episodes",
                        icon: "waveform.path.ecg",
                        tint: .accentColor
                    )
                    homeStat(
                        value: meals.count,
                        title: "Meals",
                        icon: "fork.knife",
                        tint: .orange
                    )
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Quick actions")
                        .font(.headline)

                    HStack(spacing: 12) {
                        HomeActionCard(
                            title: "Log episode",
                            subtitle: "Record symptoms",
                            icon: "waveform.path.ecg",
                            tint: .accentColor,
                            action: navigationManager.presentEpisodeLogger
                        )

                        HomeActionCard(
                            title: "Log meal",
                            subtitle: "Track what you ate",
                            icon: "fork.knife",
                            tint: .orange,
                            action: navigationManager.presentMealLogger
                        )
                    }
                }

                Button {
                    navigationManager.selectedTab = .insights
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "lightbulb.fill")
                            .font(.headline)
                            .foregroundStyle(.accent)
                            .frame(width: 42, height: 42)
                            .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 13))

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Explore insights")
                                .font(.headline)
                                .foregroundStyle(.primary)
                            Text("See how your symptoms connect")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .background(
                        Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 18)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 18))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal)
            .padding(.top, 16)
            .padding(.bottom, 32)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Home")
        .sheet(item: $navigationManager.activeSheet) { (sheetType: NavigationManager.SheetType) in
            switch sheetType {
            case .episode:
                EpisodeLoggingView()
            case .meal:
                MealLoggingView()
            }
        }
    }

    private var welcomeCard: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.accentColor.opacity(0.15), Color.accentColor.opacity(0.02)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                HomeGraphicBack()
                    .foregroundStyle(.homeGraphicBack)
                    .modifier(dropEffect(index: 0, dropped: dropped))
                    .shadow(color: graphicShadow, radius: 10)

                HomeGraphicMiddle()
                    .foregroundStyle(.homeGraphicMiddle)
                    .modifier(dropEffect(index: 1, dropped: dropped))

                HomeGraphicFront()
                    .foregroundStyle(.homeGraphicFront)
                    .modifier(dropEffect(index: 2, dropped: dropped))
            }
            .frame(width: 176, height: 176)
            .accessibilityHidden(true)
            .onAppear {
                guard !dropped else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                    withAnimation(.spring(response: 0.6, dampingFraction: 0.75, blendDuration: 0)) {
                        dropped = true
                    }
                }
            }

            VStack(spacing: 6) {
                Text("Your gut health, in context")
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)

                Text("Log meals and symptoms to uncover patterns over time.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 24)
        )
    }

    private var graphicShadow: Color {
        let isLightAppearance = appThemeRawValue == AppTheme.light.rawValue
            || (appThemeRawValue == AppTheme.system.rawValue && colorScheme == .light)
        return isLightAppearance ? Color(.systemGray).opacity(0.45) : Color.white.opacity(0.25)
    }

    private func homeStat(value: Int, title: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 36, height: 36)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 11))

            VStack(alignment: .leading, spacing: 2) {
                Text(value.formatted())
                    .font(.headline)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 16)
        )
    }
}

private struct HomeActionCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: icon)
                        .font(.headline)
                        .foregroundStyle(tint)
                        .frame(width: 40, height: 40)
                        .background(
                            tint.opacity(0.12),
                            in: RoundedRectangle(cornerRadius: 13)
                        )

                    Spacer(minLength: 0)

                    Image(systemName: "arrow.up.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, minHeight: 116, alignment: .leading)
            .padding(14)
            .background(
                Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 18)
            )
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }
}

// View Modifier to allow for dropping in graphics
struct dropEffect: ViewModifier {
    let index: Int
    let dropped: Bool

    func body(content: Content) -> some View {
        // Per-layer timing allows smaller index to appear earlier
        let delay = Double(index) * 0.06
        let spring = Animation.interpolatingSpring(stiffness: 220, damping: 22)
            .delay(delay)

        content
            .scaleEffect(dropped ? 1 : 0.92)
            .opacity(dropped ? 1 : 0)
            .offset(y: dropped ? 0 : -48)
            .animation(spring, value: dropped)
            .shadow(color: Color.black.opacity(0.06 + Double(index) * 0.02),
                    radius: CGFloat(6 - index), y: CGFloat(2 + index))
            .blendMode(.normal)
    }
}
