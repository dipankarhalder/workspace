import SwiftUI

/// Renders the shared application logo from the asset catalog at the requested square size.
struct AppLogoView: View {
    var size: CGFloat = 32

    var body: some View {
        Image("AppLogo")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityLabel("App Logo")
    }
}

#Preview {
    AppLogoView(size: 64)
        .padding()
}
