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
        //create commitment
        //make a deposit
    }

    /*//////////////////////////////////////////////////////////////
                            HELPER FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    function _getCommitment() internal {
        //use ffi to run scripts in the CLI to create a commitment
    }
}
