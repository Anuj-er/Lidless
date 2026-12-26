import AppKit
import Carbon.HIToolbox
import IOKit.ps
import IOKit.graphics
import ServiceManagement
import SwiftUI
import UserNotifications
#if LIDLESS_UPDATES
import Sparkle
#endif

enum Preset: Int, CaseIterable {
    case half = 30, one = 60, two = 120, four = 240, eight = 480, forever = 0

    var label: String {
        switch self {
        case .half: return "30m"
        case .forever: return "Forever"
        default: return "\(rawValue / 60)h"
        }
    }
}

enum SliderStop: Int, CaseIterable, Identifiable {
    case off = 0
    case half = 30
    case one = 60
    case two = 120
    case four = 240
    case eight = 480
    case forever = -1

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .off: return "Off"
        case .half: return "30m"
        case .one: return "1h"
        case .two: return "2h"
        case .four: return "4h"
        case .eight: return "8h"
        case .forever: return "∞"
        }
    }

    var spokenText: String {
        switch self {
        case .off: return "Normal sleep"
        case .half: return "30 minutes"
        case .one: return "1 hour"
        case .two: return "2 hours"
        case .four: return "4 hours"
        case .eight: return "8 hours"
        case .forever: return "Forever"
        }
    }

    var liveTitle: String {
        switch self {
        case .off: return "Allow normal sleep"
        case .half: return "Awake for 30 minutes"
        case .one: return "Awake for 1 hour"
        case .two: return "Awake for 2 hours"
        case .four: return "Awake for 4 hours"
        case .eight: return "Awake for 8 hours"
        case .forever: return "Awake indefinitely"
        }
    }

    var index: Int {
        Self.allCases.firstIndex(of: self) ?? 0
    }

    var fraction: Double {
        Double(index) / Double(Self.allCases.count - 1)
    }

    var preset: Preset? {
        switch self {
        case .off: return nil
        case .half: return .half
        case .one: return .one
        case .two: return .two
        case .four: return .four
        case .eight: return .eight
        case .forever: return .forever
        }
    }

    static func from(index: Int) -> SliderStop {
        let clamped = max(0, min(allCases.count - 1, index))
        return allCases[clamped]
    }

    static func from(fraction: Double) -> SliderStop {
        let count = Double(allCases.count - 1)
        let idx = Int(round(max(0, min(1, fraction)) * count))
        return from(index: idx)
    }

    static func from(preset: Preset?) -> SliderStop {
        guard let preset else { return .forever }
        switch preset {
        case .half: return .half
        case .one: return .one
        case .two: return .two
        case .four: return .four
        case .eight: return .eight
        case .forever: return .forever
        }
    }
}


struct Session: Equatable {
    let start: Date
    let end: Date
    let preset: Preset?

    static func timed(_ preset: Preset, at now: Date) -> Session? {
        guard preset != .forever else { return nil }
        return Session(start: now, end: now.addingTimeInterval(Double(preset.rawValue * 60)), preset: preset)
    }

    func remaining(at now: Date) -> TimeInterval { max(0, end.timeIntervalSince(now)) }
    func fraction(at now: Date) -> Double { min(1, remaining(at: now) / end.timeIntervalSince(start)) }
    var warning: Date { end.addingTimeInterval(-300) }

    // An unverified request must never extend or cancel an existing safety deadline.
    static func afterStart(previous: Session?, requested: Session?, actual: Bool?, failed: Bool) -> Session? {
        if actual == false { return nil }
        if failed, let previous {
            if let requested, requested.end < previous.end { return requested }
            return previous
        }
        return requested
    }

    func extended(at now: Date) -> Session? {
        guard now < end else { return nil }
        return Session(start: start, end: end.addingTimeInterval(3600), preset: nil)
    }
}

struct Battery {
    let unplugged: Bool
    let percent: Double

    static func blocksAwake(enabled: Bool, reading: Battery?) -> Bool {
        guard enabled, let reading else { return false }
        return reading.unplugged && reading.percent < 20
    }

    static func current() -> Battery? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        for source in sources {
            guard let values = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  values[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let state = values[kIOPSPowerSourceStateKey] as? String,
                  let current = values[kIOPSCurrentCapacityKey] as? Double,
                  let maximum = values[kIOPSMaxCapacityKey] as? Double, maximum > 0 else { continue }
            return Battery(unplugged: state == kIOPSBatteryPowerValue, percent: current * 100 / maximum)
        }
        return nil
    }
}

enum Power {
    struct Failure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    static func parse(_ output: String) throws -> Bool {
        for line in output.split(whereSeparator: \.isNewline) {
            let fields = line.split(whereSeparator: \.isWhitespace)
            guard fields.count == 2, fields[0] == "SleepDisabled" else { continue }
            if fields[1] == "1" { return true }
            if fields[1] == "0" { return false }
        }
        throw Failure(message: "pmset did not report a valid SleepDisabled value.")
    }

    fileprivate static func run(_ path: String, _ arguments: [String]) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        let output = Pipe()
        process.standardOutput = output
        process.standardError = output
        try process.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let text = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        guard process.terminationReason == .exit, process.terminationStatus == 0 else {
            throw Failure(message: text.isEmpty ? "\(path) exited with status \(process.terminationStatus)." : String(text.prefix(180)))
        }
        return text
    }

    static func read() throws -> Bool { try parse(run("/usr/bin/pmset", ["-g"])) }

    static func write(_ awake: Bool) throws {
        _ = try run("/usr/bin/sudo", ["-n", "-k", "/usr/bin/pmset", "-a", "disablesleep", awake ? "1" : "0"])
    }

    // Even an unsuccessful write can have changed system state. Only trust the readback.
    static func verify(_ requested: Bool, write: (Bool) throws -> Void = write,
                       read: () throws -> Bool = read) -> (actual: Bool?, error: String?) {
        var failure: String?
        do { try write(requested) } catch { failure = error.localizedDescription }
        do {
            let actual = try read()
            if actual != requested && failure == nil { failure = "pmset did not apply the change." }
            return (actual, failure)
        } catch {
            return (nil, [failure, error.localizedDescription].compactMap { $0 }.joined(separator: "\n"))
        }
    }
}

// MARK: - Sleep ownership and recovery

enum Safety {
    static func tooHot(_ state: ProcessInfo.ThermalState) -> Bool {
        switch state {
        case .nominal, .fair: return false
        case .serious, .critical: return true
        @unknown default: return true
        }
    }

    static func canStart(current: Bool?, owned: Bool, hot: Bool, batteryBlocked: Bool) -> Bool {
        !hot && !batteryBlocked && (current == false || (current == true && owned))
    }
}

// Keep a durable marker until pmset confirms normal sleep. The helper inherits
// the same advisory lock, preventing another copy racing a crash recovery.
final class SleepOwner {
    private let folder: URL
    private var marker: URL { folder.appendingPathComponent("awake") }
    private var lock: FileHandle?
    private var channel: Pipe?
    private var helper: Process?

    init(folder: URL = URL.applicationSupportDirectory.appendingPathComponent("com.anuj.lidless")) {
        self.folder = folder
    }

    var ownsSleep: Bool { FileManager.default.fileExists(atPath: marker.path) }
    var monitoring: Bool { helper?.isRunning == true }

    func acquire() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        let fd = open(folder.appendingPathComponent("session.lock").path,
                      O_RDWR | O_CREAT | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard fd >= 0 else { throw Power.Failure(message: "Cannot open the recovery lock.") }
        guard flock(fd, LOCK_EX | LOCK_NB) == 0 else {
            close(fd)
            throw Power.Failure(message: "Lidless is already running or restoring sleep. Please try again shortly.")
        }
        lock = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    }

    func arm() throws {
        guard let lock, let executable = Bundle.main.executableURL else {
            throw Power.Failure(message: "Sleep recovery is unavailable.")
        }
        if !monitoring {
            let child = Process()
            let pipe = Pipe()
            child.executableURL = executable
            child.arguments = ["--sleep-watchdog"]
            child.standardInput = pipe
            child.standardOutput = lock
            child.standardError = FileHandle.nullDevice
            try child.run()
            helper = child
            channel = pipe
        }
        if !ownsSleep {
            try Data("Lidless\n".utf8).write(to: marker, options: .atomic)
        }
    }

