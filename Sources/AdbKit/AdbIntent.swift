import Foundation
internal import WrapperSupport

/// An Android intent, rendered as the `<INTENT>` arguments of `am` commands.
///
/// Arguments are rendered in a fixed order: action, data, MIME type, identifier, categories,
/// flags, component, package, then extras in the order given. Every part is an option, so `am`
/// never reads a trailing `<URI>`, `<PACKAGE>`, or `<COMPONENT>` argument and never fills in
/// `android.intent.action.MAIN` or `android.intent.category.LAUNCHER` on its own; use
/// ``launcher(package:)`` for an app's launcher activity.
///
/// `--selector` (which starts a second, selector intent) is not modelled.
///
/// ```swift
/// let intent = AdbIntent(
///     component: "com.example.app/.MainActivity",
///     flags: [.clearTop],
///     extras: [.string("mode", "test"), .bool("debug", true)]
/// )
/// ```
public struct AdbIntent: Sendable, Equatable, Hashable {
    /// The `package/.Activity` component name (`-n`).
    public var component: String?
    /// The intent action, e.g. `android.intent.action.VIEW` (`-a`).
    public var action: String?
    /// The data URI (`-d`).
    public var data: String?
    /// The MIME type (`-t`).
    public var mimeType: String?
    /// The intent identifier (`-i`).
    public var identifier: String?
    /// Intent categories, one `-c` each.
    public var categories: [String]
    /// Intent flags, in the order given.
    public var flags: [AdbIntentFlag]
    /// Intent extras, in the order given. Android uses the last value supplied for a repeated key.
    public var extras: [AdbIntentExtra]
    /// The package the intent is limited to (`-p`). `am` accepts `-p` from Android 5.1 (API level
    /// 22).
    public var package: String?

    /// Creates an intent. Every part is optional; an intent with no parts renders no arguments.
    ///
    /// - Parameters:
    ///   - component: The `package/.Activity` component name (`-n`).
    ///   - action: The intent action (`-a`).
    ///   - data: The data URI (`-d`).
    ///   - mimeType: The MIME type (`-t`).
    ///   - identifier: The intent identifier (`-i`).
    ///   - categories: Intent categories, one `-c` each.
    ///   - flags: Intent flags, in the order given.
    ///   - extras: Intent extras, in the order given.
    ///   - package: The package the intent is limited to (`-p`).
    public init(
        component: String? = nil,
        action: String? = nil,
        data: String? = nil,
        mimeType: String? = nil,
        identifier: String? = nil,
        categories: [String] = [],
        flags: [AdbIntentFlag] = [],
        extras: [AdbIntentExtra] = [],
        package: String? = nil
    ) {
        self.component = component
        self.action = action
        self.data = data
        self.mimeType = mimeType
        self.identifier = identifier
        self.categories = categories
        self.flags = flags
        self.extras = extras
        self.package = package
    }

    /// An `android.intent.action.VIEW` intent for a URL or deep link.
    ///
    /// Validate the scheme against the set your application accepts before opening an untrusted URL.
    public static func view(url: String) -> Self {
        Self(action: "android.intent.action.VIEW", data: url)
    }

    /// The intent of a package's launcher activity: `android.intent.action.MAIN` with
    /// `android.intent.category.LAUNCHER`, limited to `package`.
    ///
    /// ```swift
    /// let launch = adb.amStartActivity(.launcher(package: "com.example.app"))
    /// ```
    public static func launcher(package: String) -> Self {
        Self(action: "android.intent.action.MAIN", categories: ["android.intent.category.LAUNCHER"], package: package)
    }

    /// The arguments this intent renders, before any shell quoting.
    public var arguments: [String] {
        var args = ArgumentList()
        args.option("-a", action)
        args.option("-d", data)
        args.option("-t", mimeType)
        args.option("-i", identifier)
        args.repeated("-c", categories)
        args.append(contentsOf: flags.flatMap(\.arguments))
        args.option("-n", component)
        args.option("-p", package)
        args.append(contentsOf: extras.flatMap(\.arguments))
        return args.arguments
    }
}

/// An intent flag accepted in the `<INTENT>` arguments of `am` commands.
public struct AdbIntentFlag: Sendable, Equatable, Hashable {
    /// The arguments this flag renders.
    public let arguments: [String]

    /// Creates a flag the factories below do not model, e.g. `AdbIntentFlag("--receiver-foreground")`.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `-f <flags>`: the raw `Intent` flag bits.
    public static func raw(_ flags: Int) -> Self { Self("-f", String(flags)) }

