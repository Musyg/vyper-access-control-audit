# pragma version ~=0.4.0
# @license MIT
#
# Vault (vulnerable)
#
# A minimal owner-controlled vault. Admin entry points are meant to be guarded by
# `assert msg.sender == self.owner`. `pause` and `withdraw_all` enforce it; `set_owner`
# does not. Anyone can seize ownership and then drain the balance.
#
# INTENTIONALLY VULNERABLE. Demonstration code, not for deployment.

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
    # BUG: missing `assert msg.sender == self.owner` guard that its sibling
    # admin functions all carry.
    self.owner = new_owner

@external
def withdraw_all():
    assert msg.sender == self.owner, "not owner"
    send(msg.sender, self.balance)
