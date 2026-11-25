import SwiftUI

@Observable
class holderclass: Identifiable {
    let id = UUID()
    let stringythingy: String
    var activated = false
    
    init(stringythingy: String, activated: Bool = false) {
        self.stringythingy = stringythingy
        self.activated = activated
    }
}

struct ScheduledView: View {
    
    var body: some View {
        @State var stuff = [holderclass(stringythingy: "future item1"), holderclass(stringythingy: "future item2")]
            NavigationStack {
                ZStack{
                    //Color.green.ignoresSafeArea(), ew, was generic color
                    notQuiteWhite.ignoresSafeArea()
                    ScrollView {
                        Spacer(minLength: 30)
                        VStack {
                            //Create buttons now, can wire to actual pages later
                            //Spacer()
                            ForEach($stuff){$thing in
                                ZStack{
                                    NavigationLink {
                                        ContentView()
                                    } label: {
                                        Text(thing.stringythingy)
                                    }.buttonStyle(scheduledPassButton())
                                    Toggle("", isOn: $thing.activated).padding(.trailing, 35)
                                }
                            }
                            
                        }
                    }
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        VStack{
                            Spacer(minLength: 30)
                            //- add back if text too close to top
                            HStack{
                                Text("Scheduled\nPasses")
                                    .font(.system(.largeTitle, design: .rounded).weight(.bold)).multilineTextAlignment(.center)
                            }
                            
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
                                .offset(x: 95)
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

