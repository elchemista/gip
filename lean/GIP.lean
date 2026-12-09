import Std

/-! GIP 0.1. One immutable interaction key indexes one durable receiver record.
    Natural numbers abstract injectively mapped names and authenticated digests.
    Policy is sampled locally at each step. -/
namespace GIP

structure Key where
  sender : Nat
  receiver : Nat
  id : Nat
  digest : Nat
  relation : Nat
  generation : Nat
  capability : Nat
  purpose : Nat
  expires : Nat
  deriving DecidableEq

structure View where
  owner : Nat
  peer : Nat
  relation : Nat
  generation : Nat
  active : Bool
  now : Nat
  permits : Nat → Nat → Prop
  evidenceOK : Key → Prop
  approvalOK : Key → Prop

def Authorized (v : View) (k : Key) : Prop :=
  v.owner = k.receiver ∧ v.peer = k.sender ∧ v.relation = k.relation ∧
  v.generation = k.generation ∧ v.active = true ∧ v.now < k.expires ∧
  v.permits k.capability k.purpose ∧ v.evidenceOK k ∧ v.approvalOK k

inductive Phase
  | received | waiting | admitted | declined | expired | alternative
  | completed | failed | uncertain
  deriving DecidableEq

def Open (p : Phase) := p = .received ∨ p = .waiting ∨ p = .admitted

structure Record where
  phase : Phase
  attempts : Nat
  deriving DecidableEq

def initial : Record := ⟨.received, 0⟩

/-- External evidence or approval updates can wake a waiting interaction.
    Uncertain outcomes are reconciled from observations without another attempt. -/
inductive Step (k : Key) (v : View) : Record → Record → Prop
  | wait (s) (h : Open s.phase) : Step k v s { s with phase := .waiting }
  | deny (s) (h : Open s.phase) : Step k v s { s with phase := .declined }
  | expire (s) (h : Open s.phase) (late : k.expires ≤ v.now) :
      Step k v s { s with phase := .expired }
  | propose (s) (h : Open s.phase) : Step k v s { s with phase := .alternative }
  | admit (s) (h : Open s.phase) (localRule : Authorized v k) :
      Step k v s { s with phase := .admitted }
  | execute (s) (ready : s.phase = .admitted) (localRule : Authorized v k)
      (result : Phase) (h : result = .completed ∨ result = .failed ∨ result = .uncertain) :
      Step k v s ⟨result, s.attempts + 1⟩
  | reconcile (s) (pending : s.phase = .uncertain) (result : Phase)
      (observation : result = .completed ∨ result = .failed) :
      Step k v s { s with phase := result }
  | disconnect (s) : Step k v s s
  | repeatDelivery (s) : Step k v s s

inductive Reachable (k : Key) : Record → Prop
  | receive : Reachable k initial
  | next {s t v} : Reachable k s → Step k v s t → Reachable k t

theorem execution_requires_current_authority {k v s t} (step : Step k v s t)
    (changed : s.attempts < t.attempts) : Authorized v k ∧ s.phase = .admitted := by
  cases step <;> simp_all

theorem revoked_or_stale_blocks_execution {k v s t} (step : Step k v s t)
    (revoked : v.active = false ∨ v.generation ≠ k.generation ∨ k.expires ≤ v.now) :
    ¬ s.attempts < t.attempts := by
  intro changed
  obtain ⟨_, _, _, gen, active, fresh, _⟩ :=
    (execution_requires_current_authority step changed).1
  rcases revoked with h | h | h <;> simp_all [Nat.not_lt_of_ge]

theorem remote_receipt_has_no_effect : initial.phase = .received ∧ initial.attempts = 0 :=
  ⟨rfl, rfl⟩

def Safe (s : Record) := s.attempts ≤ 1 ∧ (Open s.phase → s.attempts = 0)

theorem reachable_safe {k s} (trace : Reachable k s) : Safe s := by
  induction trace with
  | receive => simp [Safe, initial]
  | next _ step ih =>
    obtain ⟨bound, fresh⟩ := ih
    cases step with
    | execute ready _ result resultOK =>
      have zero := fresh (Or.inr (Or.inr ready))
      rcases resultOK with rfl | rfl | rfl <;> simp [Safe, Open, zero]
    | reconcile _ result resultOK =>
      rcases resultOK with rfl | rfl <;> simp [Safe, Open, bound]
    | _ => simp_all [Safe, Open]

