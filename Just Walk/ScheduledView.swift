import SwiftUI


struct ScheduledView: View {
    var body: some View {
            NavigationStack {
                ZStack{
                    //Color.green.ignoresSafeArea(), ew, was generic color
                    notQuiteWhite.ignoresSafeArea()
                VStack {
                    //Create buttons now, can wire to actual pages later
                    //Spacer()
                    NavigationLink {
                        ContentView()
                    } label: {
                        Text("Scheduled Passes")
                    }.buttonStyle(homeScreenBig())
                    //Spacer()
                    NavigationLink {
                        ContentView()
                    } label: {
                        Text("Scheduled Passes")
                    }.buttonStyle(homeScreenBig())
                    //Spacer()
                    NavigationLink {
                        ContentView()
                    } label: {
                        Text("Scheduled Passes")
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
                
            }
        }
    }
}

#Preview {
    ContentView()
}

