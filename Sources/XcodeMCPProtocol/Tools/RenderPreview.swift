#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// `RenderPreview`: renders a SwiftUI `#Preview` in a source file and writes a PNG snapshot.
    ///
    /// Xcode with UI and headless. **Verified** against the Xcode 27.3 `tools/list` capture;
    /// the units of `timeout` and `snapshotDelay` are not documented.
    ///
    /// ```swift
    /// let call = XcodeMCPTools.RenderPreview(
    ///     scope: .workspace("workspace-1"),
    ///     sourceFilePath: "/tmp/ExampleApp/ExampleApp/ContentView.swift"
    /// )
    /// let request = try MCPMessages.callTool(id: 3, call)
    /// ```
    public struct RenderPreview: XcodeMCPToolCall, Hashable {
        /// `RenderPreview`.
        public static let name: XcodeMCPToolName = .renderPreview

        /// The workspace that contains the file.
        public var scope: XcodeMCPScope
        /// `sourceFilePath`: the source file with the preview.
        public var sourceFilePath: String
        /// `previewDefinitionIndexInFile`: which preview in the file, when it has several.
        public var previewDefinitionIndexInFile: Int?
        /// `displayMode`: one of the values in ``Output/SupportedOverrides/displayModes``.
        public var displayMode: String?
        /// `preferredRenderDestination`: the device to render for.
        public var preferredRenderDestination: Destination?
        /// `previewCanvasControlOverrides`: canvas control values.
        public var previewCanvasControlOverrides: CanvasControlOverrides?
        /// `previewLocalizationOverride`: one of the values in ``Output/SupportedOverrides/localizations``.
        public var previewLocalizationOverride: String?
        /// `previewVariantOverrides`: preview variant values, keyed as in
        /// ``Output/SupportedOverrides/previewVariants``.
        public var previewVariantOverrides: [String: MCPJSONValue]?
        /// `snapshotDelay`: how long to wait before the snapshot.
        public var snapshotDelay: Int?
        /// `timeout`: how long to wait for the render.
        public var timeout: Int?

        /// Creates a `RenderPreview` call; every parameter after `sourceFilePath` is omitted when `nil`.
        public init(
            scope: XcodeMCPScope,
            sourceFilePath: String,
            previewDefinitionIndexInFile: Int? = nil,
            displayMode: String? = nil,
            preferredRenderDestination: Destination? = nil,
            previewCanvasControlOverrides: CanvasControlOverrides? = nil,
            previewLocalizationOverride: String? = nil,
            previewVariantOverrides: [String: MCPJSONValue]? = nil,
            snapshotDelay: Int? = nil,
            timeout: Int? = nil
        ) {
            self.scope = scope
            self.sourceFilePath = sourceFilePath
            self.previewDefinitionIndexInFile = previewDefinitionIndexInFile
            self.displayMode = displayMode
            self.preferredRenderDestination = preferredRenderDestination
            self.previewCanvasControlOverrides = previewCanvasControlOverrides
            self.previewLocalizationOverride = previewLocalizationOverride
            self.previewVariantOverrides = previewVariantOverrides
            self.snapshotDelay = snapshotDelay
            self.timeout = timeout
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier, workspaceIdentifier
            case sourceFilePath, previewDefinitionIndexInFile, displayMode, preferredRenderDestination
            case previewCanvasControlOverrides, previewLocalizationOverride, previewVariantOverrides, snapshotDelay, timeout
        }

        /// Encodes the scope key and every non-`nil` field.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(sourceFilePath, forKey: .sourceFilePath)
            try container.encodeIfPresent(previewDefinitionIndexInFile, forKey: .previewDefinitionIndexInFile)
            try container.encodeIfPresent(displayMode, forKey: .displayMode)
            try container.encodeIfPresent(preferredRenderDestination, forKey: .preferredRenderDestination)
            try container.encodeIfPresent(previewCanvasControlOverrides, forKey: .previewCanvasControlOverrides)
            try container.encodeIfPresent(previewLocalizationOverride, forKey: .previewLocalizationOverride)
            try container.encodeIfPresent(previewVariantOverrides, forKey: .previewVariantOverrides)
            try container.encodeIfPresent(snapshotDelay, forKey: .snapshotDelay)
            try container.encodeIfPresent(timeout, forKey: .timeout)
        }

        /// A render destination: the input's `preferredRenderDestination` and the output's
        /// `renderedDestination` and `renderDestinations`.
        public struct Destination: Sendable, Hashable, Codable {
            /// `identifier`.
            public var identifier: String?
            /// `deviceModelName`.
            public var deviceModelName: String?
            /// `platformName`.
            public var platformName: String?
            /// `systemVersion`.
            public var systemVersion: String?

            /// Creates a destination; `nil` fields are omitted.
            public init(
                identifier: String? = nil, deviceModelName: String? = nil, platformName: String? = nil, systemVersion: String? = nil
            ) {
                self.identifier = identifier
                self.deviceModelName = deviceModelName
                self.platformName = platformName
                self.systemVersion = systemVersion
            }
        }

        /// `previewCanvasControlOverrides`.
        public struct CanvasControlOverrides: Sendable, Hashable, Codable {
            /// `groupItemIndex`: an index from ``Output/SupportedOverrides/CanvasControls/groupItems``.
            public var groupItemIndex: Int?
            /// `timelineIndex`: one of ``Output/SupportedOverrides/CanvasControls/timelineIndexes``.
            public var timelineIndex: Int?
            /// `toggleState`: one of ``Output/SupportedOverrides/CanvasControls/toggleStates``.
            public var toggleState: Bool?

            /// Creates canvas control overrides; `nil` fields are omitted.
            public init(groupItemIndex: Int? = nil, timelineIndex: Int? = nil, toggleState: Bool? = nil) {
                self.groupItemIndex = groupItemIndex
                self.timelineIndex = timelineIndex
                self.toggleState = toggleState
            }
        }

        /// The structured result of `RenderPreview`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `displayName`: the preview's name.
            public var displayName: String?
            /// `errors`: render errors; empty on success.
            public var errors: [Message]
            /// `producibleOutputsByMode`: the outputs each display mode can produce.
            public var producibleOutputsByMode: [ModeOutputs]?
            /// `renderedDestination`: the destination Xcode rendered for.
            public var renderedDestination: Destination?
            /// `snapshot`: the PNG Xcode wrote.
            public var snapshot: Snapshot?
            /// `sourceLineNumber`: the preview's line in the file.
            public var sourceLineNumber: Int?
            /// `supportedOverrides`: the values the input's overrides accept for this preview.
            public var supportedOverrides: SupportedOverrides?

            /// An item of `errors`.
            public struct Message: Sendable, Hashable, Decodable {
                /// `message`.
                public var message: String
            }

            /// An item of `producibleOutputsByMode`.
            public struct ModeOutputs: Sendable, Hashable, Decodable {
                /// `displayMode`.
                public var displayMode: String
                /// `outputs`.
                public var outputs: [String]
            }

            /// `snapshot`.
            public struct Snapshot: Sendable, Hashable, Decodable {
                /// `path`: the PNG file Xcode wrote.
                public var path: String
            }

            /// `supportedOverrides`.
            public struct SupportedOverrides: Sendable, Hashable, Decodable {
                /// `canvasControls`.
                public var canvasControls: CanvasControls?
                /// `displayModes`: values for the input's ``RenderPreview/displayMode``.
                public var displayModes: [String]?
                /// `localizations`: values for the input's ``RenderPreview/previewLocalizationOverride``.
                public var localizations: [String]?
                /// `previewVariantGroups`, as sent.
                public var previewVariantGroups: MCPJSONValue?
                /// `previewVariants`, as sent.
                public var previewVariants: MCPJSONValue?
                /// `renderDestinations`: values for the input's ``RenderPreview/preferredRenderDestination``.
                public var renderDestinations: [Destination]?

                /// `canvasControls`.
                public struct CanvasControls: Sendable, Hashable, Decodable {
                    /// `groupItems`.
                    public var groupItems: [GroupItem]?
                    /// `timelineIndexes`.
                    public var timelineIndexes: [Int]?
                    /// `toggleStates`.
                    public var toggleStates: [Bool]?
                }

                /// An item of `groupItems`.
                public struct GroupItem: Sendable, Hashable, Decodable {
                    /// `index`.
                    public var index: Int
                    /// `title`.
                    public var title: String?
                }
            }
        }
    }
}
