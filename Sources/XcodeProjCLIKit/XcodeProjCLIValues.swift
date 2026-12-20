/// A build setting value for ``XcodeProjCLI/settingSet(_:value:target:config:)``.
public enum XcodeProjSettingValue: Sendable, Equatable, Hashable {
    /// One string, written with `setting set`. `xcodeproj` rejects it for a multi-valued setting.
    case string(String)
    /// A list, written with `setting set-multi`, one argument per value. Only the multi-valued
    /// settings `xcodeproj` lists accept it (`ARCHS`, `OTHER_LDFLAGS`, `HEADER_SEARCH_PATHS`, and the
    /// like).
    case list([String])
}

/// The version requirement of ``XcodeProjCLI/packageAdd(_:requirement:link:)``.
public enum XcodeProjPackageRequirement: Sendable, Equatable, Hashable {
    /// `--from <version>`: up to the next major version.
    case from(String)
    /// `--up-to-next-minor <version>`: up to the next minor version.
    case upToNextMinor(String)
    /// `--exact <version>`.
    case exact(String)
    /// `--range-min <min> --range-max <max>`: `min` inclusive, `max` exclusive.
    case range(min: String, max: String)
    /// `--branch <branch>`: track a branch.
    case branch(String)
    /// `--revision <revision>`: pin a source-control revision.
    case revision(String)

    /// The arguments this requirement renders.
    public var arguments: [String] {
        switch self {
        case .from(let version): ["--from=\(version)"]
        case .upToNextMinor(let version): ["--up-to-next-minor=\(version)"]
        case .exact(let version): ["--exact=\(version)"]
        case .range(let min, let max): ["--range-min=\(min)", "--range-max=\(max)"]
        case .branch(let branch): ["--branch=\(branch)"]
        case .revision(let revision): ["--revision=\(revision)"]
        }
    }
}

/// A product that ``XcodeProjCLI/packageAdd(_:requirement:link:)`` or
/// ``XcodeProjCLI/packageAddLocal(_:link:)`` links into a target in the same step. `xcodeproj`
/// takes the two flags together or not at all.
public struct XcodeProjProductLink: Sendable, Equatable, Hashable {
    /// The product name (`--product`).
    public var product: String
    /// The target to link it into (`--target`).
    public var target: String

    /// Creates a product link.
    ///
    /// - Parameters:
    ///   - product: The product name.
    ///   - target: The target to link it into.
    public init(product: String, target: String) {
        self.product = product
        self.target = target
    }

    /// `--product <product> --target <target>`.
    public var arguments: [String] {
        ["--product=\(product)", "--target=\(target)"]
    }
}

/// How ``XcodeProjCLI/packageLink(_:package:target:embed:)`` embeds a linked product, as Xcode's
/// "Frameworks, Libraries, and Embedded Content" choices.
public enum XcodeProjEmbedding: Sendable, Equatable, Hashable, CaseIterable {
    /// `--embed`: Embed & Sign.
    case embedAndSign
    /// `--embed --no-codesign`: Embed Without Signing.
    case embedWithoutSigning

    /// The arguments this choice renders.
    public var arguments: [String] {
        switch self {
        case .embedAndSign: ["--embed"]
        case .embedWithoutSigning: ["--embed", "--no-codesign"]
        }
    }
}

/// How a group added with ``XcodeProjCLI/groupAdd(_:parent:folder:)`` maps to a directory, instead
/// of the default folder named like the group. `xcodeproj` accepts at most one.
public enum XcodeProjGroupFolder: Sendable, Equatable, Hashable {
    /// `--path <path>`: a folder-backed group whose directory has a different name. A relative path
    /// resolves against the parent group's directory.
    case path(String)
    /// `--without-folder`: a purely organizational group with no directory.
    case withoutFolder
    /// `--filesystem-path <path>`: a filesystem-synchronized group rooted at an existing directory,
    /// whose basename must equal the group's name.
    case filesystemPath(String)

    /// The arguments this choice renders.
    public var arguments: [String] {
        switch self {
        case .path(let path): ["--path=\(path)"]
        case .withoutFolder: ["--without-folder"]
        case .filesystemPath(let path): ["--filesystem-path=\(path)"]
        }
    }
}

/// Where ``XcodeProjCLI/phaseAdd(target:kind:position:)`` and its siblings insert a build phase.
public enum XcodeProjPhasePosition: Sendable, Equatable, Hashable {
    /// `--position <index>`: at this 1-based index.
    case at(Int)
    /// `--before <index>`: immediately before this 1-based index.
    case before(Int)
    /// `--after <index>`: immediately after this 1-based index.
    case after(Int)

    /// The arguments this position renders.
    public var arguments: [String] {
        switch self {
        case .at(let index): ["--position=\(index)"]
        case .before(let index): ["--before=\(index)"]
        case .after(let index): ["--after=\(index)"]
        }
    }
}

/// A build phase kind that ``XcodeProjCLI/phaseAdd(target:kind:position:)`` adds. Run Script and Copy
/// Files phases have their own operations.
public enum XcodeProjPhaseKind: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Compile Sources.
    case sources
    /// Copy Bundle Resources.
    case resources
    /// Link Binary With Libraries.
    case frameworks
    /// Headers.
    case headers
}

