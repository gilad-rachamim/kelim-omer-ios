import SwiftUI

@main
struct OmerApp: App {
    @StateObject private var store: Store
    @AppStorage("seenGuide") private var seenGuide = false

    init() {
#if DEBUG
        TestHooks.reset()
#endif
        _store = StateObject(wrappedValue: Store())
    }

    var body: some Scene {
        WindowGroup {
            HomeView()
                .fullScreenCover(isPresented: Binding(get: { !seenGuide }, set: { seenGuide = !$0 })) {
                    GuideView { seenGuide = true }.rtl()
                }
                .environmentObject(store)
                .tint(Theme.pomegranate)
                .rtl()
        }
    }
}
