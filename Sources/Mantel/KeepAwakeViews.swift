import SwiftUI

/// The cup at the end of the tab bar on the Today tab: pick how long to keep the Mac awake, or turn it off.
struct KeepAwakeMenu: View {
    @ObservedObject var keepAwake: KeepAwakeService

    var body: some View {
        Menu {
            if keepAwake.isOn {
                // The tab bar has no room for the time, so it's here.
                Text(keepAwake.until.map { "On until \($0.formatted(date: .omitted, time: .shortened))" } ?? "On until turned off")
                Divider()
            }
            ForEach(KeepAwakeDuration.allCases, id: \.self) { duration in
                Button(duration.title) { keepAwake.turnOn(duration) }
            }
            if keepAwake.isOn {
                Divider()
                Button("Turn Off") { keepAwake.turnOff() }
            }
        } label: {
            Image(systemName: keepAwake.isOn ? "cup.and.saucer.fill" : "cup.and.saucer")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(keepAwake.isOn ? AnyShapeStyle(MantelStyle.amber) : AnyShapeStyle(.secondary))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help(keepAwake.isOn ? "Keeping the Mac awake" : "Keep the Mac awake")
    }
}

/// The small cup beside the notch, or on a monitor's tab, while Keep Awake is on.
struct KeepAwakeCup: View {
    @ObservedObject var keepAwake: KeepAwakeService

    var body: some View {
        if keepAwake.isOn {
            Image(systemName: "cup.and.saucer.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(MantelStyle.amber)
                .help("Keep Awake is on")
        }
    }
}
