import SwiftUI

struct SplashScreenView: View {
    @State private var size = 0.8
    @State private var opacity = 0.5

    var body: some View {
        ZStack {
            VStack {
                Image("Scholarship_App_logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 160, height: 160)
                Text("Scholarship App")
                    .font(Font.custom("Baskerville-Bold", size: 36))
                    .foregroundColor(.black.opacity(0.85))
                    .padding(.top, 24)
                Text("Powered by CASDAN")
                    .font(Font.custom("Baskerville-Bold", size: 20))
                    .foregroundColor(.black.opacity(0.7))
                    .padding(.top, 8)
                ProgressView()
                    .padding(.top, 40)
            }
            .scaleEffect(size)
            .opacity(opacity)
            .onAppear {
                withAnimation(.easeIn(duration: 0.9)) {
                    size = 1
                    opacity = 1
                }
            }
        }
    }
}

#Preview {
    SplashScreenView()
}
