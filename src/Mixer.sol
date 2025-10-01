//SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Poseidon2, Field} from "@poseidon/src/Poseidon2.sol";

import {IncrementalMerkleTree} from "./IncrementalMerkleTree.sol";
//import {IVerifier} from "./Verifier.sol";

contract Mixer is IncrementalMerkleTree {
    /*//////////////////////////////////////////////////////////////
                                VARIABLES
    //////////////////////////////////////////////////////////////*/
    //IVerifier public immutable i_verifier;
    mapping(bytes32 => bool) public s_commitments; // to prevent double spending
    mapping(bytes32 => bool) public s_nullifierHashes; // to prevent double spending
    uint256 public constant DENOMINATION = 0.1 ether; // fixed amount to be deposited and withdrawn
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/

    error Mixer__CommitmentAlreadyExists();
    error Mixer__InvalidDepositAmount(uint256 sent, uint256 required);
    error Mixer__UnknownRoot(bytes32 root);

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/
    event Deposit(bytes32 indexed commitment, uint32 leafIndex, uint256 timestamp);

    /*//////////////////////////////////////////////////////////////
                               CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/
    constructor( /*IVerifier _verifier*/ uint32 _merkleTreeDepth, Poseidon2 _hasher)
        IncrementalMerkleTree(_merkleTreeDepth, _hasher)
    {
        //i_verifier = _verifier;
    }
    /*//////////////////////////////////////////////////////////////
                                FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @notice Deposit Ether into the mixer
    /// @param _commitment The commitment to be added to the Merkle tree

    function deposit(bytes32 _commitment) external payable {
        // check that the commitment is not already in the tree
        if (s_commitments[_commitment]) {
            revert Mixer__CommitmentAlreadyExists();
        }
        // allow user to send eth and fixed amount
        if (msg.value != DENOMINATION) {
            revert Mixer__InvalidDepositAmount(msg.value, DENOMINATION);
        }
        // add the commitment to the on-chain incremental Merkle tree
        uint32 insertedIndex = _insert(_commitment);
        s_commitments[_commitment] = true;
        emit Deposit(_commitment, insertedIndex, block.timestamp);
    }

    /// @notice Withdraw Ether from the mixer
    /// @param _proof The zero-knowledge proof to validate  that the user has withdrawal rights

    function withdraw(bytes memory _proof, bytes32 _root,bytes32 _nullifierHash) external {
        //check that the root that was used in the proof matches the root on chain
        if (_root != s_root) {
            revert Mixer__UnknownRoot(_root);
        }
        // verify the proof
        // check that the nullifier has not been used before
        // mark the nullifier as 
        s_nullifierHashes[_nullifierHash] = true;
        // send the fixed amount of Ether to the recipient
    }

    receive() external payable {}
}