theorem admission_precedes_execution {k s} (trace : Reachable k s) (h : s.phase = .admitted) :
    s.attempts = 0 := (reachable_safe trace).2 (Or.inr (Or.inr h))

theorem at_most_one_attempt {k s} (trace : Reachable k s) : s.attempts ≤ 1 :=
  (reachable_safe trace).1

theorem continuity {k v s t} (h : Step k v s t) : s.attempts ≤ t.attempts := by
  cases h <;> simp

/-- The caller checks the authenticated outcome against the locally stored key. -/
structure Reply where
  issuer : Nat
  audience : Nat
  parent : Nat
  digest : Nat

def replyMatches (r : Reply) (k : Key) : Bool :=
  r.issuer == k.receiver && r.audience == k.sender && r.parent == k.id && r.digest == k.digest

theorem causal_binding {r k} (h : replyMatches r k = true) :
    r.issuer = k.receiver ∧ r.audience = k.sender ∧ r.parent = k.id ∧ r.digest = k.digest := by
  simp_all [replyMatches, and_assoc]

abbrev Scope := Nat → Prop
def delegate (parent requested : Scope) : Scope := fun effect => parent effect ∧ requested effect

theorem attenuation (parent requested : Scope) {effect} (allowed : delegate parent requested effect) :
    parent effect := allowed.1

theorem two_hop_attenuation (a b c : Scope) {effect} (h : delegate (delegate a b) c effect) :
    a effect := (attenuation _ _ (attenuation _ _ h))

/-- A federation step selects exactly one receiver record. -/
def update (ledger : Key → Record) (k : Key) (s : Record) : Key → Record :=
  fun key => if key = k then s else ledger key

theorem other_interactions_unchanged (ledger : Key → Record) (k other : Key) (s : Record)
    (distinct : other ≠ k) : update ledger k s other = ledger other := by
  simp [update, distinct]

/-- One write-once inbox slot for a fixed (sender, receiver, request ID).
    Its value abstracts an exact byte string by an injective identifier. -/
inductive Delivery | receipt | replay | conflict deriving DecidableEq

def register (slot : Option Nat) (content : Nat) : Delivery × Option Nat :=
  match slot with
  | none => (.receipt, some content)
  | some original => (if content = original then .replay else .conflict, some original)

theorem duplicate_preserves_binding (content : Nat) :
    register (register none content).2 content = (.replay, some content) := by
  simp [register]

theorem conflict_preserves_binding {original other : Nat} (diff : other ≠ original) :
    register (some original) other = (.conflict, some original) := by
  simp [register, diff]

theorem terminal_stable {k v s t} (step : Step k v s t)
    (terminal : s.phase = .completed ∨ s.phase = .failed ∨ s.phase = .expired ∨
                s.phase = .declined ∨ s.phase = .alternative) : t = s := by
  rcases terminal with h | h | h | h | h <;> cases step <;> simp_all [Open]

/-- Admission in an earlier view cannot substitute for authority in the committing view. -/
theorem later_denial_blocks_execution {k v s t} (step : Step k v s t)
    (denied : ¬ v.permits k.capability k.purpose) : ¬ s.attempts < t.attempts := by
  intro changed
  obtain ⟨_, _, _, _, _, _, permission, _⟩ :=
    (execution_requires_current_authority step changed).1
  exact denied permission

theorem federation_safe {ledger : Key → Record} {k v next}
    (initially : ∀ key, Reachable key (ledger key)) (step : Step k v (ledger k) next) :
    ∀ key, Safe (update ledger k next key) := by
  intro key
  by_cases eq : key = k
  · subst key
    simpa [update] using reachable_safe (Reachable.next (initially k) step)
  · simpa [update, eq] using reachable_safe (initially key)

/-- A satisfying local policy permits a full execution trace. -/
theorem completion_possible {k v} (auth : Authorized v k) :
    Reachable k ⟨.completed, 1⟩ := by
  have admitted : Reachable k ⟨.admitted, 0⟩ :=
    Reachable.next .receive (.admit initial (Or.inl rfl) auth)
  exact Reachable.next admitted (.execute _ rfl auth .completed (Or.inl rfl))

