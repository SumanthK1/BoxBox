import SwiftUI

struct AppShellView: View {
    @StateObject private var preferencesStore: UserPreferencesStore
    @StateObject private var audioPlayerManager = AudioPlayerManager()
    @State private var selectedTab: AppTab = .home

    private let homeService: HomeServicing
    private let circuitService: CircuitServicing
    private let formService: FormServicing
    private let liveService: LiveServicing

    init(
        homeService: HomeServicing? = nil,
        circuitService: CircuitServicing? = nil,
        formService: FormServicing? = nil,
        liveService: LiveServicing? = nil,
        preferencesStore: UserPreferencesStore? = nil
    ) {
        let services = AppServices.current()
        _preferencesStore = StateObject(
            wrappedValue: preferencesStore ?? UserPreferencesStore(service: services.preferencesService)
        )
        self.homeService = homeService ?? services.homeService
        self.circuitService = circuitService ?? services.circuitService
        self.formService = formService ?? services.formService
        self.liveService = liveService ?? services.liveService
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                HomeView(
                    service: homeService,
                    preferencesStore: preferencesStore,
                    onSelectTab: { selectedTab = $0 }
                )
            }
            .tag(AppTab.home)
            .tabItem {
                Label("Home", systemImage: "house.fill")
            }

            NavigationStack {
                CircuitView(service: circuitService)
            }
            .tag(AppTab.circuit)
            .tabItem {
                Label("Circuit", systemImage: "point.topleft.down.curvedto.point.bottomright.up")
            }

            NavigationStack {
                FormView(service: formService, preferencesStore: preferencesStore)
            }
            .tag(AppTab.form)
            .tabItem {
                Label("Form", systemImage: "chart.line.uptrend.xyaxis")
            }

            NavigationStack {
                LiveView(service: liveService, audioPlayerManager: audioPlayerManager)
            }
            .tag(AppTab.live)
            .tabItem {
                Label("Live", systemImage: "dot.radiowaves.left.and.right")
            }
        }
        .tint(BoxBoxTheme.Colors.accent)
        .preferredColorScheme(.dark)
        .task {
            await preferencesStore.loadRemotePreferencesIfNeeded()
        }
    }
}
