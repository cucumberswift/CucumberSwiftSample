import SwiftUI

@main
struct GreeterApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var name = ""
    @State private var reply = Greeting.ready()

    var body: some View {
        VStack(spacing: 12) {
            TextField("Name", text: $name)
                .accessibilityIdentifier("name")
            Button("Greet") {
                reply = Greeting.reply(for: name)
            }
            .accessibilityIdentifier("greet")
            Text(reply)
                .accessibilityIdentifier("reply")
        }
        .padding()
        .frame(width: 280)
    }
}