    func clear() throws {
        if ownsSleep { try FileManager.default.removeItem(at: marker) }
    }

    // Used on launch and after a pipe closes. Never change an unowned setting.
    @discardableResult
    func recover(read: () throws -> Bool = Power.read,
                 reset: () -> Bool = { Power.verify(false).actual == false }) -> Bool {
        guard ownsSleep else { return true }
        if (try? read()) != false && !reset() { return false }
        do { try clear(); return true } catch { return false }
    }

    func watch() -> Int32 {
        // A standalone command line invocation must not restore an active app's
        // session. The actual helper inherits the lock and a pipe from arm().
        var input = stat(), output = stat(), expected = stat()
        guard fstat(STDIN_FILENO, &input) == 0, (input.st_mode & S_IFMT) == S_IFIFO,
              fstat(STDOUT_FILENO, &output) == 0,
              lstat(folder.appendingPathComponent("session.lock").path, &expected) == 0,
              output.st_dev == expected.st_dev, output.st_ino == expected.st_ino,
              flock(STDOUT_FILENO, LOCK_EX | LOCK_NB) == 0 else { return 2 }
        // EOF is delivered even for SIGKILL. Give an in-flight pmset time to finish.
        _ = FileHandle.standardInput.readDataToEndOfFile()
        guard ownsSleep else { return 0 }
        for delay in [1.0, 2.0, 5.0] {
            Thread.sleep(forTimeInterval: delay)
            if recover() { return 0 }
        }
        return 1
    }
}

// MARK: - Explicit, account-scoped setup

enum PermissionSetup {
    // Only the numeric real uid enters the script. Build and validate the rule
    // in a root-owned directory, then publish it without replacing any file.
    static func script(uid: uid_t) -> String {
        """
        set -eu
        umask 077
        rule=/private/etc/sudoers.d/lidless
        if [ -e "$rule" ] || [ -L "$rule" ]; then
          echo "Existing Lidless permissions were left unchanged. Review the rule with your administrator." >&2
          exit 1
        fi
        tmp=$(/usr/bin/mktemp /private/etc/sudoers.d/.lidless.XXXXXXXX)
        trap '/bin/rm -f "$tmp"' EXIT
        /usr/bin/printf '%s\\n' '#\(uid) ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1' > "$tmp"
        /usr/sbin/chown root:wheel "$tmp"
        /bin/chmod 0440 "$tmp"
        /usr/sbin/visudo -cf "$tmp"
        /bin/ln -h "$tmp" "$rule"
        if ! /usr/sbin/visudo -c; then
          [ "$rule" -ef "$tmp" ] && /bin/rm -f "$rule"
          exit 1
        fi
        """
    }

    static func available() -> Bool {
        ["0", "1"].allSatisfy { value in
            (try? Power.run("/usr/bin/sudo", ["-n", "-l", "/usr/bin/pmset", "-a", "disablesleep", value])) != nil
        }
    }

    static func authorize() throws {
        let request = "on run argv\ndo shell script (item 1 of argv) with administrator privileges\nend run"
        _ = try Power.run("/usr/bin/osascript", ["-e", request, script(uid: getuid())])
    }
}

func selfTest() -> Int32 {
    var failures = 0
    func check(_ name: String, _ test: @autoclosure () throws -> Bool) {
        do {
            if try test() { print("PASS  \(name)"); return }
        } catch { print(error.localizedDescription) }
        failures += 1
        print("FAIL  \(name)")
    }
    let now = Date(timeIntervalSince1970: 1000)
    guard let timer = Session.timed(.half, at: now) else { print("FAIL  creating timer"); return 1 }
    check("forever has no deadline", Session.timed(.forever, at: now) == nil)
    check("halfway through 30m", timer.fraction(at: now.addingTimeInterval(900)) == 0.5)
    check("five-minute warning", timer.remaining(at: timer.warning) == 300)
    check("expiry and late wake", timer.remaining(at: timer.end) == 0 && timer.remaining(at: timer.end.addingTimeInterval(1)) == 0)
    check("extend from deadline, not action time", timer.extended(at: timer.warning)?.end == timer.end.addingTimeInterval(3600))
    check("expired action rejected", timer.extended(at: timer.end) == nil)
    check("failed change to forever keeps deadline", Session.afterStart(previous: timer, requested: nil, actual: nil, failed: true) == timer)
    check("unverified start keeps safety deadline", Session.afterStart(previous: nil, requested: timer, actual: nil, failed: true) == timer)
    check("verified normal sleep cancels timer", Session.afterStart(previous: timer, requested: timer, actual: false, failed: true) == nil)
    let low = Battery(unplugged: true, percent: 19)
    check("below 20% on battery", Battery.blocksAwake(enabled: true, reading: low))
    check("exactly 20% allowed", !Battery.blocksAwake(enabled: true, reading: Battery(unplugged: true, percent: 20)))
    check("AC power allowed", !Battery.blocksAwake(enabled: true, reading: Battery(unplugged: false, percent: 5)))
    check("guard off or no battery", !Battery.blocksAwake(enabled: false, reading: low) && !Battery.blocksAwake(enabled: true, reading: nil))
    check("pmset whitespace", try Power.parse(" SleepDisabled\t\t1\n sleep 0") && !Power.parse("SleepDisabled  0"))
    let failed = Power.verify(true, write: { _ in throw Power.Failure(message: "denied") }, read: { false })
    check("failed write still reads state", failed.actual == false && failed.error == "denied")
    let mismatch = Power.verify(true, write: { _ in }, read: { false })
    check("successful exit is not proof", mismatch.actual == false && mismatch.error != nil)
    let unknown = Power.verify(true, write: { _ in }, read: { try Power.parse("sleep 0\nSleepDisabled 10") })
    check("unverified state stays unknown", unknown.actual == nil && unknown.error != nil)
    check("slider has 7 stops", SliderStop.allCases.count == 7)
    check("slider stop 0 is off", SliderStop.from(index: 0) == .off && SliderStop.from(fraction: 0.0) == .off)
    check("slider stop 6 is forever", SliderStop.from(index: 6) == .forever && SliderStop.from(fraction: 1.0) == .forever)
    check("slider middle stop is 2h", SliderStop.from(fraction: 0.5) == .two)
    check("preset mapping matches", SliderStop.from(preset: .one) == .one && SliderStop.from(preset: nil) == .forever)
    check("cool Mac allows a session", !Safety.tooHot(.nominal) && !Safety.tooHot(.fair))
    check("thermal protection on AC and battery", Safety.tooHot(.serious) && Safety.tooHot(.critical))
    check("heat blocks a start", !Safety.canStart(current: false, owned: false, hot: true, batteryBlocked: false))
    check("unknown state prevents writes", !Safety.canStart(current: nil, owned: false, hot: false, batteryBlocked: false))
    check("external setting preserved", !Safety.canStart(current: true, owned: false, hot: false, batteryBlocked: false))
    check("owned timer may change", Safety.canStart(current: true, owned: true, hot: false, batteryBlocked: false))
    let sandbox = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: sandbox) }
    let owner = SleepOwner(folder: sandbox)
    do {
        try owner.acquire()
        let second = SleepOwner(folder: sandbox)
        check("second copy excluded", (try? second.acquire()) == nil)
        var writes = 0
        check("no marker skips recovery", owner.recover(read: { true }, reset: { writes += 1; return true }) && writes == 0)
        try Data().write(to: sandbox.appendingPathComponent("awake"))
        check("failed recovery retains marker", !owner.recover(read: { true }, reset: { false }) && owner.ownsSleep)
        check("verified restore clears ownership", owner.recover(read: { true }, reset: { true }) && !owner.ownsSleep)
        try Data().write(to: sandbox.appendingPathComponent("awake"))
        check("already asleep needs no write", owner.recover(read: { false }, reset: { writes += 1; return false }) && writes == 0)
    } catch { failures += 1; print("FAIL  recovery test setup", error) }
    let setup = PermissionSetup.script(uid: 501)
    check("setup limited to two commands", setup.contains("#501 ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1'"))
    check("setup validates before publishing", setup.contains("/usr/sbin/visudo -cf") && setup.contains("/bin/ln -h"))
    print(failures == 0 ? "All tests passed." : "\(failures) failed.")
    return failures == 0 ? 0 : 1
}

