---- MODULE Queue ----

VARIABLE phase

Items == {"A", "B"}
Phases == {"pending", "claimed", "completed"}

Init == phase = [item \in Items |-> "pending"]

Claim(item) ==
    /\ phase[item] = "pending"
    /\ phase' = [phase EXCEPT ![item] = "claimed"]

Complete(item) ==
    /\ phase[item] = "claimed"
    /\ phase' = [phase EXCEPT ![item] = "completed"]

Next == \E item \in Items : Claim(item) \/ Complete(item)

Spec == Init /\ [][Next]_phase
TypeOK == phase \in [Items -> Phases]

====