/-- Each authority reads its own policy history; epoch numbers are local observations. -/
structure SenderView where
  owner : Nat
  release : Key → Prop

def MayDisclose (v : SenderView) (k : Key) := v.owner = k.sender ∧ v.release k

inductive Position
  | unsent | sent | inbox (record : Record)

inductive Exchange (k : Key) (source : Nat → SenderView) (dest : Nat → View) : Position → Prop
  | initial : Exchange k source dest .unsent
  | send (epoch) : Exchange k source dest .unsent → MayDisclose (source epoch) k →
      Exchange k source dest .sent
  | deliver : Exchange k source dest .sent → Exchange k source dest (.inbox GIP.initial)
  | localStep {s t} (epoch) : Exchange k source dest (.inbox s) → Step k (dest epoch) s t →
      Exchange k source dest (.inbox t)
  | delay {p} : Exchange k source dest p → Exchange k source dest p

def Accounted (k : Key) (source : Nat → SenderView) (dest : Nat → View) : Position → Prop
  | .unsent => True
  | .sent => ∃ epoch, MayDisclose (source epoch) k
  | .inbox s => (∃ epoch, MayDisclose (source epoch) k) ∧ Reachable k s ∧
      (0 < s.attempts → ∃ epoch, Authorized (dest epoch) k)

theorem exchange_accounted {k source dest p} (trace : Exchange k source dest p) :
    Accounted k source dest p := by
  induction trace with
  | initial => trivial
  | send epoch _ permission _ => exact ⟨epoch, permission⟩
  | deliver _ ih => exact ⟨ih, .receive, by simp [GIP.initial]⟩
  | @localStep s t epoch _ step ih =>
    obtain ⟨disclosed, reachable, past⟩ := ih
    refine ⟨disclosed, .next reachable step, ?_⟩
    intro attempted
    by_cases earlier : 0 < s.attempts
    · exact past earlier
    · have increased : s.attempts < t.attempts := by omega
      exact ⟨epoch, (execution_requires_current_authority step increased).1⟩
  | delay _ ih => exact ih

theorem two_domain_authority {k source dest s} (trace : Exchange k source dest (.inbox s))
    (attempted : 0 < s.attempts) :
    (∃ i, MayDisclose (source i) k) ∧ (∃ j, Authorized (dest j) k) := by
  obtain ⟨sent, _, executed⟩ := exchange_accounted trace
  exact ⟨sent, executed attempted⟩

/-- A pull query asks for one historical receiver observation. The signed
    identity is represented by the authenticated caller named here. -/
structure Pull where
  caller : Nat
  recipient : Nat
  parent : Nat
  digest : Nat
  sequence : Nat
  expires : Nat

def MayReveal (q : Pull) (k : Key) (sequence now : Nat) (discloses : Prop) : Prop :=
  q.caller = k.sender ∧ q.recipient = k.receiver ∧ q.parent = k.id ∧
  q.digest = k.digest ∧ q.sequence = sequence ∧ now < q.expires ∧ discloses

theorem pull_needs_current_disclosure {q k sequence now discloses}
    (granted : MayReveal q k sequence now discloses) : discloses := granted.2.2.2.2.2.2

theorem pull_rejection_for_another_caller {q k sequence now discloses}
    (wrongSender : q.caller ≠ k.sender) : ¬ MayReveal q k sequence now discloses :=
  fun granted => wrongSender granted.1

theorem expired_pull_rejected {q k sequence now discloses}
    (expired : q.expires ≤ now) : ¬ MayReveal q k sequence now discloses :=
  fun granted => Nat.not_lt_of_ge expired granted.2.2.2.2.2.1

/-- The state of one request key after applying retention. -/
inductive Retained
  | vacant
  | transcript
  | tombstone
  deriving DecidableEq

def retire : Retained → Retained
  | .vacant => .vacant
  | _ => .tombstone

def acceptsNew : Retained → Bool
  | .vacant => true
  | _ => false

theorem retirement_preserves_reservation (slot : Retained) :
    acceptsNew (retire slot) = acceptsNew slot := by
  cases slot <;> rfl

theorem retired_key_rejects_reuse :
    acceptsNew (retire .transcript) = false := rfl

theorem retention_is_idempotent (slot : Retained) : retire (retire slot) = retire slot := by
  cases slot <;> rfl

end GIP
