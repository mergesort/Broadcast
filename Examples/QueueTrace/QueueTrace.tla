---- MODULE QueueTrace ----
EXTENDS Queue, Json, Naturals, Sequences

VARIABLES row, matchesModel

Trace == ndJsonDeserialize("trace.ndjson")
vars == <<phase, row, matchesModel>>

ObservedPhase(entry) == [item \in Items |-> entry.payload[item]]

TraceIsComplete ==
    IF Len(Trace) < 2 THEN FALSE
    ELSE /\ Trace[1].message = "Init"
         /\ Trace[Len(Trace)].message = "End"
         /\ Trace[row].category = "Queue"
         /\ Trace[row].signal = "State"
         /\ Trace[row].payload.step = row - 1

TraceInit ==
    /\ row = 1
    /\ IF Len(Trace) = 0
        THEN /\ Init
             /\ matchesModel = FALSE
        ELSE /\ phase = ObservedPhase(Trace[1])
             /\ matchesModel = Init

MatchesAction(entry) ==
    CASE entry.message = "Claim" ->
            IF entry.payload.item \in Items THEN Claim(entry.payload.item) ELSE FALSE
      [] entry.message = "Complete" ->
            IF entry.payload.item \in Items THEN Complete(entry.payload.item) ELSE FALSE
      [] entry.message = "End" -> row' = Len(Trace) /\ UNCHANGED phase
      [] OTHER -> FALSE

\* Replay every row, keeping the observed state even when the action is invalid.
\* This makes a bad transition an invariant violation at the offending row.
TraceNext ==
    IF row < Len(Trace)
    THEN /\ row' = row + 1
         /\ phase' = ObservedPhase(Trace[row'])
         /\ matchesModel' = MatchesAction(Trace[row'])
    ELSE FALSE

TraceSpec == TraceInit /\ [][TraceNext]_vars
TraceMatchesModel == matchesModel /\ TypeOK

====
