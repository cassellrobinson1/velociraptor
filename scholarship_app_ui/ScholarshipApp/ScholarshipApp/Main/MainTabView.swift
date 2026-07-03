import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            DiscoverView()
                .tabItem { Label("Discover", systemImage: "sparkles") }

            FavoritesView()
                .tabItem { Label("Favorites", systemImage: "heart.fill") }

            EssaysListView()
                .tabItem { Label("Essays", systemImage: "square.and.pencil") }

            ProfileView()
                .tabItem { Label("Profile", systemImage: "person.crop.circle") }
        }
    }
}

#Preview {
    MainTabView().environmentObject(AppEnvironment())
}
