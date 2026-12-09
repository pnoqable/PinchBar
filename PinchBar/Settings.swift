import Cocoa
import UniformTypeIdentifiers

class Settings: WithUserDefaults {
    struct Defaults {
        static let preMappings = ["Fix Logi Flags":          PreMapping.fixLogiFlags,
                                  "Logi Mouse Zoom":         PreMapping.logiMouseZoom,
                                  "Magic Mouse Zoom":        PreMapping.magicMouseZoom,
                                  "Middle Click":            PreMapping.middleClick,
                                  "Multi Click":             PreMapping.multiClick,
                                  "Multi Tap":               PreMapping.multiTap,
                                  "Other Mouse Scroll":      PreMapping.otherMouseScroll,
                                  "Other Mouse Zoom":        PreMapping.otherMouseZoom,
                                  "Right Option to Control": PreMapping.rightOptToCtrl]
        
        static let presets    = ["Cubase":        Preset(.cubase),
                                 "Cubase 13":     Preset(.cubase13),
                                 "Font Size":     Preset(.fontSize),
                                 "Font Size/cmd": Preset(.fontSizeCmd)]
        
        static let appPresets = ["Cubase": "Cubase"]
    }
    
    @UserDefault("preMappings") var preMappings = Defaults.preMappings
    @UserDefault("disabledPMs") var disabledPMs = Set<String>()
    @UserDefault("presets")     var presets     = Defaults.presets
    @UserDefault("appPresets")  var appPresets  = Defaults.appPresets
    
    var preMappingsSorted: [(key: String, value: PreMapping)] { preMappings.sortedByValueAndKey() }
    var preMappingNames: [String] { preMappingsSorted.map(\.key) }
    var presetNames: [String] { presets.keys.sorted() }
    var appNames: [String] { appPresets.keys.sorted() }
    
    var callWhenMappingsChanged: Callback?
    
    init() {
        // upgrade path: merge customized/user presets with newly added default presets
        preMappings.merge(Defaults.preMappings, uniquingKeysWith: returnFirst)
        presets.merge(Defaults.presets, uniquingKeysWith: returnFirst)
        appPresets.merge(Defaults.appPresets, uniquingKeysWith: returnFirst)
        
        NSLog("preMappingNames: \(preMappingNames.joined(separator: ", "))")
        NSLog("disabledPMs: \(disabledPMs.sorted().joined(separator: ", "))")
        NSLog("presetNames: \(presetNames.joined(separator: ", "))")
        NSLog("appNames: \(appNames.joined(separator: ", "))")
        
        setAllUserDefaultsChangedCallbacks(WeakFunc(self, \.callWhenMappingsChanged).call)
    }
    
    var enabledPreMappings: [any EventMapping] {
        preMappingsSorted.filter(!disabledPMs.contains ∘ \.key).map(\.value.mapping)
    }
    
    func mappings(for appName: String) -> [any EventMapping] {
        enabledPreMappings + presets[appPresets[appName]]
    }
    
    func interactiveExport() {
        let panel = NSSavePanel()
        panel.title = "Export Settings"
        panel.nameFieldStringValue = "PinchBar Settings.json"
        panel.allowedContentTypes = [.json]
        
        if panel.runModal() == .OK, let url = panel.url {
            do { try self.encodeAllUserDefaultsAsJSON().write(to: url) }
            catch { NSApplication.shared.presentError(error) }
        }
    }
    
    func interactiveImport() {
        let panel = NSOpenPanel()
        panel.title = "Import Settings"
        panel.allowedContentTypes = [.json]
        
        if panel.runModal() == .OK, let url = panel.url {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                do { try self.decodeAllUserDefaults(fromJSON: Data(contentsOf: url)) }
                catch { NSApplication.shared.presentError(error) }
            }
        }
    }
}