enum DisplayBrightness {
    private static func service() -> io_service_t {
        IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IODisplayConnect"))
    }
    static func get() -> Float? {
        let svc = service(); guard svc != 0 else { return nil }
        defer { IOObjectRelease(svc) }
        var value: Float = 0
        let result = IODisplayGetFloatParameter(svc, 0, kIODisplayBrightnessKey as CFString, &value)
        return result == kIOReturnSuccess ? value : nil
    }
    static func set(_ value: Float) {
        let svc = service(); guard svc != 0 else { return }
        defer { IOObjectRelease(svc) }
        _ = IODisplaySetFloatParameter(svc, 0, kIODisplayBrightnessKey as CFString, value)
    }
    static var lidClosed: Bool {
        let root = IORegistryEntryFromPath(kIOMainPortDefault, "IOPMrootDomain")
        guard root != 0 else { return false }
        defer { IOObjectRelease(root) }
        let prop = IORegistryEntryCreateCFProperty(root, "AppleClamshellState" as CFString, kCFAllocatorDefault, 0)
        return (prop?.takeRetainedValue() as? Bool) ?? false
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject, NSPopoverDelegate, UNUserNotificationCenterDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let popover = NSPopover()
    private let notices = UNUserNotificationCenter.current()
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private var powerSource: CFRunLoopSource?
    private var alarm: Timer?
    private var warningID: String?
    private var restoring = false
    private let owner = SleepOwner()
    private var thermalObserver: NSObjectProtocol?
    private var recoveryPending = false
    private var retryAfter = Date.distantPast
    @Published private(set) var thermalBlocked = false
    @Published private(set) var needsSetup = false
    @Published private(set) var settingUp = false
    @Published private(set) var setupMessage: String?
    #if LIDLESS_UPDATES
    private var updater: SPUStandardUpdaterController?
    @Published private(set) var automaticUpdates = false
    #endif
    private var iconTimer: Timer?
    private var iconPhase: Double = 0
    private var displayAsleep = false
    private(set) var bouncedAt = Date.distantPast
    @Published private(set) var awake: Bool? {
        didSet {
            if let awake, let oldValue, awake != oldValue, popover.isShown { bouncedAt = Date() }
        }
    }
    @Published private(set) var session: Session?
    @Published private(set) var guardEnabled = UserDefaults.standard.object(forKey: "batteryGuard") as? Bool ?? true
    @Published private(set) var login = SMAppService.mainApp.status
    @Published private(set) var powerError: String?
    @Published private(set) var noticeError: String?
    @Published private(set) var loginError: String?
    @Published private(set) var integrationErrors: [String] = []
    @Published private(set) var notificationsDenied = false
    @Published private(set) var batteryPercent: Int?
    @Published private(set) var awakeSecondsThisWeek: Double =
        UserDefaults.standard.double(forKey: "awakeSecondsThisWeek")
    private var awakeSince: Date?
    @Published private(set) var isDragging = false
    @Published private(set) var dragFraction: Double = 0.0
    @Published private(set) var dragStop: SliderStop = .off
    private var lastHapticStop: SliderStop = .off
    @Published var settingsExpanded = false
    @Published private(set) var dimOnLidClose = UserDefaults.standard.object(forKey: "dimOnLidClose") as? Bool ?? true
    private var lidTimer: Timer?
    private var lidWasClosed = false
    private var savedBrightness: Float?
    @Published private(set) var recordingShortcut = false
    private var keyMonitor: Any?
    @Published private(set) var shortcutLabel = UserDefaults.standard.string(forKey: "shortcutLabel") ?? "⌃⌥S"
    @Published private(set) var soundEnabled = UserDefaults.standard.object(forKey: "soundEnabled") as? Bool ?? false
    @Published private(set) var watchedAppName: String?
    private var watchedPID: pid_t?

    func applicationDidFinishLaunching(_ notification: Notification) {
        do { try owner.acquire() } catch {
            let alert = NSAlert()
            alert.messageText = "Lidless couldn’t start"
            alert.informativeText = error.localizedDescription
            alert.runModal()
            exit(1)
        }
        // Recover before starting timers or accepting commands.
        if !owner.recover() {
            recoveryPending = true
            needsSetup = true
            powerError = "Sleep recovery is pending. Check access and choose Off."
        }
        needsSetup = needsSetup || !PermissionSetup.available()
        thermalBlocked = Safety.tooHot(ProcessInfo.processInfo.thermalState)
        thermalObserver = NotificationCenter.default.addObserver(
            forName: ProcessInfo.thermalStateDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.thermalChanged() }
        }
        #if LIDLESS_UPDATES
        updater = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
        automaticUpdates = updater?.updater.automaticallyChecksForUpdates == true
        #endif
        popover.behavior = .transient
        popover.delegate = self
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(clicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        setUpNotifications()
        registerShortcut()
        powerSource = IOPSNotificationCreateRunLoopSource({ _ in
            (NSApp.delegate as? AppDelegate)?.batteryChanged()
        }, nil)?.takeRetainedValue()
        if let powerSource {
            CFRunLoopAddSource(CFRunLoopGetMain(), powerSource, .commonModes)
        } else {
            integrationErrors.append("Battery monitoring unavailable.")
        }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(resume(_:)),
            name: NSWorkspace.didWakeNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(screensDidSleep),
            name: NSWorkspace.screensDidSleepNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(screensDidWake),
            name: NSWorkspace.screensDidWakeNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(accessibilityDisplayChanged),
            name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(resume(_:)),
            name: .NSSystemClockDidChange, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(appTerminated(_:)),
            name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        lidTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            Task { @MainActor in (NSApp.delegate as? AppDelegate)?.lidCheck() }
        }
        refresh()
        batteryChanged()
        syncIconAnimation()
    }

