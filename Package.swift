// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "MonitorBar",
    platforms: [.macOS("26.0")],
    products: [.executable(name: "MonitorBar", targets: ["MonitorBar"])],
    targets: [.executableTarget(name: "MonitorBar")]
)
