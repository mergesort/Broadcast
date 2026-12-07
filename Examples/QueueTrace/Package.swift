// swift-tools-version:6.1

import PackageDescription

let package = Package(
	name: "QueueTrace",
	platforms: [.macOS(.v15)],
	dependencies: [
		.package(name: "Broadcast", path: "../..", traits: [])
	],
	targets: [
		.executableTarget(name: "QueueTrace", dependencies: ["Broadcast"])
	]
)
