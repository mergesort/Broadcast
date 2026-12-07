import Broadcast
import Foundation

@main
struct QueueTrace {
	static func main() async {
		let arguments = CommandLine.arguments

		guard arguments.count == 2, let scenario = Scenario(rawValue: arguments[1]) else {
			FileHandle.standardError.write(Data("Usage: QueueTrace <valid|wrong-item>\n".utf8))
			exit(64)
		}

		do {
			let records = await WorkQueue().run(scenario)
			let lines = try records.enumerated().map({ step, record in
				let json = record.formatted(.json)

				guard !json.isEmpty, Set(record.payload.map(\.key)).count == record.payload.count else {
					throw TraceExportError.invalidRecord(step)
				}

				return json
			})

			print(lines.joined(separator: "\n"))
		} catch {
			FileHandle.standardError.write(Data("Could not export queue trace: \(error)\n".utf8))
			exit(EXIT_FAILURE)
		}
	}
}

private actor WorkQueue {
	private let buffer: SessionLogger
	private let log: Log
	private var phases: [Item: Phase] = [.a: .pending, .b: .pending]
	private var nextStep = 0

	init() {
		let buffer = SessionLogger()

		self.buffer = buffer
		self.log = Log(destinations: [buffer])
	}

	func run(_ scenario: Scenario) -> [Log.Record] {
		self.record("Init")
		self.claim(.a)
		self.claim(.b)
		self.complete(.a, scenario: scenario)
		self.record("End")

		return self.buffer.records()
	}
}

private extension WorkQueue {
	func claim(_ item: Item) {
		guard self.phases[item] == .pending else { return }

		self.phases[item] = .claimed
		self.record("Claim", item: item)
	}

	func complete(_ item: Item, scenario: Scenario) {
		guard self.phases[item] == .claimed else { return }

		// Simulate updating the wrong item while the operation still targets A.
		let completedItem = scenario == .wrongItem ? .b : item
		self.phases[completedItem] = .completed
		self.record("Complete", item: item)
	}

	func record(_ action: String, item: Item? = nil) {
		var payload: [Log.Payload] = [.int("step", self.nextStep)]

		if let item {
			payload.append(.string("item", item.rawValue))
		}

		payload += self.phases.map({ item, phase in .string(item.rawValue, phase.rawValue) })

		self.log.info(.state, action, category: "Queue", payload: payload)
		self.nextStep += 1
	}

	enum Item: String {
		case a = "A"
		case b = "B"
	}

	enum Phase: String {
		case pending
		case claimed
		case completed
	}
}

private enum Scenario: String {
	case valid
	case wrongItem = "wrong-item"
}

private enum TraceExportError: Error {
	case invalidRecord(Int)
}
