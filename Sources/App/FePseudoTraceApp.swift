import FePseudoTraceCore
import SwiftUI

@main
@MainActor
struct FePseudoTraceApp: App {
    @StateObject private var pro = ProStore()
    @StateObject private var progress = ProgressStore()

    var body: some Scene {
        WindowGroup {
            ProblemListView()
                .environmentObject(pro)
                .environmentObject(progress)
                .task { await pro.load() }
        }
    }
}
