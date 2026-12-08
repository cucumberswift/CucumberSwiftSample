/// The greetings the app shows. The scenarios in `Tests/Features/Greeting.feature` run this code in the app's process,
/// not in the test process.
enum Greeting {
    /// What the window shows when the app starts.
    static func ready() -> String {
        "Ready"
    }

    /// What the window shows after the user presses Greet.
    static func reply(for name: String) -> String {
        if name.hasPrefix("Prof ") {
            return "Hello, professor!"
        }
        if name.hasPrefix("Dr ") {
            return "Hello, doctor!"
        }
        if name.count > 20 {
            return "Hello, friend!"
        }
        return "Hello, \(name)!"
    }
}
