# Check a Broadcast trace with TLA+

This example checks whether one Swift queue run follows a TLA+ model. A queue actor emits structured events to `SessionLogger`. Each event records the state of both items at the point of mutation, before the actor can suspend. The example exports the records in capture order as newline-delimited JSON and fails the export if a record renders empty or has duplicate payload keys.

## Run the checks

Use Swift 6.1 or later and Java 17 or later. Download `tla2tools.jar` from the rolling TLA+ Tools release, which bundles the `Json` module used to read the trace. [TLA+ Tools rolling release](https://github.com/tlaplus/tlaplus/releases/tag/rolling)

From the Broadcast repository root, run

```sh
bash Examples/QueueTrace/validate.sh /path/to/tla2tools.jar
```

The script model-checks the queue and verifies three outcomes.

| Run | Expected result |
| --- | --- |
| Valid | TLC accepts the complete trace. |
| Wrong item | TLC rejects the transition that completes B during a request to complete A. Either result would produce the same item counts. |
| Truncated | TLC rejects the valid trace with its final `End` record removed. |

To inspect a trace directly, run

```sh
swift run --package-path Examples/QueueTrace QueueTrace valid
```

`Queue.tla` defines the queue transitions independently of the logging code. `QueueTrace.tla` checks the initial state, the action and observed state on each subsequent row, and the presence of the end marker and contiguous step numbers. A passing trace establishes that the model allows this observed execution. The model and harness apply to one in-memory run with a single state owner. [TLC trace-validation manual](https://github.com/tlaplus/vscode-tlaplus/blob/master/resources/knowledgebase/tlc-trace-validation.md)
