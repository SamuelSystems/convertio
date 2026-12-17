import SwiftUI
import ServiceManagement
import ConvertioCore

struct PreferencesView: View {
    @State private var sensitivity = Preferences.sensitivity
    @State private var quality = Preferences.imageQuality
    @State private var hidden = Preferences.hiddenFormats
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

    private let sections: [(String, [Format])] = ["Foto", "Video", "Audio"].map { s in (s, Format.all.filter { $0.section == s }) }

    var body: some View {
        Form {
            Section("Scuotimento") {
                Picker("Sensibilità", selection: $sensitivity) {
                    ForEach(Sensitivity.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
                Text("Più alta = basta un movimento più piccolo e veloce.").font(.caption).foregroundStyle(.secondary)
            }
            Section("Qualità") {
                HStack {
                    Slider(value: $quality, in: 0.5...1.0, step: 0.05)
                    Text("\(Int(quality * 100))%").monospacedDigit().frame(width: 44, alignment: .trailing)
                }
                Text("Per JPG, HEIC e WebP.").font(.caption).foregroundStyle(.secondary)
            }
            Section("Formati nel menu") {
                ForEach(sections, id: \.0) { title, formats in
                    LabeledContent(title) {
                        HStack {
                            ForEach(formats) { f in
                                Toggle(f.label, isOn: Binding(
                                    get: { !hidden.contains(f.id) },
                                    set: { on in if on { hidden.remove(f.id) } else { hidden.insert(f.id) } }))
                                    .toggleStyle(.checkbox)
                            }
                        }
                    }
                }
            }
            Section("Sistema") {
                Toggle("Apri all'avvio del Mac", isOn: $launchAtLogin)
                if let loginError { Text(loginError).font(.caption).foregroundStyle(.red) }
            }
        }
        .formStyle(.grouped)
        .frame(width: 520)
        .fixedSize(horizontal: false, vertical: true)
        .onChange(of: sensitivity) { _, v in Preferences.sensitivity = v }
        .onChange(of: quality) { _, v in Preferences.imageQuality = v }
        .onChange(of: hidden) { _, v in Preferences.hiddenFormats = v }
        .onChange(of: launchAtLogin) { _, on in
            do {
                if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                loginError = nil
            } catch {
                loginError = "Impossibile cambiare: \(error.localizedDescription)"
                launchAtLogin = SMAppService.mainApp.status == .enabled
            }
        }
    }
}