    private var shouldAnimateIcon: Bool {
        !thermalBlocked && !displayAsleep && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    private func syncIconAnimation() {
        if shouldAnimateIcon {
            if iconTimer == nil {
                let timer = Timer(timeInterval: 1.0 / 30.0, target: self, selector: #selector(iconTick), userInfo: nil, repeats: true)
                RunLoop.main.add(timer, forMode: .common)
                iconTimer = timer
            }
        } else {
            iconTimer?.invalidate()
            iconTimer = nil
            iconPhase = 0
            updateIconImage()
        }
    }

    @objc private func iconTick() {
        iconPhase = (iconPhase + 1.0 / 30.0).truncatingRemainder(dividingBy: 1000)
        updateIconImage()
    }

    @objc private func screensDidSleep() {
        displayAsleep = true
        syncIconAnimation()
    }

    @objc private func screensDidWake() {
        displayAsleep = false
        syncIconAnimation()
        resume(Notification(name: NSWorkspace.didWakeNotification))
    }

    @objc private func accessibilityDisplayChanged() {
        syncIconAnimation()
    }

    private func drawIcon(awake: Bool, phase: Double) -> NSImage {
        let size = NSSize(width: 22, height: 22)
        let t = phase
        let image = NSImage(size: size, flipped: false) { _ in
            let color: NSColor = awake ? .controlAccentColor : .black
            color.setStroke()
            color.setFill()
            // Mug body
            let mug = NSBezierPath(roundedRect: NSRect(x: 3.5, y: 3, width: 11, height: 9.5), xRadius: 2, yRadius: 2)
            mug.lineWidth = 1.6
            if awake { mug.fill() } else { mug.stroke() }
            // Handle
            let handle = NSBezierPath()
            handle.appendArc(withCenter: NSPoint(x: 15.5, y: 7.75), radius: 2.6, startAngle: -65, endAngle: 65)
            handle.lineWidth = 1.6
            handle.stroke()
            // Saucer
            let saucer = NSBezierPath()
            saucer.move(to: NSPoint(x: 2.5, y: 1.2))
            saucer.line(to: NSPoint(x: 15.5, y: 1.2))
            saucer.lineWidth = 1.6
            saucer.lineCapStyle = .round
            saucer.stroke()
            if awake {
                // Animated steam: two wavy lines rising
                for (i, x) in [6.5, 10.5].enumerated() {
                    let steam = NSBezierPath()
                    let lift = (t * 2.0 + Double(i) * 0.5).truncatingRemainder(dividingBy: 1.0)
                    let alpha = CGFloat(1.0 - lift)
                    NSColor.controlAccentColor.withAlphaComponent(alpha).setStroke()
                    let baseY = 14.0 + lift * 3.0
                    steam.move(to: NSPoint(x: x, y: baseY))
                    steam.curve(to: NSPoint(x: x, y: baseY + 4.5),
                                controlPoint1: NSPoint(x: x - 1.6, y: baseY + 1.5),
                                controlPoint2: NSPoint(x: x + 1.6, y: baseY + 3.0))
                    steam.lineWidth = 1.5
                    steam.lineCapStyle = .round
                    steam.stroke()
                }
            } else {
                // Animated Zzz floating up and fading
                for i in 0..<2 {
                    let lift = (t * 0.7 + Double(i) * 0.5).truncatingRemainder(dividingBy: 1.0)
                    let alpha = CGFloat(1.0 - lift * 0.8)
                    let fontSize = 6.0 + Double(i) * 2.0
                    let attrs: [NSAttributedString.Key: Any] = [
                        .font: NSFont.boldSystemFont(ofSize: fontSize),
                        .foregroundColor: NSColor.black.withAlphaComponent(alpha)
                    ]
                    let z = NSAttributedString(string: "z", attributes: attrs)
                    z.draw(at: NSPoint(x: 7.0 + Double(i) * 4.5 + lift * 1.5, y: 12.5 + lift * 4.0))
                }
            }
            return true
        }
        image.isTemplate = !awake
        return image
    }

    var summary: String {
        switch awake {
        case nil: return "Sleep state unknown"
        case .some(false): return batteryPercent.map { "Normal sleep · battery \($0)%" } ?? "Normal sleep"
        case .some(true):
            if let session {
                if session.end <= Date() { return "Awake • timer expired" }
                return "Awake until \(session.end.formatted(date: .omitted, time: .shortened))"
            }
            return "Awake indefinitely"
        }
    }

    func selected(_ preset: Preset) -> Bool {
        awake == true && (session == nil ? preset == .forever : session?.preset == preset)
    }

    private func updateIconImage() {
        guard let button = statusItem.button else { return }
        if let awake { button.image = drawIcon(awake: awake, phase: iconPhase) }
        else { button.image = NSImage(systemSymbolName: "questionmark.circle", accessibilityDescription: summary) }
    }

    private func updateIcon() {
        if awake == true, awakeSince == nil { awakeSince = Date() }
        if awake != true, let since = awakeSince {
            awakeSince = nil
            // Reset weekly counter each Monday-ish (7-day window from first use)
            let defaults = UserDefaults.standard
            let windowStart = defaults.object(forKey: "awakeWindowStart") as? Date ?? Date()
            if Date().timeIntervalSince(windowStart) > 7 * 24 * 3600 {
                defaults.set(Date(), forKey: "awakeWindowStart")
                awakeSecondsThisWeek = 0
            }
            awakeSecondsThisWeek += Date().timeIntervalSince(since)
            defaults.set(awakeSecondsThisWeek, forKey: "awakeSecondsThisWeek")
        }
        guard let button = statusItem.button else { return }
        updateIconImage()
        button.toolTip = [summary, powerError].compactMap { $0 }.joined(separator: "\n")
        button.setAccessibilityLabel("Lidless: \(summary)")
    }

    func countdownFraction(at now: Date) -> Double {
        guard awake == true else { return 0.0 }
        guard let session else { return 1.0 }
        let total = session.end.timeIntervalSince(session.start)
        guard total > 0 else { return 0.0 }
        let remaining = max(0, session.end.timeIntervalSince(now))
        let ratio = min(1.0, max(0.0, remaining / total))
        let stop = SliderStop.from(preset: session.preset)
        return (Double(stop.index) * ratio) / 6.0
    }

    func currentSliderStop(at now: Date) -> SliderStop {
        guard awake == true else { return .off }
        guard session != nil else { return .forever }
        let fraction = countdownFraction(at: now)
        return SliderStop.from(fraction: fraction)
    }


    func sliderDragChanged(to rawFraction: Double) {
        isDragging = true
        let clamped = max(0.0, min(1.0, rawFraction))
        dragFraction = clamped
        let newStop = SliderStop.from(fraction: clamped)
        if newStop != dragStop {
            dragStop = newStop
            if newStop != lastHapticStop {
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .default)
                lastHapticStop = newStop
            }
        }
    }

    func sliderDragEnded() {
        let stop = dragStop
        isDragging = false
        bouncedAt = Date()
        selectStop(stop)
    }

    func selectStop(_ stop: SliderStop) {
        dragFraction = stop.fraction
        dragStop = stop
        lastHapticStop = stop
        bouncedAt = Date()
        if stop == .off {
            restore()
        } else if stop == .forever {
            start(.forever)
        } else if let preset = stop.preset {
            start(preset)
        }
    }

    func stepSlider(forward: Bool) {
        let current = isDragging ? dragStop : currentSliderStop(at: Date())
        let nextIndex = forward ? min(6, current.index + 1) : max(0, current.index - 1)
        selectStop(SliderStop.from(index: nextIndex))
    }

    @objc private func clicked(_ button: NSStatusBarButton) {
        if NSApp.currentEvent?.type == .rightMouseUp {
            popover.performClose(nil)
            refresh()
            quickMenu().popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.minY), in: button)
        } else if popover.isShown {
            popover.performClose(nil)
        } else {
            refresh()
            login = SMAppService.mainApp.status
            dragFraction = countdownFraction(at: Date())
            dragStop = currentSliderStop(at: Date())
            isDragging = false
            let host = NSHostingController(rootView: Panel(model: self))
            host.view.setFrameSize(host.view.fittingSize)
            popover.contentSize = host.view.fittingSize
            popover.contentViewController = host
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    func popoverDidClose(_ notification: Notification) {
        popover.contentViewController = nil
    }

    func fitPanel(_ size: CGSize) {
        if popover.isShown, popover.contentSize != size { popover.contentSize = size }
    }

    private func quickMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(withTitle: summary, action: nil, keyEquivalent: "")
        if let powerError { menu.addItem(withTitle: powerError, action: nil, keyEquivalent: "") }
        menu.addItem(.separator())
        let title = awake == false ? "Keep Awake" : "Restore Normal Sleep"
        menu.addItem(withTitle: title, action: #selector(toggle), keyEquivalent: "")
        let timers = NSMenu()
        for preset in Preset.allCases {
            let item = timers.addItem(withTitle: preset.label, action: #selector(choose(_:)), keyEquivalent: "")
            item.tag = preset.rawValue
            item.target = self
            item.state = selected(preset) ? .on : .off
        }
        menu.addItem(withTitle: "Keep Awake For", action: nil, keyEquivalent: "").submenu = timers
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Lidless", action: #selector(quit), keyEquivalent: "q")
        for item in menu.items where item.action != nil { item.target = self }
        return menu
    }

    @objc private func choose(_ sender: NSMenuItem) {
        if let preset = Preset(rawValue: sender.tag) { start(preset) }
    }

    @objc func toggle() {
        if soundEnabled { NSSound(named: "Glass")?.play() }
        if awake == false { start(.forever) } else { restore() }
    }

    private func registerShortcut() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let target = GetApplicationEventTarget()
        let installed = InstallEventHandler(target, { _, event, _ in
            var id = EventHotKeyID()
            guard GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                    nil, MemoryLayout<EventHotKeyID>.size, nil, &id) == noErr,
                  id.signature == 0x536C5470, id.id == 1 else { return OSStatus(eventNotHandledErr) }
            DispatchQueue.main.async { (NSApp.delegate as? AppDelegate)?.shortcut() }
            return noErr
        }, 1, &spec, nil, &handler)
        let id = EventHotKeyID(signature: 0x536C5470, id: 1)
        let keyCode = UInt32(UserDefaults.standard.object(forKey: "shortcutKeyCode") as? Int ?? kVK_ANSI_S)
        let modifiers = UInt32(UserDefaults.standard.object(forKey: "shortcutModifiers") as? Int ?? (controlKey | optionKey))
        if installed != noErr || RegisterEventHotKey(keyCode, modifiers, id,
                                                    target, 0, &hotKey) != noErr {
            integrationErrors.append("\(shortcutLabel) is unavailable. Check other keyboard shortcuts.")
        }
    }

