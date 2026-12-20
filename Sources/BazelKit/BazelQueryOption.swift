/// A typed option shared by `bazel query`, `bazel cquery`, and `bazel aquery`, and its raw
/// arguments.
///
/// Pass these to ``Bazel/query(_:output:orderOutput:options:)``,
/// ``Bazel/cquery(_:output:transitions:starlarkExpr:starlarkFile:options:)``, or
/// ``Bazel/aquery(_:output:includeCommandline:includeArtifacts:includeParamFiles:options:)``;
/// `bazel build` rejects them, so they are not ``BazelOption`` values. Any other query option, such
/// as `--proto:default_values=false`, renders through ``init(_:_:)``.
public struct BazelQueryOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model, such as `--proto:default_values=false`.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `--universe_scope=<patterns>`, comma-separated target patterns (prefix one with `-` to
    /// subtract it): the universe the query runs in, and for `cquery` the targets every answer is
    /// built under.
    public static func universeScope(_ patterns: [String]) -> Self {
        Self("--universe_scope=\(patterns.joined(separator: ","))")
    }

    /// `--infer_universe_scope`: infer the universe scope from the query expression when
    /// ``universeScope(_:)`` is not set.
    public static let inferUniverseScope = Self("--infer_universe_scope")

    /// `--notool_deps`: leave out dependencies in the execution configuration.
    public static let noToolDeps = Self("--notool_deps")

    /// `--noimplicit_deps`: leave out implicit dependencies, the ones Bazel adds that the BUILD file does not list.
    public static let noImplicitDeps = Self("--noimplicit_deps")

    /// `--nonodep_deps`: leave out dependencies from `nodep` attributes.
    public static let noNodepDeps = Self("--nonodep_deps")

    /// `--noinclude_aspects`: leave out aspect-generated output (`cquery` and `aquery`; a no-op for
    /// `query`).
    public static let noIncludeAspects = Self("--noinclude_aspects")

    /// `--consistent_labels`: print every label the way Starlark's `str` does on a `Label`.
    public static let consistentLabels = Self("--consistent_labels")

    /// `--output_file=<path>`: write the results to this file instead of stdout.
    public static func outputFile(_ path: String) -> Self {
        Self("--output_file=\(path)")
    }

    /// `--line_terminator_null`: end each result with `\0` instead of a newline.
    public static let lineTerminatorNull = Self("--line_terminator_null")

    /// `--relative_locations`: print BUILD file locations in `xml` and `proto` output as relative
    /// paths instead of absolute ones.
    public static let relativeLocations = Self("--relative_locations")

    /// `--graph:node_limit=<length>`: truncate graph node labels longer than this; `-1` disables it.
    public static func graphNodeLimit(_ length: Int) -> Self {
        Self("--graph:node_limit=\(length)")
    }

    /// `--nograph:factored`: do not merge topologically equivalent nodes in `graph` output.
    public static let noGraphFactored = Self("--nograph:factored")
}
