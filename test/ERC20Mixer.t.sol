//SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC20Mixer} from "src/ERC20Mixer.sol";
import {HonkVerifier} from "src/Verifier.sol";
import {IncrementalMerkleTree, Poseidon2} from "src/IncrementalMerkleTree.sol";
import {Test, console} from "forge-std/Test.sol";
import {MockERC20} from "./mocks/MockERC20.sol";

contract ERC20MixerTest is Test {
    ERC20Mixer public mixer;
    HonkVerifier public verifier;
    Poseidon2 public hasher;
    MockERC20 public mockDAI;
    address public recipient = makeAddr("recipient");
    uint256 public constant DENOMINATION = 0.1 ether;

    function setUp() public {
        verifier = new HonkVerifier();
        hasher = new Poseidon2();
        mockDAI = new MockERC20();
        mixer = new ERC20Mixer(verifier, 20, hasher, DENOMINATION, address(mockDAI));

        // Mint tokens to this test contract, which will be the depositor.
        mockDAI.mint(address(this), 1 ether);

        // The depositor (this contract) must approve the mixer to transfer tokens on its behalf.
        vm.prank(address(this));
        mockDAI.approve(address(mixer), DENOMINATION * 2);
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

        uint256 initialMixerBalance = mockDAI.balanceOf(address(mixer));
        assertEq(initialMixerBalance, 0);

        vm.expectEmit(true, false, false, true);
        emit ERC20Mixer.Deposit(_commitment, 0, block.timestamp);
        mixer.deposit(_commitment);

        uint256 finalMixerBalance = mockDAI.balanceOf(address(mixer));
        assertEq(finalMixerBalance, DENOMINATION);
    }

    function testMakeWithdrawal() public {
        // 1. Deposit
        (bytes32 _commitment, bytes32 _nullifier, bytes32 _secret) = _getCommitment();
        mixer.deposit(_commitment);

        // 2. Prepare for withdrawal
        bytes32[] memory leaves = new bytes32[](1);
        leaves[0] = _commitment;
        (bytes memory _proof, bytes32[] memory _publicInputs) = _getProof(_nullifier, _secret, recipient, leaves);

        // 3. Verify proof off-chain (optional sanity check)
        assertTrue(verifier.verify(_proof, _publicInputs));

        // 4. Execute withdrawal and check balances
        assertEq(mockDAI.balanceOf(recipient), 0);
        assertEq(mockDAI.balanceOf(address(mixer)), DENOMINATION);

        // The recipient from the proof is encoded in the public inputs
        address proofRecipient = address(uint160(uint256(_publicInputs[2])));
        mixer.withdraw(_proof, _publicInputs[0], _publicInputs[1], payable(proofRecipient));

        assertEq(mockDAI.balanceOf(recipient), DENOMINATION);
        assertEq(mockDAI.balanceOf(address(mixer)), 0);
    }

    function testAnotherAddressSendProof() public {
        // 1. Make a deposit
        (bytes32 _commitment, bytes32 _nullifier, bytes32 _secret) = _getCommitment();
        mixer.deposit(_commitment);

        // 2. Create a proof for the original recipient
        bytes32[] memory leaves = new bytes32[](1);
        leaves[0] = _commitment;
        (bytes memory _proof, bytes32[] memory _publicInputs) = _getProof(_nullifier, _secret, recipient, leaves);

        // 3. Attacker tries to use the proof for their own address
        address attacker = makeAddr("attacker");
        vm.prank(attacker);

        // Expect the withdrawal to revert because the recipient in the proof (_publicInputs[2])
        // does not match the recipient passed to the withdraw function (attacker_address).
        vm.expectRevert();
        mixer.withdraw(_proof, _publicInputs[0], _publicInputs[1], payable(attacker));
    }

    function testRevertIfDenominationIsNotCorrectlySet() public {
        vm.expectRevert();
        new ERC20Mixer(verifier, 20, hasher, 0.5 ether, address(mockDAI));
    }
    /* ////////////////////////////////////////////////////////////////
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