    func setShortcut(keyCode: Int, carbonModifiers: Int, label: String) {
        if let hotKey { UnregisterEventHotKey(hotKey); self.hotKey = nil }
        UserDefaults.standard.set(keyCode, forKey: "shortcutKeyCode")
        UserDefaults.standard.set(carbonModifiers, forKey: "shortcutModifiers")
        UserDefaults.standard.set(label, forKey: "shortcutLabel")
        shortcutLabel = label
        let id = EventHotKeyID(signature: 0x536C5470, id: 1)
        if RegisterEventHotKey(UInt32(keyCode), UInt32(carbonModifiers), id,
                               GetApplicationEventTarget(), 0, &hotKey) != noErr {
            integrationErrors = ["\(label) is unavailable. It may clash with another app."]
        } else {
            integrationErrors = []
        }
    }

    func startRecordingShortcut() {
        guard !recordingShortcut else { return }
        recordingShortcut = true
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            if event.keyCode == 53 { // Escape cancels
                self.stopRecordingShortcut()
                return nil
            }
            let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
            guard !flags.isEmpty,
                  let chars = event.charactersIgnoringModifiers, !chars.isEmpty else {
                return nil // wait for a real combo with a modifier
            }
            var carbon = 0
            var label = ""
            if flags.contains(.control) { carbon |= controlKey; label += "⌃" }
            if flags.contains(.option) { carbon |= optionKey; label += "⌥" }
            if flags.contains(.shift) { carbon |= shiftKey; label += "⇧" }
            if flags.contains(.command) { carbon |= cmdKey; label += "⌘" }
            label += chars.uppercased()
            self.stopRecordingShortcut()
            self.setShortcut(keyCode: Int(event.keyCode), carbonModifiers: carbon, label: label)
            return nil
        }
    }

    private func stopRecordingShortcut() {
        recordingShortcut = false
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor); self.keyMonitor = nil }
    }

    @objc private func shortcut() {
        refresh()
        guard awake != nil else { return }
        toggle()
    }

    func setLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
            loginError = nil
        } catch { loginError = error.localizedDescription }
        login = SMAppService.mainApp.status
    }

    func sleepDisplayNow() {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        task.arguments = ["displaysleepnow"]
        try? task.run()
    }

    var awakeStatsText: String {
        let live = awakeSecondsThisWeek + (awakeSince.map { Date().timeIntervalSince($0) } ?? 0)
        if live < 3600 { return "Awake \(Int(live / 60))m this week" }
        return String(format: "Awake %.1fh this week", live / 3600)
    }

    func setSound(_ enabled: Bool) {
        soundEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "soundEnabled")
    }

    var runningApps: [NSRunningApplication] {
        NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && $0.processIdentifier != ProcessInfo.processInfo.processIdentifier }
            .sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }
    }

    func watchApp(_ app: NSRunningApplication?) {
        guard let app else {
            watchedAppName = nil; watchedPID = nil
            return
        }
        start(.forever)
        if owner.ownsSleep && awake == true && powerError == nil {
            watchedAppName = app.localizedName
            watchedPID = app.processIdentifier
        }
    }

    @objc private func appTerminated(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app.processIdentifier == watchedPID else { return }
        let name = watchedAppName ?? "App"
        watchedAppName = nil; watchedPID = nil
        restore(reason: "\(name) quit")
    }

    func setDimOnLidClose(_ enabled: Bool) {
        dimOnLidClose = enabled
        UserDefaults.standard.set(enabled, forKey: "dimOnLidClose")
        if !enabled, let saved = savedBrightness {
            DisplayBrightness.set(saved); savedBrightness = nil
        }
    }

    private func lidCheck() {
        if owner.ownsSleep && Date() >= retryAfter && (recoveryPending || !owner.monitoring || thermalBlocked || lowBattery) {
            retryAfter = Date().addingTimeInterval(30)
            restore(reason: "Sleep protection")
        }
        guard dimOnLidClose, awake == true, owner.ownsSleep else { return }
        let closed = DisplayBrightness.lidClosed
        if closed, !lidWasClosed {
            savedBrightness = DisplayBrightness.get()
            DisplayBrightness.set(0) // fully black: maximum energy saving
        } else if !closed, lidWasClosed, let saved = savedBrightness {
            DisplayBrightness.set(saved)
            savedBrightness = nil
        }
        lidWasClosed = closed
    }

    private func thermalChanged() {
        thermalBlocked = Safety.tooHot(ProcessInfo.processInfo.thermalState)
        if thermalBlocked, owner.ownsSleep { restore(reason: "Mac is too warm") }
        syncIconAnimation()
    }

    func setUpSleepAccess() {
        guard !settingUp else { return }
        let alert = NSAlert()
        alert.messageText = "Allow Lidless to control sleep?"
        alert.informativeText = "macOS will ask an administrator to allow this account to turn system sleep on and off. Other programs running as you can also use those two commands. Existing rules are left unchanged."
        alert.addButton(withTitle: "Continue")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        settingUp = true
        setupMessage = nil
        Task {
            let message: String? = await Task.detached {
                do { try PermissionSetup.authorize(); return nil }
                catch { return error.localizedDescription }
            }.value
            settingUp = false
            needsSetup = !PermissionSetup.available()
            setupMessage = needsSetup ? (message ?? "Access could not be verified. Review the setup instructions.") : "Sleep access is ready."
            if !needsSetup {
                powerError = nil
                if owner.ownsSleep && (recoveryPending || !owner.monitoring) { restore() }
            }
            refresh()
        }
    }

    #if LIDLESS_UPDATES
    func setAutomaticUpdates(_ enabled: Bool) {
        guard let updater = updater?.updater else { return }
        updater.automaticallyChecksForUpdates = enabled
        updater.automaticallyDownloadsUpdates = enabled
        automaticUpdates = updater.automaticallyChecksForUpdates
    }

    func checkForUpdates() {
        guard updater?.updater.canCheckForUpdates == true else { return }
        updater?.checkForUpdates(nil)
    }
    #endif

    func setGuard(_ enabled: Bool) {
        guardEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "batteryGuard")
        batteryChanged()
    }

    private let guardMessage = "Battery guard: connect power or turn off the guard to stay awake below 20%."
    private var lowBattery: Bool { guardEnabled && Battery.blocksAwake(enabled: guardEnabled, reading: Battery.current()) }

    private func batteryChanged() {
        batteryPercent = Battery.current().map { Int($0.percent.rounded()) }
        guard !restoring, awake != false || powerError == guardMessage else { return }
        if lowBattery {
            if owner.ownsSleep { restore(reason: "Battery below 20%") }
        } else if powerError == guardMessage {
            powerError = nil
            updateIcon()
        }
    }

    private func refresh() {
        do {
            let wasUnknown = awake == nil
            awake = try Power.read()
            if wasUnknown { powerError = nil }
            if awake == false, owner.ownsSleep || session != nil { finishSession() }
            if awake == true { scheduleWarning() }
        } catch {
            awake = nil
            powerError = error.localizedDescription
        }
        updateIcon()
    }

    @objc private func resume(_ event: Notification) {
        refresh()
        thermalChanged()
        if let session {
            if session.end <= Date() { expire() }
            else if event.name == .NSSystemClockDidChange { schedule(session) }
            else { armDeadline(session.end) }
        }
        batteryChanged()
    }

    func start(_ preset: Preset) {
        refresh()
        thermalChanged()
        guard !recoveryPending, !settingUp else { return }
        let blocked = lowBattery
        guard Safety.canStart(current: awake, owned: owner.ownsSleep, hot: thermalBlocked, batteryBlocked: blocked) else {
            if blocked && owner.ownsSleep { restore(reason: "Battery below 20%") }
            else if blocked { powerError = guardMessage }
            else if awake == true && !owner.ownsSleep { powerError = "Sleep was disabled outside Lidless. Restore normal sleep before starting." }
            updateIcon()
            return
        }
        do { try owner.arm() } catch {
            powerError = "Could not start sleep protection. " + error.localizedDescription
            updateIcon()
            return
        }
        let result = Power.verify(true)
        awake = result.actual
        powerError = result.error
        let next = Session.afterStart(previous: session, requested: Session.timed(preset, at: Date()),
                                      actual: awake, failed: result.error != nil)
        if awake == false { finishSession() }
        else if next != session { schedule(next) }
        if result.error != nil { needsSetup = !PermissionSetup.available() || awake == false }
        else { needsSetup = false; setupMessage = nil }
        updateIcon()
        if let powerError { notify("Could not verify awake mode", powerError) }
        batteryChanged()
    }

    private func finishSession() {
        recoveryPending = false
        retryAfter = .distantPast
        schedule(nil)
        watchedAppName = nil
        watchedPID = nil
        if let saved = savedBrightness { DisplayBrightness.set(saved) }
        savedBrightness = nil
        lidWasClosed = false
        do { try owner.clear() } catch { powerError = "Could not clear the sleep recovery marker." }
    }

    private func restore(reason: String? = nil) {
        guard !restoring else { return }
        restoring = true
        defer { restoring = false }
        let previousError = powerError
        let result = Power.verify(false)
        awake = result.actual
        powerError = result.error
        if awake == false {
            finishSession()
            if let reason { notify(reason, "Normal sleep restored.") }
        } else {
            recoveryPending = owner.ownsSleep
            retryAfter = Date().addingTimeInterval(30)
            needsSetup = !PermissionSetup.available()
            if let powerError, previousError != powerError {
                notify("Could not restore normal sleep", powerError)
            }
        }
        updateIcon()
    }

    private func schedule(_ next: Session?) {
        alarm?.invalidate()
        alarm = nil
        if let warningID {
            notices.removePendingNotificationRequests(withIdentifiers: [warningID])
            notices.removeDeliveredNotifications(withIdentifiers: [warningID])
            self.warningID = nil
        }
        session = next
        guard let next else { return }
        armDeadline(next.end)
        scheduleWarning()
    }

    private func armDeadline(_ date: Date) {
        alarm?.invalidate()
        let timer = Timer(fireAt: date, interval: 0, target: self, selector: #selector(expire), userInfo: nil, repeats: false)
        RunLoop.main.add(timer, forMode: .common)
        alarm = timer
    }

    @objc private func expire() {
        guard let session else { return }
        guard session.end <= Date() else { armDeadline(session.end); return }
        restore()
        if awake != false { armDeadline(Date().addingTimeInterval(60)) }
    }

    private var alertsAllowed = false

    private func setUpNotifications() {
        notices.delegate = self
        let action = UNNotificationAction(identifier: "extend", title: "+1 hour", options: [])
        notices.setNotificationCategories([UNNotificationCategory(identifier: "timer", actions: [action],
                                                                intentIdentifiers: [], options: [])])
        notices.removeAllPendingNotificationRequests()
        notices.removeAllDeliveredNotifications()
        notices.requestAuthorization(options: [.alert]) { granted, error in
            DispatchQueue.main.async {
                self.alertsAllowed = granted
                self.notificationsDenied = !granted
                if granted { self.scheduleWarning() }
            }
        }
        notices.getNotificationSettings { settings in
            DispatchQueue.main.async {
                if settings.authorizationStatus == .denied {
                    self.notificationsDenied = true
                }
            }
        }
    }

    private func scheduleWarning() {
        guard alertsAllowed, awake == true, warningID == nil, let session, session.end > Date() else { return }
        let id = UUID().uuidString
        warningID = id
        let delay = session.warning.timeIntervalSinceNow
        let trigger = delay > 0 ? UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false) : nil
        notify("Sleep timer ending soon", "Normal sleep resumes at \(session.end.formatted(date: .omitted, time: .shortened)).",
               id: id, trigger: trigger, category: "timer")
    }

    private func notify(_ title: String, _ body: String, id: String = UUID().uuidString,
                        trigger: UNNotificationTrigger? = nil, category: String = "") {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.categoryIdentifier = category
        notices.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger)) { error in
            if let error { DispatchQueue.main.async { self.noticeError = error.localizedDescription } }
        }
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                           withCompletionHandler complete: @escaping (UNNotificationPresentationOptions) -> Void) {
        complete([.banner, .list])
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                           withCompletionHandler complete: @escaping () -> Void) {
        let id = response.notification.request.identifier
        let extend = response.actionIdentifier == "extend"
        DispatchQueue.main.async {
            defer { complete() }
            guard extend, self.warningID == id else { return }
            self.refresh()
            self.batteryChanged()
            guard self.awake == true, !self.lowBattery, !self.thermalBlocked, let next = self.session?.extended(at: Date()) else { return }
            self.schedule(next)
            self.updateIcon()
        }
    }

    @objc func quit() { NSApp.terminate(nil) }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard owner.ownsSleep else { return .terminateNow }
        restore()
        guard awake == false else {
            let alert = NSAlert()
            alert.messageText = "Lidless couldn’t confirm normal sleep."
            alert.informativeText = powerError ?? "Check pmset and try quitting again."
            alert.addButton(withTitle: "Keep Running")
            alert.runModal()
            return .terminateCancel
        }
        return .terminateNow
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let thermalObserver { NotificationCenter.default.removeObserver(thermalObserver) }
        iconTimer?.invalidate()
        iconTimer = nil
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let handler { RemoveEventHandler(handler) }
        if let powerSource { CFRunLoopSourceInvalidate(powerSource) }
    }
}

