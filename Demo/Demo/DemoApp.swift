import SwiftUI
import ContextDatePicker

@main
struct DemoApp: App {
    var body: some Scene {
        WindowGroup { DemoRoot() }
    }
}

/// `-screen <name>` (launch argument) opens one screen directly. UI tests use this.
struct DemoRoot: View {
    var body: some View {
        if let name = UserDefaults.standard.string(forKey: "screen") {
            ScreenView(name: name)
        } else {
            NavigationStack {
                List {
                    ForEach(Screens.all, id: \.self) { name in
                        NavigationLink(name) { ScreenView(name: name) }
                    }
                }
                .navigationTitle("ContextDatePicker")
            }
        }
    }
}

enum Screens {
    static let all = ["probe-compact", "probe-graphical", "probe-wheel", "probe-native",
                      "probe-ctx-inline", "probe-ctx-compact", "probe-ctx-sheet"]
}

struct ScreenView: View {
    let name: String
    @State private var date = Date()

    var body: some View {
        Form { picker }
            .id(name)
    }

    @ViewBuilder private var picker: some View {
        let base = ContextDatePicker(selection: $date, displayedComponents: .date) { Text("Date of birth") }
        switch name {
        case "probe-compact":
            base.datePickerContext(.birthDate(minimumAge: 18)).datePickerStyle(.compact)
        case "probe-graphical":
            base.datePickerContext(.birthDate(minimumAge: 18)).datePickerStyle(.graphical)
        case "probe-wheel":
            base.datePickerContext(.birthDate(minimumAge: 18)).datePickerStyle(.wheel)
        case "probe-native":
            base.datePickerStyle(.compact)
        case "probe-ctx-inline":
            base.datePickerContext(.birthDate(minimumAge: 18)).contextDatePickerStyle(.inline)
        case "probe-ctx-compact":
            base.datePickerContext(.birthDate(minimumAge: 18)).contextDatePickerStyle(.compact)
        case "probe-ctx-sheet":
            base.datePickerContext(.birthDate(minimumAge: 18)).contextDatePickerStyle(.sheet)
        default:
            Text("Unknown screen \(name)")
        }
    }
}
