import Carbon
import Foundation

let ids = ["com.google.inputmethod.Japanese", "com.google.inputmethod.Japanese.base"]
let sources = TISCreateInputSourceList(nil, true).takeRetainedValue() as NSArray
var found: [String: TISInputSource] = [:]

for case let source as TISInputSource in sources {
    guard let property = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else {
        continue
    }
    let id = Unmanaged<CFString>.fromOpaque(property).takeUnretainedValue() as String
    if ids.contains(id) {
        found[id] = source
    }
}

guard let inputMethod = found[ids[0]], let japanese = found[ids[1]] else {
    fputs("Google Japanese Input is not registered with macOS yet.\n", stderr)
    exit(1)
}

for source in [inputMethod, japanese] {
    let status = TISEnableInputSource(source)
    guard status == noErr else {
        fputs("Could not enable Google Japanese Input: \(status)\n", stderr)
        exit(1)
    }
}

let status = TISSelectInputSource(japanese)
guard status == noErr else {
    fputs("Could not select Google Japanese Input: \(status)\n", stderr)
    exit(1)
}
