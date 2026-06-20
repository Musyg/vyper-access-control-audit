# pragma version ~=0.4.0
# @license MIT
#
# Vault (remediated)
#
# `set_owner` now carries the same `assert msg.sender == self.owner` guard as its sibling
# admin functions. Ownership can no longer be seized, so the balance cannot be drained by
# an unauthorized caller.

owner: public(address)
paused: public(bool)

@deploy
def __init__():
    self.owner = msg.sender

@external
@payable
def deposit():
    pass

@external
def pause():
    assert msg.sender == self.owner, "not owner"
    self.paused = True

@external
def set_owner(new_owner: address):
    assert msg.sender == self.owner, "not owner"
    self.owner = new_owner

@external
def withdraw_all():
    assert msg.sender == self.owner, "not owner"
    send(msg.sender, self.balance)
