import SwiftUI


struct Home: View {
    // Current Orah leave for the home screen
    @State private var activePassStore = ActivePassStore()
    @Environment(\.scenePhase) private var scenePhase

    // Optional rather than a default value, since default arguments can't create a main-actor store
    init(activePassStore: ActivePassStore? = nil) {
        _activePassStore = State(initialValue: activePassStore ?? ActivePassStore())
    }

    var body: some View {
        
        NavigationStack {
                ZStack{
                    //Color.green.ignoresSafeArea(), ew, was generic color
                    notQuiteWhite.ignoresSafeArea()
                VStack {
                    //Create buttons now, can wire to actual pages later
                    //Spacer()
                    Spacer()
                            .frame(minHeight: 50, maxHeight: 50)
                    if let pass = activePassStore.activePass {
                        // Fall back to the leave-type name, then a generic label, so the card
                        // still shows if Orah omits the leave type on an active pass.
                        let leaveName = pass.leaveType?.name ?? pass.destination ?? "Active"
                        Text("Active Pass:\n"+leaveName).font(.system(.title, design: .rounded).weight(.bold)).foregroundStyle(betterBrown)
                            .multilineTextAlignment(.center)
                        Spacer()
                                .frame(minHeight: 20, maxHeight: 20)
                        // Prefer when the student actually left; fall back to the requested
                        // departure. Only show the row if we have a date to show.
                        if let started = pass.activeStartTime ?? pass.departureTime {
                            Text("Started: " + started.formatted(date: .complete, time: .shortened)).font(.system(.title2, design: .rounded).weight(.bold)).foregroundStyle(betterBrown)
                                .multilineTextAlignment(.center)
                                // Cap at 90% of screen width so long dates wrap instead of running edge to edge
                                .containerRelativeFrame(.horizontal) { width, _ in width * 0.9 }
                            Spacer()
                                    .frame(minHeight: 20, maxHeight: 20)
                        }
                        if let ends = pass.returnTime {
                            Text("Ends: " + ends.formatted(date: .complete, time: .shortened)).font(.system(.title2, design: .rounded).weight(.bold)).foregroundStyle(betterBrown)
                                .multilineTextAlignment(.center)
                                // Cap at 90% of screen width so long dates wrap instead of running edge to edge
                                .containerRelativeFrame(.horizontal) { width, _ in width * 0.9 }
                            Spacer()
                                    .frame(minHeight: 20, maxHeight: 20)
                        }
                        // Ends the pass, asking for an NFC tap if Orah requires one
                        Button {
                            Task { await activePassStore.closeActivePass() }
                        } label: {
                            Text(activePassStore.isClosing ? "Ending Pass…" : "End Pass")
                                // Fill the button's width so the label centers instead of hugging the left
                                .frame(maxWidth: .infinity, alignment: .center)
                        }
                        .buttonStyle(scheduledPassButton())
                        .disabled(activePassStore.isClosing)
                        Spacer()
                                .frame(minHeight: 20, maxHeight: 50)

                        // Shown when a tap failed or Orah rejected it. On success the pass
                        // clears and this whole block disappears, leaving the home screen empty.
                        if let closeMessage = activePassStore.closeErrorMessage, !activePassStore.isClosing {
                            Spacer()
                                    .frame(minHeight: 20, maxHeight: 20)
                            Text(closeMessage)
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundStyle(.red)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }

                    }
                    /*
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
                     */

                }
                // Fill the screen and pin content to the top; without this the VStack
                // sizes to its content and the ZStack centers it vertically.
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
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
        // Fetch when the home screen appears, and again whenever the app returns to the foreground
        .task { await activePassStore.refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await activePassStore.refresh() }
            }
        }
    }
}

#Preview {
    Home(activePassStore: ActivePassStore(activePass: .sample, fetchesFromOrah: false))
}

