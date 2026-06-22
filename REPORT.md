# Vyper Access Control, Security Review

**Target:** `Vault.vy`, an owner-controlled vault written in Vyper 0.4.3
**Type:** Demonstration review on intentionally vulnerable code
**Method:** Foundry proof-of-concept, vulnerable branch (`master`) and remediated branch (`fixed`)

This report documents one finding. A passing proof-of-concept reproduces the exploit on
`master`; the same scenario, run against the remediated contract on `fixed`, shows the
attack neutralised.

---

## H-01, Unguarded ownership transfer (High)

The vault exposes four admin entry points. Three of them (`pause`, `withdraw_all`, and the
constructor) establish or check ownership; `set_owner` does not. Any account can call
`set_owner`, make itself the owner, and then drain the balance through the legitimately
guarded `withdraw_all`. The attack needs no privilege and no interaction from the victim.

### Root cause

Ownership is a single stored address, set at deployment and meant to gate every admin
action:

```vyper
owner: public(address)

@external
def pause():
    assert msg.sender == self.owner, "not owner"
    self.paused = True

@external
def set_owner(new_owner: address):
    self.owner = new_owner          # no guard

@external
def withdraw_all():
    assert msg.sender == self.owner, "not owner"
    send(msg.sender, self.balance)
```

`pause` and `withdraw_all` both open with `assert msg.sender == self.owner`. `set_owner`
omits it. The guard is not a property of the contract, it is copied per function, and the
one place it was left out is the one that hands over ownership. The asymmetry between
sibling functions is the signal: when the same check guards every admin path but one, the
exception is the vulnerability.

### Attack

1. A victim deposits 10 ether. The vault holds the funds; `owner` is the deployer.
2. The attacker calls `set_owner(attacker)`. With no guard, the call succeeds and `owner`
   becomes the attacker.
3. The attacker calls `withdraw_all`. The owner check now passes for the attacker, and
   `send(msg.sender, self.balance)` transfers the entire balance out.

### Proof of concept

`test/Vault.poc.t.sol`, function `test_accessControl_anyoneSeizesOwnershipAndDrains`, run on
`master`. The Solidity harness deploys the Vyper contract with `vm.deployCode("Vault.vy")`:

```
victim deposited (wei): 10000000000000000000
attacker stole   (wei): 10000000000000000000
```

### Recommendation

Add the owner guard to `set_owner` so it matches its siblings:

```vyper
@external
def set_owner(new_owner: address):
    assert msg.sender == self.owner, "not owner"
    self.owner = new_owner
```

On the `fixed` branch the same proof-of-concept asserts the takeover reverts: `set_owner`
called by a non-owner reverts, `owner` is unchanged, the follow-up `withdraw_all` reverts,
and the vault keeps its full 10 ether. More broadly, access control should be enforced
uniformly. A single modifier-style internal helper (or a consistent, reviewed assertion on
every admin entry point) removes the chance of a per-function omission.

### Severity

High. An unprivileged actor takes full control of the contract and drains 100% of the
balance. The only precondition is the vault holding funds, which is its normal operating
state.

---

## Informational, Gas & Non-Critical

## I-01, Floating compiler version (Informational)

`# pragma version ~=0.4.0` (L1) accepts any 0.4.x release. Pin an exact Vyper version so the deployed bytecode is reproducible across compilations.

## N-01, No events on critical state changes (Non-Critical)

Ownership changes (`set_owner`), `deposit` and `withdraw_all` (L30, L21, L36) emit no events, leaving ownership transfers and fund movements invisible off-chain. Declare and emit events, in particular an `OwnerChanged` log.

## N-02, set_owner accepts the zero address (Non-Critical)

Even once the access-control fix is applied, `set_owner` (L30-33) does not check `new_owner != empty(address)`. A zero-address owner permanently locks every guarded admin function. Add a zero-address check.

## Scope and disclaimer

`Vault.vy` is intentionally vulnerable code written to demonstrate audit methodology end to
end. It is not production code and must never be deployed. The finding above is a real
vulnerability in this demo contract, reproduced with an executable proof-of-concept, not an
invented severity.