    /// `--activity-brought-to-front`.
    public static let broughtToFront = Self("--activity-brought-to-front")
    /// `--activity-clear-top`: finish the activities above the target in its task.
    public static let clearTop = Self("--activity-clear-top")
    /// `--activity-clear-task`: clear the task before starting the activity.
    public static let clearTask = Self("--activity-clear-task")
    /// `--activity-clear-when-task-reset`.
    public static let clearWhenTaskReset = Self("--activity-clear-when-task-reset")
    /// `--activity-exclude-from-recents`.
    public static let excludeFromRecents = Self("--activity-exclude-from-recents")
    /// `--activity-launched-from-history`.
    public static let launchedFromHistory = Self("--activity-launched-from-history")
    /// `--activity-multiple-task`.
    public static let multipleTask = Self("--activity-multiple-task")
    /// `--activity-no-animation`.
    public static let noAnimation = Self("--activity-no-animation")
    /// `--activity-no-history`.
    public static let noHistory = Self("--activity-no-history")
    /// `--activity-no-user-action`.
    public static let noUserAction = Self("--activity-no-user-action")
    /// `--activity-previous-is-top`.
    public static let previousIsTop = Self("--activity-previous-is-top")
    /// `--activity-reorder-to-front`.
    public static let reorderToFront = Self("--activity-reorder-to-front")
    /// `--activity-reset-task-if-needed`.
    public static let resetTaskIfNeeded = Self("--activity-reset-task-if-needed")
    /// `--activity-single-top`.
    public static let singleTop = Self("--activity-single-top")
    /// `--activity-task-on-home`.
    public static let taskOnHome = Self("--activity-task-on-home")
    /// `--activity-match-external`.
    public static let matchExternal = Self("--activity-match-external")
    /// `--grant-read-uri-permission`.
    public static let grantReadURIPermission = Self("--grant-read-uri-permission")
    /// `--grant-write-uri-permission`.
    public static let grantWriteURIPermission = Self("--grant-write-uri-permission")
    /// `--grant-persistable-uri-permission`.
    public static let grantPersistableURIPermission = Self("--grant-persistable-uri-permission")
    /// `--grant-prefix-uri-permission`.
    public static let grantPrefixURIPermission = Self("--grant-prefix-uri-permission")
    /// `--include-stopped-packages`.
    public static let includeStoppedPackages = Self("--include-stopped-packages")
    /// `--exclude-stopped-packages`.
    public static let excludeStoppedPackages = Self("--exclude-stopped-packages")
    /// `--debug-log-resolution`: log how the intent is resolved.
    public static let debugLogResolution = Self("--debug-log-resolution")
    /// `--receiver-registered-only`: deliver a broadcast only to registered receivers.
    public static let receiverRegisteredOnly = Self("--receiver-registered-only")
    /// `--receiver-replace-pending`: replace a pending broadcast of the same intent.
    public static let receiverReplacePending = Self("--receiver-replace-pending")
    /// `--receiver-foreground`: deliver a broadcast at foreground priority.
    public static let receiverForeground = Self("--receiver-foreground")
    /// `--receiver-no-abort`: receivers cannot abort an ordered broadcast.
    public static let receiverNoAbort = Self("--receiver-no-abort")
    /// `--receiver-include-background`: also deliver to receivers in the background.
    public static let receiverIncludeBackground = Self("--receiver-include-background")
}