@MainActor
struct Panel: View {
    @ObservedObject var model: AppDelegate
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion || model.isDragging)) { tick in
            let now = tick.date
            let fraction = model.isDragging ? model.dragFraction : model.countdownFraction(at: now)
            let currentStop = model.isDragging ? model.dragStop : model.currentSliderStop(at: now)

            VStack(alignment: .leading, spacing: 8) {
                // Header (Cup 54pt, 15pt semibold title, 12.5pt subtitle, trailing toggle)
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Keep awake")
                            .font(.system(size: 15, weight: .semibold))
                        if let session = model.session, model.awake == true, session.end > now {
                            let left = Int(ceil(session.remaining(at: now)))
                            Text(String(format: "%d:%02d:%02d left", left / 3600, left / 60 % 60, left % 60))
                                .font(.system(size: 12.5))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        } else {
                            Text(model.summary)
                                .font(.system(size: 12.5))
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer(minLength: 0)

                    Toggle("Keep awake", isOn: Binding(
                        get: { model.awake == true },
                        set: { _ in model.toggle() }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch).controlSize(.mini)
                    .tint(Color(nsColor: .controlAccentColor))
                    .help("Keep your Mac awake even with the lid closed")
                }

                Divider()
                    .overlay(Color.primary.opacity(0.08))

                if model.needsSetup {
                    VStack(alignment: .leading, spacing: 5) {
                        Label("Sleep access required", systemImage: "lock.shield")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Allow this account to control sleep on this Mac.")
                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        Button(model.settingUp ? "Waiting for approval…" : "Set Up Sleep Access…", action: model.setUpSleepAccess)
                            .controlSize(.small).disabled(model.settingUp)
                    }
                }
                if model.thermalBlocked {
                    Label("Mac too warm. Let it cool before starting a session.", systemImage: "thermometer.high")
                        .font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                }
                if let message = model.powerError ?? model.setupMessage {
                    Text(message).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }

                // Time Slider section
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        let title: String = {
                            if model.isDragging {
                                return model.dragStop.liveTitle
                            } else if model.awake == true {
                                if let session = model.session, session.end > now {
                                    return SliderStop.from(preset: session.preset).liveTitle
                                }
                                return "Awake indefinitely"
                            } else {
                                return "Stay awake for"
                            }
                        }()
                        Text(title)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(model.awake == true || model.isDragging ? Color(nsColor: .controlAccentColor) : Color.secondary)

                        Spacer()
                    }

                    TimeSliderView(
                        fraction: fraction,
                        currentStop: currentStop,
                        isDragging: model.isDragging,
                        awake: model.awake == true,
                        bouncedAt: model.bouncedAt,
                        reduceMotion: reduceMotion,
                        onDragChanged: { rawF in model.sliderDragChanged(to: rawF) },
                        onDragEnded: { model.sliderDragEnded() },
                        onSelectStop: { stop in
                            withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.7)) {
                                model.selectStop(stop)
                            }
                        },
                        onStep: { forward in
                            withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.7)) {
                                model.stepSlider(forward: forward)
                            }
                        }
                    )
                }

                Divider()
                    .overlay(Color.primary.opacity(0.08))

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { model.settingsExpanded.toggle() }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "gearshape").font(.system(size: 11))
                        Text("Settings").font(.system(size: 12, weight: .medium))
                        Spacer()
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .semibold))
                            .rotationEffect(.degrees(model.settingsExpanded ? 180 : 0))
                    }
                    .foregroundStyle(.secondary)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Show or hide Lidless settings")

                if model.settingsExpanded {
                // Settings rows
                VStack(spacing: 8) {
                    HStack(spacing: 10) {
                            Image(systemName: "battery.25")
                                .font(.system(size: 14))
                                .frame(width: 20)
                                .foregroundStyle(.secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Battery guard").font(.system(size: 13.5)).help("Restores normal sleep if battery drops below 20% while unplugged")
                                Text(model.batteryPercent.map { "\($0)% · guard at 20%" } ?? "Below 20% unplugged")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Toggle("Battery guard", isOn: Binding(
                                get: { model.guardEnabled },
                                set: { model.setGuard($0) }
                            ))
                            .labelsHidden().toggleStyle(.switch).controlSize(.small).tint(Color(nsColor: .controlAccentColor))
                    }

                    HStack(spacing: 10) {
                            Image(systemName: "power")
                                .font(.system(size: 14))
                                .frame(width: 20)
                                .foregroundStyle(.secondary)
                            Text("Launch at login").font(.system(size: 13.5)).help("Start Lidless automatically when you log in")
                            Spacer()
                            Toggle("Launch at login", isOn: Binding(
                                get: { model.login == .enabled },
                                set: { model.setLogin($0) }
                            ))
                            .labelsHidden().toggleStyle(.switch).controlSize(.small).tint(Color(nsColor: .controlAccentColor))
                    }
                }

                VStack(spacing: 8) {
                    HStack(spacing: 10) {
                        Image(systemName: "speaker.wave.2")
                            .font(.system(size: 13)).frame(width: 20).foregroundStyle(.secondary)
                        Text("Toggle sound").font(.system(size: 13.5)).help("Play a soft chime when awake mode toggles")
                        Spacer()
                        Toggle("Toggle sound", isOn: Binding(
                            get: { model.soundEnabled }, set: { model.setSound($0) }))
                            .labelsHidden().toggleStyle(.switch).controlSize(.small)
                            .tint(Color(nsColor: .controlAccentColor))
                    }
                    HStack(spacing: 10) {
                        Image(systemName: "keyboard")
                            .font(.system(size: 13)).frame(width: 20).foregroundStyle(.secondary)
                        Text("Shortcut").font(.system(size: 13.5))
                            .help("Keyboard shortcut that toggles awake mode from anywhere")
                        Spacer()
                        Button(model.recordingShortcut ? "Press keys…" : model.shortcutLabel) {
                            model.startRecordingShortcut()
                        }
                        .buttonStyle(.bordered).controlSize(.small)
                        .help(model.recordingShortcut
                              ? "Press any key combination, or Escape to cancel"
                              : "Click, then press any key combination to set your shortcut")
                    }
                    HStack(spacing: 10) {
                        Image(systemName: "app.badge")
                            .font(.system(size: 13)).frame(width: 20).foregroundStyle(.secondary)
                        Text(model.watchedAppName.map { "Watching \($0)" } ?? "Watch an app")
                            .font(.system(size: 13.5)).lineLimit(1)
                        Spacer()
                        Menu {
                            ForEach(model.runningApps, id: \.processIdentifier) { app in
                                Button(app.localizedName ?? "App") { model.watchApp(app) }
                            }
                            if model.watchedAppName != nil {
                                Divider()
                                Button("Stop watching") { model.watchApp(nil) }
                            }
                        } label: {
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                        }
                        .menuStyle(.borderlessButton).fixedSize()
                    }
                }

                if model.login == .requiresApproval {
                    Button("Approve in Login Items…") { SMAppService.openSystemSettingsLoginItems() }
                        .font(.system(size: 11.5))
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                }

                Button { model.sleepDisplayNow() } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "moon.zzz")
                            .font(.system(size: 13)).frame(width: 20)
                            .foregroundStyle(.secondary)
                        Text("Sleep display now").font(.system(size: 13.5)).help("Turn the screen off now while the Mac stays awake")
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                HStack(spacing: 10) {
                    Image(systemName: "sun.min")
                        .font(.system(size: 13)).frame(width: 20).foregroundStyle(.secondary)
                    Text("Dim on lid close").font(.system(size: 13.5))
                        .help("When you close the lid in awake mode, brightness drops to minimum and restores when you open it")
                    Spacer()
                    Toggle("Dim on lid close", isOn: Binding(
                        get: { model.dimOnLidClose }, set: { model.setDimOnLidClose($0) }))
                        .labelsHidden().toggleStyle(.switch).controlSize(.small)
                        .tint(Color(nsColor: .controlAccentColor))
                }

                // Notifications off - quiet line (Bug 3 fix)
                if model.notificationsDenied {
                    HStack(spacing: 6) {
                        Image(systemName: "bell.slash")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                        Text("Notifications off")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Settings…") {
                            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.notifications") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                        .font(.system(size: 11.5))
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                    }
                    .padding(.top, 1)
                }

                #if LIDLESS_UPDATES
                Toggle("Automatic updates", isOn: Binding(
                    get: { model.automaticUpdates }, set: { model.setAutomaticUpdates($0) }))
                    .toggleStyle(.switch).controlSize(.small)
                    .help("Check for signed Lidless updates and download them automatically.")
                Button("Check for Updates…", action: model.checkForUpdates).controlSize(.small)
                #else
                Link("View releases", destination: URL(string: "https://github.com/Anuj-er/Lidless/releases")!)
                    .font(.caption)
                #endif

                    Text(model.awakeStatsText)
                        .font(.system(size: 11)).foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Divider()
                    .overlay(Color.primary.opacity(0.08))

                // Footer
                HStack {
                    Text(model.shortcutLabel)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Quit Lidless", action: model.quit).help("Quit and restore normal sleep")
                        .keyboardShortcut("q")
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                }
                .font(.system(size: 11.5))
            }
            .padding(12)
            .frame(width: 260)
            .fixedSize(horizontal: false, vertical: true)
            .background(GeometryReader { geometry in
                Color.clear.onChange(of: geometry.size) { size in model.fitPanel(size) }
            })
        }
    }
}

