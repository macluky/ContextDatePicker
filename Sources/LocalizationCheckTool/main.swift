import Foundation

// Usage: LocalizationCheckTool --package-catalog <file> --stamp <file>
//          [--app-dir <dir>] [--app-file <file>]...
// Prints Xcode-style warnings (or errors with treatMissingAsError) and writes the stamp file.
var packageCatalog: URL?
var stamp: URL?
var appDir: URL?
var appFiles: [URL] = []
var args = CommandLine.arguments.dropFirst().makeIterator()
while let arg = args.next() {
    switch arg {
    case "--package-catalog": packageCatalog = args.next().map { URL(fileURLWithPath: $0) }
    case "--stamp": stamp = args.next().map { URL(fileURLWithPath: $0) }
    case "--app-dir": appDir = args.next().map { URL(fileURLWithPath: $0) }
    case "--app-file": if let p = args.next() { appFiles.append(URL(fileURLWithPath: p)) }
    default: FileHandle.standardError.write(Data("unknown argument \(arg)\n".utf8)); exit(2)
    }
}
guard let packageCatalog else { FileHandle.standardError.write(Data("missing --package-catalog\n".utf8)); exit(2) }
if let appDir { appFiles += Checker.files(under: appDir) }
let report = Checker.run(appFiles: appFiles, appDir: appDir, packageCatalog: packageCatalog)
for line in report.diagnostics { print(line) }
if let stamp {
    try? FileManager.default.createDirectory(at: stamp.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? Data("checked\n".utf8).write(to: stamp)
}
exit(report.isError ? 1 : 0)
