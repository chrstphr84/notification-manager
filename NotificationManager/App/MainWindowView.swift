import SwiftUI

struct MainWindowView: View {
    @Bindable var shell: ShellState

    var body: some View {
        // Selection is shared with menu commands; these are UI sections, not native window tabs.
        // https://developer.apple.com/documentation/swiftui/tabview
        TabView(selection: $shell.section) {
            ShellView(destination: .settings, shell: shell)
                .tabItem { Label("General", systemImage: "gearshape") }
                .tag(ShellSection.settings)
            ShellView(destination: .probe, shell: shell)
                .tabItem { Label("Read-only Probe", systemImage: "magnifyingglass") }
                .tag(ShellSection.probe)
            ShellView(destination: .rules, shell: shell)
                .tabItem { Label("Rules", systemImage: "line.3.horizontal.decrease.circle") }
                .tag(ShellSection.rules)
            ShellView(destination: .changelog, shell: shell)
                .tabItem { Label("What’s New", systemImage: "doc.text") }
                .tag(ShellSection.changelog)
        }
        .padding(12)
    }
}
