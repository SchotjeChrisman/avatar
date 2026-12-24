// Plays the person and the screens in the check on a Mac.
// Usage: swift dev/mac_desktop.swift window
//            prints the left, top, width and height of the avatar's window
//        swift dev/mac_desktop.swift drag X Y RIGHT DOWN
//            drags what is at X Y so far, slower than a second
//        swift dev/mac_desktop.swift change-screen
//            gives the screen another resolution for a few seconds
import CoreGraphics
import Foundation

func fail(_ reason: String) -> Never {
    FileHandle.standardError.write(Data((reason + "\n").utf8))
    exit(1)
}

func avatarWindow() -> CGRect {
    let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    let bounds = windows
        .filter { $0[kCGWindowOwnerName as String] as? String == "Avatar" }
        .compactMap { CGRect(dictionaryRepresentation: $0[kCGWindowBounds as String] as! CFDictionary) }
    // The menu bar icon is a window too.
    guard let largest = bounds.max(by: { $0.height < $1.height }) else { fail("no window") }
    return largest
}

func move(_ type: CGEventType, to place: CGPoint) {
    CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: place, mouseButton: .left)?.post(tap: .cghidEventTap)
    usleep(50_000)
}

func drag(from start: CGPoint, by way: CGVector) {
    let steps = 40
    move(.mouseMoved, to: start)
    usleep(500_000)
    move(.leftMouseDown, to: start)
    for step in 1...steps {
        let part = CGFloat(step) / CGFloat(steps)
        move(.leftMouseDragged, to: CGPoint(x: start.x + way.dx * part, y: start.y + way.dy * part))
        // Halfway the hand rests, longer than the app waits after a drag.
        if step == steps / 2 { sleep(2) }
    }
    move(.leftMouseUp, to: CGPoint(x: start.x + way.dx, y: start.y + way.dy))
}

func changeScreen() {
    let screen = CGMainDisplayID()
    let modes = CGDisplayCopyAllDisplayModes(screen, nil) as? [CGDisplayMode] ?? []
    guard let usual = CGDisplayCopyDisplayMode(screen),
          let other = modes.first(where: { $0.width != usual.width && $0.width >= 1024 }) else { fail("only one resolution") }
    print("from \(usual.width)x\(usual.height) to \(other.width)x\(other.height) and back")
    guard CGDisplaySetDisplayMode(screen, other, nil) == .success else { fail("the resolution stays") }
    sleep(4)
    print("in between the window is at \(avatarWindow())")
    guard CGDisplaySetDisplayMode(screen, usual, nil) == .success else { fail("the resolution does not go back") }
    sleep(4)
}

let arguments = CommandLine.arguments.dropFirst()
let numbers = arguments.dropFirst().compactMap { Double($0) }
switch arguments.first {
case "window":
    let window = avatarWindow()
    print(Int(window.minX), Int(window.minY), Int(window.width), Int(window.height))
case "drag" where numbers.count == 4:
    drag(from: CGPoint(x: numbers[0], y: numbers[1]), by: CGVector(dx: numbers[2], dy: numbers[3]))
case "change-screen":
    changeScreen()
default:
    fail("see the top of this file")
}