/// A typed extra in an ``AdbIntent``.
///
/// Array (`…Array`) and list (`…List`) extras join their values with commas, which `am` splits
/// again. `float` and `double` values render without an exponent, and non-finite ones as Java
/// spells them (`NaN`, `Infinity`, `-Infinity`).
///
/// String arrays and lists (``stringArray(_:_:)``, ``stringList(_:_:)``) escape a comma inside a
/// value as `\,`, so `am` does not split there, but `am` never removes the backslash: the receiver
/// sees `\,` where the value had `,`. `am` also cannot carry every list: an element ending in `\`
/// merges with the next one, trailing empty elements are dropped, and an empty list arrives as one
/// empty string. When values must arrive unchanged, send one ``string(_:_:)`` extra per element,
/// or one ``string(_:_:)`` holding the list encoded as JSON, and decode it in the receiver.
public enum AdbIntentExtra: Sendable, Equatable, Hashable {
    /// `--es <key> <value>`.
    case string(String, String)
    /// `--esn <key>`: a `null` string extra.
    case null(String)
    /// `--ez <key> true|false`.
    case bool(String, Bool)
    /// `--ei <key> <value>`.
    case int(String, Int)
    /// `--el <key> <value>`.
    case long(String, Int64)
    /// `--ef <key> <value>`, rendered without an exponent.
    case float(String, Double)
    /// `--ed <key> <value>`, rendered without an exponent. Older Android releases reject it.
    case double(String, Double)
    /// `--eu <key> <uri>`.
    case uri(String, String)
    /// `--ecn <key> <package/.Class>`: a `ComponentName` extra.
    case componentName(String, String)
    /// `--eia <key> <value>[,<value>...]`: an `int[]` extra.
    case intArray(String, [Int])
    /// `--eial <key> <value>[,<value>...]`: a `List<Integer>` extra.
    case intList(String, [Int])
    /// `--ela <key> <value>[,<value>...]`: a `long[]` extra.
    case longArray(String, [Int64])
    /// `--elal <key> <value>[,<value>...]`: a `List<Long>` extra.
    case longList(String, [Int64])
    /// `--efa <key> <value>[,<value>...]`: a `float[]` extra, rendered without exponents.
    case floatArray(String, [Double])
    /// `--efal <key> <value>[,<value>...]`: a `List<Float>` extra, rendered without exponents.
    case floatList(String, [Double])
    /// `--eda <key> <value>[,<value>...]`: a `double[]` extra, rendered without exponents.
    case doubleArray(String, [Double])
    /// `--edal <key> <value>[,<value>...]`: a `List<Double>` extra, rendered without exponents.
    case doubleList(String, [Double])
    /// `--esa <key> <value>[,<value>...]`: a `String[]` extra. A comma inside a value is escaped as
    /// `\,` and reaches the receiver with the backslash; see ``AdbIntentExtra`` for what `am` cannot
    /// carry.
    case stringArray(String, [String])
    /// `--esal <key> <value>[,<value>...]`: a `List<String>` extra. A comma inside a value is
    /// escaped as `\,` and reaches the receiver with the backslash; see ``AdbIntentExtra`` for what
    /// `am` cannot carry.
    case stringList(String, [String])

    /// The arguments this extra renders, before any shell quoting.
    public var arguments: [String] {
        switch self {
        case .string(let key, let value): ["--es", key, value]
        case .null(let key): ["--esn", key]
        case .bool(let key, let value): ["--ez", key, value ? "true" : "false"]
        case .int(let key, let value): ["--ei", key, String(value)]
        case .long(let key, let value): ["--el", key, String(value)]
        case .float(let key, let value): ["--ef", key, Self.number(value)]
        case .double(let key, let value): ["--ed", key, Self.number(value)]
        case .uri(let key, let value): ["--eu", key, value]
        case .componentName(let key, let value): ["--ecn", key, value]
        case .intArray(let key, let values): ["--eia", key, Self.join(values.map(String.init))]
        case .intList(let key, let values): ["--eial", key, Self.join(values.map(String.init))]
        case .longArray(let key, let values): ["--ela", key, Self.join(values.map(String.init))]
        case .longList(let key, let values): ["--elal", key, Self.join(values.map(String.init))]
        case .floatArray(let key, let values): ["--efa", key, Self.join(values.map(Self.number))]
        case .floatList(let key, let values): ["--efal", key, Self.join(values.map(Self.number))]
        case .doubleArray(let key, let values): ["--eda", key, Self.join(values.map(Self.number))]
        case .doubleList(let key, let values): ["--edal", key, Self.join(values.map(Self.number))]
        case .stringArray(let key, let values): ["--esa", key, Self.join(values.map(Self.escapeComma))]
        case .stringList(let key, let values): ["--esal", key, Self.join(values.map(Self.escapeComma))]
        }
    }

    private static func join(_ values: [String]) -> String {
        values.joined(separator: ",")
    }

    /// A number as Java's `Float.valueOf` and `Double.valueOf` read it: without an exponent, and
    /// `NaN`, `Infinity`, or `-Infinity` when it is not finite.
    private static func number(_ value: Double) -> String {
        if value.isNaN {
            return "NaN"
        }
        if value.isInfinite {
            return value < 0 ? "-Infinity" : "Infinity"
        }
        return fixedNotation(value)
    }

    private static func escapeComma(_ value: String) -> String {
        value.replacingOccurrences(of: ",", with: "\\,")
    }
}
