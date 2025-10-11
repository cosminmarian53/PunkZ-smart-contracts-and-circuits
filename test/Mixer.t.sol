//SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Mixer} from "src/Mixer.sol";
import {HonkVerifier} from "src/Verifier.sol";
import {IncrementalMerkleTree, Poseidon2} from "src/IncrementalMerkleTree.sol";
import {Test, console} from "forge-std/Test.sol";

contract MixerTest is Test {
    Mixer public mixer;
    HonkVerifier public verifier;
    Poseidon2 public hasher;

    address public recipient = makeAddr("recipient");

    function setUp() public {
        verifier = new HonkVerifier();
        hasher = new Poseidon2();
        mixer = new Mixer(verifier, 20, hasher, 0.1 ether);
    }
    /*//////////////////////////////////////////////////////////////
                                  TESTS
    //////////////////////////////////////////////////////////////*/

    function testMakeDepost() public {
        // Create a commitment by calling the external script
        (bytes32 _commitment,,) = _getCommitment();

        // Log the commitment for verification during testing
        console.log("Commitment from TS script:");
        console.logBytes32(_commitment);
        // Example usage (commented out for this lesson's focus)
        vm.expectEmit(true, false, false, true);
        emit Mixer.Deposit(_commitment, 0, block.timestamp);
        mixer.deposit{value: mixer.i_denomination()}(_commitment);
    }

    function testMakeWithdrawal() public {
        // make a deposit
        (bytes32 _commitment, bytes32 _nullifier, bytes32 _secret) = _getCommitment();
        console.log("Commitment: ");
        console.logBytes32(_commitment);
        vm.expectEmit(true, false, false, true);
        emit Mixer.Deposit(_commitment, 0, block.timestamp);
        mixer.deposit{value: mixer.i_denomination()}(_commitment);

        bytes32[] memory leaves = new bytes32[](1);
        leaves[0] = _commitment;
        // create a proof
        (bytes memory _proof, bytes32[] memory _publicInputs) = _getProof(_nullifier, _secret, recipient, leaves);
        assertTrue(verifier.verify(_proof, _publicInputs));
        // make a withdrawal
        assertEq(recipient.balance, 0);
        assertEq(address(mixer).balance, mixer.i_denomination());
        mixer.withdraw(_proof, _publicInputs[0], _publicInputs[1], payable(address(uint160(uint256(_publicInputs[2])))));
        assertEq(recipient.balance, mixer.i_denomination());
        assertEq(address(mixer).balance, 0);
    }

    function testAnotherAddressSendProof() public {
        // 1. Make a deposit (by the original user/sender)
        (bytes32 _commitment, bytes32 _nullifier, bytes32 _secret) = _getCommitment();
        // For brevity, console logs and event emission are omitted here
        mixer.deposit{value: mixer.i_denomination()}(_commitment);

        // 2. Create a proof (for the original recipient)
        bytes32[] memory leaves = new bytes32[](1);
        leaves[0] = _commitment;
        // 'recipient' here is the original intended recipient (e.g., user.address)
        // for whom the proof is generated.
        (bytes memory _proof, bytes32[] memory _publicInputs) = _getProof(_nullifier, _secret, recipient, leaves);

        // Optional: Verify the proof is initially valid against its own public inputs
        assertTrue(verifier.verify(_proof, _publicInputs));

        // 3. Make a withdrawal - Attacker tries to use the proof for their own address
        address attacker_address = makeAddr("attacker"); // Create a new attacker address
        vm.prank(attacker_address); // Simulate the call coming from the attacker

        // Expect the withdrawal to revert
        // _publicInputs[0] is root, _publicInputs[1] is nullifierHash
        // The last argument is the recipient address for the withdrawal
        vm.expectRevert(); // General revert expectation
        mixer.withdraw(_proof, _publicInputs[0], _publicInputs[1], payable(attacker_address));
    }

    function testDenominationRevertsIfSetWithIncorrectValues() public {
        vm.expectRevert();
        new Mixer(verifier, 20, hasher, 0.2 ether);
        vm.expectRevert();
        new Mixer(verifier, 20, hasher, 5 ether);
        vm.expectRevert();
        new Mixer(verifier, 20, hasher, 50 ether);
        vm.expectRevert();
        new Mixer(verifier, 20, hasher, 200 ether);
    }

    /*//////////////////////////////////////////////////////////////
                            HELPER FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function _getCommitment() internal returns (bytes32 _commitment, bytes32 _nullifier, bytes32 _secret) {
        string[] memory inputs = new string[](3);
        inputs[0] = "npx";
        inputs[1] = "tsx";
        inputs[2] = "js-scripts/generateCommitment.ts";
        //use ffi to run scripts in the CLI to create a commitment
        bytes memory result = vm.ffi(inputs);
        //ABI Decode the result
        (_commitment, _nullifier, _secret) = abi.decode(result, (bytes32, bytes32, bytes32));
    }

    function _getProof(bytes32 _nullifier, bytes32 _secret, address _recipient, bytes32[] memory leaves)
        internal
        returns (bytes memory proof, bytes32[] memory publicInputs)
    {
        string[] memory inputs = new string[](6 + leaves.length);
        inputs[0] = "npx";
        inputs[1] = "tsx";
        inputs[2] = "js-scripts/generateProof.ts"; // change folder name?
        inputs[3] = vm.toString(_nullifier);
        inputs[4] = vm.toString(_secret);
        inputs[5] = vm.toString(bytes32(uint256(uint160(_recipient))));

        for (uint256 i = 0; i < leaves.length; i++) {
            inputs[6 + i] = vm.toString(leaves[i]);
        }

        bytes memory result = vm.ffi(inputs);
        (proof, publicInputs) = abi.decode(result, (bytes, bytes32[]));
    }
}
