import Foundation
import PackagePlugin

/// Warns once per language the app ships that ContextDatePicker has no translation for.
/// See ContextDatePicker.json (`ignore`, `treatMissingAsError`) in the app target's sources.
@main
struct ContextDatePickerLocalizationCheck: BuildToolPlugin {
    /// The package catalog, located relative to this file so it works whichever package applies the plugin.
    private var packageCatalog: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/ContextDatePicker/Resources/Localizable.xcstrings")
    }

    private func command(tool: PluginContext.Tool, work: Path, name: String, appDir: URL?, files: [URL]) -> Command {
        let stamp = work.appending("\(name).localization-check")
        var args = ["--package-catalog", packageCatalog.path, "--stamp", stamp.string]
        if let appDir { args += ["--app-dir", appDir.path] }
        for f in files { args += ["--app-file", f.path] }
        return .buildCommand(
            displayName: "Checking ContextDatePicker localizations for \(name)",
            executable: tool.path,
            arguments: args,
            inputFiles: files.map { Path($0.path) } + [Path(packageCatalog.path)],
            outputFiles: [stamp])
    }

    /// The target's catalogs, `.lproj` folders and config. Handing them over as input files makes the
    /// build system re-run the check when any of them changes; without them the stamp stays fresh and
    /// a newly added language is never checked.
    private func localizationFiles(in directory: URL) -> [URL] {
        guard let enumerator = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil,
                                                              options: [.skipsHiddenFiles]) else { return [] }
        var found: [URL] = []
        for case let url as URL in enumerator {
            if url.pathComponents.contains(where: { $0 == ".build" || $0 == "DerivedData" }) { continue }
            let inLproj = url.deletingLastPathComponent().pathExtension == "lproj"
            if url.pathExtension == "xcstrings" || url.lastPathComponent == "ContextDatePicker.json" || inLproj {
                found.append(url)
            }
        }
        return found
    }

    func createBuildCommands(context: PluginContext, target: Target) async throws -> [Command] {
        guard let module = target as? SourceModuleTarget else { return [] }
        let tool = try context.tool(named: "LocalizationCheckTool")
        let directory = URL(fileURLWithPath: module.directory.string)
        return [command(tool: tool, work: context.pluginWorkDirectory, name: target.name,
                        appDir: directory, files: localizationFiles(in: directory))]
    }
}

#if canImport(XcodeProjectPlugin)
import XcodeProjectPlugin

extension ContextDatePickerLocalizationCheck: XcodeBuildToolPlugin {
    func createBuildCommands(context: XcodePluginContext, target: XcodeTarget) throws -> [Command] {
        let tool = try context.tool(named: "LocalizationCheckTool")
        let files = target.inputFiles.map { URL(fileURLWithPath: $0.path.string) }.filter {
            $0.pathExtension == "xcstrings" || $0.lastPathComponent == "ContextDatePicker.json"
                || $0.deletingLastPathComponent().pathExtension == "lproj"
        }
        return [command(tool: tool, work: context.pluginWorkDirectory, name: target.displayName,
                        appDir: nil, files: files)]
    }
}
#endif
