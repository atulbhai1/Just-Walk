import SwiftUI
import SwiftData

struct ScheduledView: View {
    @Query(sort: \ScheduledPass.created) private var scheduledPasses: [ScheduledPass]
    
    var body: some View {
            NavigationStack {
                ZStack{
                    //Color.green.ignoresSafeArea(), ew, was generic color
                    notQuiteWhite.ignoresSafeArea()
                    ScrollView {
                        Spacer(minLength: 30)
                        VStack {
                            Spacer()
                                    .frame(minHeight: 20, maxHeight: 20)
                            //Create buttons now, can wire to actual pages later
                            //Spacer()
                            ForEach(scheduledPasses){scheduledPass in
                                // Bindable so the toggle writes straight back to the SwiftData model
                                @Bindable var scheduledPass = scheduledPass
                                ZStack{
                                    NavigationLink {
                                        ContentView()
                                    } label: {
                                        Text(scheduledPass.name)
                                    }.buttonStyle(scheduledPassButton())
                                    Toggle("", isOn: $scheduledPass.active).padding(.trailing, 35)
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
                        // The toolbar centers this header vertically, and the two-line title is taller
                        // than Home's header, so it sits higher. Pull it (and the gear) down to match Home.
                        .offset(y: 7)
                    }
                    
                }
                .navigationBarTitleDisplayMode(.inline)
                
            }
        }
    }
}

#Preview {
    // In-memory store seeded with sample scheduled passes so the list has something to show
    let container = try! ModelContainer(
        for: Pass.self, ScheduledPass.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let samples: [(String, RepeatFrequency, String, Transport)] = [
        ("Morning Walk", .daily, "Library", .walking),
        ("Bus Home", .daily, "Main Office", .bus),
        ("Weekly Practice", .weekly, "Gym", .car),
        ("Monthly Appointment", .monthly, "Nurse", .walking)
    ]
    for (index, sample) in samples.enumerated() {
        let template = Pass(name: sample.0, timeDelta: 15 * 60, notes: "", location: sample.2, transport: sample.3.rawValue)
        let scheduled = ScheduledPass(
            created: Date().addingTimeInterval(Double(index)),
            starts: Date(),
            repeatsHowOften: sample.1,
            name: sample.0,
            passTemplate: template
        )
        container.mainContext.insert(scheduled)
    }
    return ContentView()
        .modelContainer(container)
}