/// A header's visibility for ``XcodeProjCLI/groupSetHeaderVisibility(_:group:target:visibility:)``.
public enum XcodeProjHeaderVisibility: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `public`.
    case `public`
    /// `private`.
    case `private`
    /// `project`.
    case project
}

/// The body of a Run Script phase for
/// ``XcodeProjCLI/phaseAddScript(target:script:name:shell:inputs:outputs:inputFileLists:outputFileLists:runOnlyWhenInstalling:echoEnvVars:position:)``.
public enum XcodeProjScript: Sendable, Equatable, Hashable {
    /// The script text itself.
    case inline(String)
    /// A file `xcodeproj` reads the script from, passed as `@<path>`.
    case file(String)

    /// The value `xcodeproj` expects after `--script`.
    public var argumentValue: String {
        switch self {
        case .inline(let text): text
        case .file(let path): "@\(path)"
        }
    }
}

/// A target product type for ``XcodeProjCLI/targetAdd(_:productType:)``: one of the short names
/// `xcodeproj` lists, or any full `com.apple.product-type.*` identifier through ``init(_:)``.
public struct XcodeProjProductType: Sendable, Equatable, Hashable {
    /// The value passed to `--product-type`.
    public let rawValue: String

    /// Creates a product type from a short name or a full `com.apple.product-type.*` identifier.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `application`.
    public static let application = Self("application")
    /// `app-extension`.
    public static let appExtension = Self("app-extension")
    /// `framework`.
    public static let framework = Self("framework")
    /// `library.dynamic`.
    public static let dynamicLibrary = Self("library.dynamic")
    /// `library.static`.
    public static let staticLibrary = Self("library.static")
    /// `bundle`.
    public static let bundle = Self("bundle")
    /// `unit-test-bundle`.
    public static let unitTestBundle = Self("unit-test-bundle")
    /// `ui-test-bundle`.
    public static let uiTestBundle = Self("ui-test-bundle")
    /// `tool`: a command-line tool.
    public static let tool = Self("tool")
    /// `kernel-extension`.
    public static let kernelExtension = Self("kernel-extension")
    /// `instruments-package`.
    public static let instrumentsPackage = Self("instruments-package")
    /// `xcode-extension`.
    public static let xcodeExtension = Self("xcode-extension")
    /// `watch-app`.
    public static let watchApp = Self("watch-app")
    /// `watch-extension`.
    public static let watchExtension = Self("watch-extension")
    /// `driver-extension`.
    public static let driverExtension = Self("driver-extension")
}

/// The destination of a Copy Files phase for
/// ``XcodeProjCLI/phaseAddCopy(target:destination:name:position:)``: a keyword, optionally followed
/// by a subpath, passed to `--destination` as one argument.
public struct XcodeProjCopyDestination: Sendable, Equatable, Hashable {
    /// The destination keyword.
    public var keyword: Keyword
    /// The subpath under the keyword's location. ``Keyword/absolutePath`` needs one;
    /// `xpc-services`, `system-extensions`, `extensions`, and `app-clips` ignore it.
    public var subpath: String?

    /// Creates a destination.
    ///
    /// - Parameters:
    ///   - keyword: The destination keyword.
    ///   - subpath: The subpath under it; `nil` uses the keyword's location itself.
    public init(_ keyword: Keyword, subpath: String? = nil) {
        self.keyword = keyword
        self.subpath = subpath
    }

    /// The value `xcodeproj` expects after `--destination`: the keyword, then a space and the subpath
    /// when there is one.
    public var argumentValue: String {
        subpath.map { "\(keyword.rawValue) \($0)" } ?? keyword.rawValue
    }

    /// A Copy Files destination keyword, as `xcodeproj target phase add-copy --help` lists them.
    public enum Keyword: String, Sendable, Equatable, Hashable, CaseIterable {
        /// `absolute-path`: an absolute path, given as the subpath.
        case absolutePath = "absolute-path"
        /// `wrapper`: the product's wrapper.
        case wrapper
        /// `info-plist`.
        case infoPlist = "info-plist"
        /// `pkg-info`.
        case pkgInfo = "pkg-info"
        /// `main-executable`.
        case mainExecutable = "main-executable"
        /// `contents`.
        case contents
        /// `executables`.
        case executables
        /// `resources`.
        case resources
        /// `headers`.
        case headers
        /// `private-headers`.
        case privateHeaders = "private-headers"
        /// `frameworks`.
        case frameworks
        /// `shared-frameworks`.
        case sharedFrameworks = "shared-frameworks"
        /// `shared-support`.
        case sharedSupport = "shared-support"
        /// `plugins`.
        case plugins
        /// `apple-scripts`.
        case appleScripts = "apple-scripts"
        /// `java`.
        case java
        /// `product`: the products directory.
        case product
        /// `xpc-services`: a fixed path; any subpath is ignored.
        case xpcServices = "xpc-services"
        /// `system-extensions`: a fixed path; any subpath is ignored.
        case systemExtensions = "system-extensions"
        /// `extensions`: a fixed path; any subpath is ignored.
        case extensions
        /// `app-clips`: a fixed path; any subpath is ignored.
        case appClips = "app-clips"
        /// `main-executable-shallow`.
        case mainExecutableShallow = "main-executable-shallow"
    }
}
