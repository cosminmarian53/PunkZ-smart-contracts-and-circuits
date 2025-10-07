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
        mixer = new Mixer(verifier, 20, hasher);
    }

    function testMakeDepost() public {
        // Create a commitment by calling the external script
        (bytes32 _commitment,,) = _getCommitment();

        // Log the commitment for verification during testing
        console.log("Commitment from TS script:");
        console.logBytes32(_commitment);
        // Example usage (commented out for this lesson's focus)
        vm.expectEmit(true, false, false, true);
        emit Mixer.Deposit(_commitment, 0, block.timestamp);
        mixer.deposit{value: mixer.DENOMINATION()}(_commitment);
    }

    function testMakeWithdraw() public {
        // Create a commitment by calling the external script
        (bytes32 _commitment, bytes32 _nullifier, bytes32 _secret) = _getCommitment();
        // Log the commitment for verification during testing
        console.log("Commitment from TS script:");
        console.logBytes32(_commitment);
        // Example usage (commented out for this lesson's focus)
        vm.expectEmit(true, false, false, true);
        emit Mixer.Deposit(_commitment, 0, block.timestamp);
        mixer.deposit{value: mixer.DENOMINATION()}(_commitment);

        //create proof
        //bytes memory _proof = _getProof();
        //make withdrawal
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
}
