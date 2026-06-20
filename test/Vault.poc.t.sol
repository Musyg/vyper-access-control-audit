// SPDX-License-Identifier: MIT
pragma solidity 0.8.34;

import {Test, console2} from "forge-std/Test.sol";

interface IVault {
    function owner() external view returns (address);
    function deposit() external payable;
    function pause() external;
    function set_owner(address) external;
    function withdraw_all() external;
}

contract VaultPoC is Test {
    IVault vault;
    address deployer = address(this);
    address victim = address(0xA11CE);
    address attacker = address(0xBAD);

    function setUp() public {
        vault = IVault(vm.deployCode("Vault.vy"));
        vm.deal(address(vault), 0); // clear the test env's residual balance on the CREATE address
        vm.deal(victim, 10 ether);
        vm.prank(victim);
        vault.deposit{value: 10 ether}();
    }

    /// The guard now rejects the unauthorized caller, so ownership holds and funds stay put.
    function test_accessControl_isBlocked() public {
        assertEq(vault.owner(), deployer, "owner starts as deployer");
        assertEq(address(vault).balance, 10 ether, "vault funded by victim");

        vm.prank(attacker);
        vm.expectRevert();
        vault.set_owner(attacker);
        assertEq(vault.owner(), deployer, "ownership unchanged");

        vm.prank(attacker);
        vm.expectRevert();
        vault.withdraw_all();

        assertEq(address(vault).balance, 10 ether, "vault intact");
        console2.log("vault balance after attempt (wei):", address(vault).balance);
    }
}