extension View {
    @ViewBuilder
    func disableFocusRing() -> some View {
        if #available(macOS 14.0, *) {
            self.focusEffectDisabled()
        } else {
            self
        }
    }
}

struct TimeSliderView: View {
    let fraction: Double
    let currentStop: SliderStop
    let isDragging: Bool
    let awake: Bool
    let bouncedAt: Date
    let reduceMotion: Bool
    let onDragChanged: (Double) -> Void
    let onDragEnded: () -> Void
    let onSelectStop: (SliderStop) -> Void
    let onStep: (Bool) -> Void

    var body: some View {
        VStack(spacing: 4) {
            Slider(
                value: Binding(
                    get: { fraction * 6.0 },
                    set: { onDragChanged($0 / 6.0) }
                ),
                in: 0...6,
                step: 1
            ) { editing in
                if !editing { onDragEnded() }
            }
            .tint(Color(nsColor: .controlAccentColor))
            .padding(.horizontal, 2)
            .accessibilityLabel("Sleep timer")
            .accessibilityValue(currentStop.spokenText)
            .help("Drag to choose how long the Mac stays awake")

            HStack {
                ForEach(SliderStop.allCases) { stop in
                    Button { onSelectStop(stop) } label: {
                        Text(stop.label)
                            .font(.system(size: 10.5, weight: stop == currentStop ? .semibold : .regular))
                            .foregroundStyle(stop == currentStop ? Color(nsColor: .controlAccentColor) : Color.secondary)
                            .frame(maxWidth: .infinity,
                                   alignment: stop == SliderStop.allCases.first ? .leading
                                            : stop == SliderStop.allCases.last ? .trailing : .center)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

}

struct SliderCupThumb: View {
    let stopIndex: Int
    let isOff: Bool
    let bouncedAt: Date
    let reduceMotion: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion)) { tick in
            let elapsed = tick.date.timeIntervalSince(bouncedAt)
            let bounce = !reduceMotion && elapsed >= 0 && elapsed < 0.36 ? -2.5 * sin(elapsed * 18) * exp(-elapsed * 6) : 0

            Canvas { context, sz in
                drawThumb(in: &context, size: sz, time: reduceMotion ? 0.5 : tick.date.timeIntervalSinceReferenceDate)
            }
            .frame(width: 28, height: 28)
            .offset(y: bounce)
        }
    }

    private func drawThumb(in context: inout GraphicsContext, size: CGSize, time: Double) {
        let ink: Color = isOff ? .secondary : Color(nsColor: .controlAccentColor)
        let scale = size.width / 40.0
        context.scaleBy(x: scale, y: scale)
        let stroke = StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)

        // Saucer
        var saucer = Path()
        saucer.move(to: CGPoint(x: 7, y: 34))
        saucer.addQuadCurve(to: CGPoint(x: 31, y: 34), control: CGPoint(x: 19, y: 35.5))
        context.stroke(saucer, with: .color(ink), style: stroke)

        // Mug body
        var mug = Path()
        mug.move(to: CGPoint(x: 9, y: 16))
        mug.addLine(to: CGPoint(x: 29, y: 16))
        mug.addCurve(to: CGPoint(x: 23, y: 31), control1: CGPoint(x: 29, y: 27), control2: CGPoint(x: 27, y: 31))
        mug.addLine(to: CGPoint(x: 15, y: 31))
        mug.addCurve(to: CGPoint(x: 9, y: 16), control1: CGPoint(x: 11, y: 31), control2: CGPoint(x: 9, y: 27))
        mug.closeSubpath()
        context.fill(mug, with: .color(ink.opacity(isOff ? 0.08 : 0.16)))
        context.stroke(mug, with: .color(ink), style: stroke)

        // Handle
        var handle = Path()
        handle.move(to: CGPoint(x: 29, y: 19))
        handle.addCurve(to: CGPoint(x: 28, y: 27), control1: CGPoint(x: 36, y: 17), control2: CGPoint(x: 36, y: 27))
        context.stroke(handle, with: .color(ink), style: stroke)

        // Eyes
        let open = !isOff
        for x in [15.0, 23.0] {
            var eye = Path()
            if open {
                eye.move(to: CGPoint(x: x - 2, y: 23))
                eye.addQuadCurve(to: CGPoint(x: x + 2, y: 23), control: CGPoint(x: x, y: 25))
            } else {
                eye.move(to: CGPoint(x: x - 2, y: 23))
                eye.addQuadCurve(to: CGPoint(x: x + 2, y: 23), control: CGPoint(x: x, y: 21.5))
            }
            context.stroke(eye, with: .color(isOff ? .secondary : .primary.opacity(0.85)), style: stroke)
        }

        // Steam or Zzz
        if isOff {
            let drift = sin(time * 2)
            let z = Text("Zzz").font(.system(size: 8, weight: .semibold)).foregroundColor(.secondary)
            context.draw(z, at: CGPoint(x: 24 + drift, y: 9 - 1.5 * drift))
        } else {
            let curlCount = stopIndex <= 2 ? 1 : (stopIndex <= 4 ? 2 : 3)
            let steamIntensity = CGFloat(stopIndex) / 6.0
            let startXs: [CGFloat] = curlCount == 1 ? [19.0] : (curlCount == 2 ? [16.0, 22.0] : [14.0, 19.0, 24.0])

            for (i, x) in startXs.enumerated() {
                let phase = (time / 2.0 + Double(i) * 0.35).truncatingRemainder(dividingBy: 1.0)
                let curlY = 14.5 - phase * (7.0 + 4.0 * steamIntensity)
                let alpha = sin(phase * .pi) * (0.4 + 0.6 * steamIntensity)
                let wave = sin(phase * 6.28) * 1.5

                var curl = Path()
                curl.move(to: CGPoint(x: x + wave, y: curlY))
                curl.addCurve(
                    to: CGPoint(x: x + wave, y: curlY - 5.5),
                    control1: CGPoint(x: x + wave + 2.5, y: curlY - 2),
                    control2: CGPoint(x: x + wave - 2.5, y: curlY - 3.5)
                )
                context.stroke(curl, with: .color(ink.opacity(alpha)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
            }
        }
    }
}

struct CupView: View {
    let awake: Bool
    let drowsiness: Double
    let bouncedAt: Date
    let size: CGFloat

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tick in
            let elapsed = tick.date.timeIntervalSince(bouncedAt)
            let bounce = elapsed >= 0 && elapsed < 0.36 ? -2.5 * sin(elapsed * 18) * exp(-elapsed * 6) : 0
            Canvas { context, sz in
                drawCup(in: &context, size: sz, time: tick.date.timeIntervalSinceReferenceDate)
            }
            .frame(width: size, height: size)
            .offset(y: bounce)
        }
    }

    private func drawCup(in context: inout GraphicsContext, size: CGSize, time: Double) {
        let ink: Color = awake ? Color(nsColor: .controlAccentColor) : .secondary
        let scale = size.width / 52.0
        context.scaleBy(x: scale, y: scale)
        let stroke = StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)

        var mug = Path()
        mug.move(to: CGPoint(x: 11, y: 21))
        mug.addLine(to: CGPoint(x: 36, y: 21))
        mug.addCurve(to: CGPoint(x: 28, y: 39), control1: CGPoint(x: 36, y: 34), control2: CGPoint(x: 34, y: 39))
        mug.addLine(to: CGPoint(x: 19, y: 39))
        mug.addCurve(to: CGPoint(x: 11, y: 21), control1: CGPoint(x: 13, y: 39), control2: CGPoint(x: 11, y: 34))
        mug.closeSubpath()
        context.fill(mug, with: .color(ink.opacity(0.10)))

        mug.move(to: CGPoint(x: 36, y: 24))
        mug.addCurve(to: CGPoint(x: 35, y: 34), control1: CGPoint(x: 46, y: 21), control2: CGPoint(x: 46, y: 34))

        mug.move(to: CGPoint(x: 10, y: 42.5))
        mug.addQuadCurve(to: CGPoint(x: 38, y: 42.5), control: CGPoint(x: 24, y: 44))
        context.stroke(mug, with: .color(ink), style: stroke)

        let open = awake ? max(0, 1 - drowsiness) : 0
        for x in [19.5, 27.5] {
            var lid = Path()
            lid.move(to: CGPoint(x: x - 1.7 * (1 - open), y: 29 - open))
            lid.addQuadCurve(to: CGPoint(x: x + 1.7 * (1 - open), y: 29 + open), control: CGPoint(x: x, y: 31 - 2 * open))
            context.stroke(lid, with: .color(.primary.opacity(0.75)), style: stroke)
        }

        if awake {
            for i in 0..<3 {
                let phase = (time / 2.3 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                let x = 17 + 6.5 * Double(i) + sin(phase * 6.28)
                let y = 19 - phase * 7
                var curl = Path()
                curl.move(to: CGPoint(x: x, y: y))
                curl.addCurve(to: CGPoint(x: x, y: y - 8), control1: CGPoint(x: x + 4, y: y - 3), control2: CGPoint(x: x - 4, y: y - 5))
                context.stroke(curl, with: .color(ink.opacity(sin(phase * .pi))), style: StrokeStyle(lineWidth: 1.55, lineCap: .round))
            }
        } else {
            let drift = sin(time * 2)
            let z = Text("Zzz").font(.system(size: 10, weight: .medium)).foregroundColor(.secondary)
            context.draw(z, at: CGPoint(x: 29 + drift, y: 12 - 2 * drift))
        }
    }
}

if CommandLine.arguments.dropFirst().first == "--sleep-watchdog" { exit(SleepOwner().watch()) }
if CommandLine.arguments.contains("--self-test") { exit(selfTest()) }
MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let delegate = AppDelegate()
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
}
