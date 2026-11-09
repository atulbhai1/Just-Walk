import SwiftUI


struct ContentView: View {
    var body: some View {
        NavigationStack {
            VStack {
                //Create buttons now, can wire to actual pages later
                NavigationLink {
                    ContentView()
                } label: {
                    Label("Scheduled Passes", systemImage: "calendar")
                }
            }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack{
                        //Spacer() - add back if text too close to top
                        HStack{
                            Image("JustWalkMark")
                                .resizable()
                                .scaledToFit()
                                .frame(height: 30).foregroundStyle(.green)
                            Text("Just Walk")
                                .font(.system(.title, design: .rounded).weight(.bold))
                        }
                        Text("Your Hub For Orah Pass Convenience")
                            .font(.system(.body, design: .rounded).weight(.bold))
                    }
                    .foregroundStyle(.green)
                    .fixedSize()
                    // Span the full bar width so the header is centered on the page,
                    // with the gear overlaid on the right instead of taking up bar space
                    .frame(maxWidth: .infinity)
                    .overlay(alignment: .topTrailing) {
                        Button("Settings", systemImage: "gear"){
                            print("hi")
                        }.labelStyle(.iconOnly).foregroundStyle(.green)
                        // Nudge past the header's edge toward the screen's trailing margin
                        .offset(x: 30)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

#Preview {
    ContentView()
}

