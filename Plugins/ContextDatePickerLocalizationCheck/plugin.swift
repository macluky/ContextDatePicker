import PackagePlugin

@main
struct ContextDatePickerLocalizationCheck: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) async throws -> [Command] { [] }
}
