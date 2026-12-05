import SwiftUI


struct ContentView: View {
    enum AppTab { case scheduled, location, home}
    @State private var selectedTab: AppTab = .home
    @State private var session = OrahKeychain.load()
    @State private var showLogin = false
    var body: some View {
    
        
        TabView(selection: $selectedTab){
                Tab("Scheduled", systemImage: "calendar", value: .scheduled){
                    ScheduledView()
                }
                Tab("Home", systemImage: "house.fill", value: .home){
                    ScheduledView()
                }
                Tab("Location", systemImage: "location.fill", value: .location) {
                    ScheduledView()
                }
            }
        
        /*
            NavigationStack {
                ZStack{
                    //Color.green.ignoresSafeArea(), ew, was generic color
                    notQuiteWhite.ignoresSafeArea()
                VStack {
                    //Create buttons now, can wire to actual pages later
                    //Spacer()
                    NavigationLink {
                        ScheduledView()
                    } label: {
                        Text("Scheduled Passes")
                    }.buttonStyle(homeScreenBig())
                    //Spacer()
                    NavigationLink {
                        ContentView()
                    } label: {
                        Text("Location-Based Passes")
                    }.buttonStyle(homeScreenBig())
                    //Spacer()
                    NavigationLink {
                        ContentView()
                    } label: {
                        Text("Active Passes")
                    }.buttonStyle(homeScreenBig())

                }
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        VStack{
                            Spacer(minLength: 30)
                            //- add back if text too close to top
                            HStack{
                                Image("JustWalkMark")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 30).foregroundStyle(betterBrown)
                                Text("Just Walk")
                                    .font(.system(.largeTitle, design: .rounded).weight(.bold))
                            }
                            Text("Your Hub For Orah Pass Convenience")
                                .font(.system(.body, design: .rounded).weight(.bold))
                        }
                        .foregroundStyle(betterBrown)
                        .fixedSize()
                        // Span the full bar width so the header is centered on the page,
                        // with the gear overlaid on the right instead of taking up bar space
                        .frame(maxWidth: .infinity)
                        .overlay(alignment: .topTrailing) {
                            Button("Settings", systemImage: "gearshape.fill"){
                                print("hi")//To fix
                            }.labelStyle(.iconOnly).foregroundStyle(betterBrown)
                            // Nudge past the header's edge toward the screen's trailing margin
                                .offset(x: 30)
                        }
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
                .sheet(isPresented: $showLogin) {
                    OrahLoginView { session = $0 }
                }
                .task {
                    if session == nil || session?.isExpired == true {
                        showLogin = true
                    }
                }
                
            }
        }*/
    }
}

#Preview {
    ContentView()
}

