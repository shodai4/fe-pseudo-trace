import FePseudoTraceCore
import SwiftUI

/// 一覧の下に置く広告の帯。Pro では出さない。
@MainActor
struct AdStrip: View {
    @EnvironmentObject private var pro: ProStore

    var body: some View {
        if pro.unlocked {
            EmptyView()
        } else {
            VStack(spacing: 0) {
                Hairline()
                BannerAdView()
                    .frame(height: 50)
                    .frame(maxWidth: .infinity)
                    .background(Theme.paper)
            }
        }
    }
}
