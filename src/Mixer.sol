/**
 * @title PunkZ Mixer
 * @notice This contract implements a zero-knowledge mixer using incremental Merkle trees.
 * @dev The original design and cryptographic structure are inspired by Tornado Cash:
 * https://github.com/tornadocash/tornado-core
 * @author Cosmin Marian
 * @notice Do not deploy this contract to mainnet or use for handling real funds.
 */
//SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Poseidon2, Field} from "@poseidon/src/Poseidon2.sol";

import {IncrementalMerkleTree} from "./IncrementalMerkleTree.sol";
import {IVerifier} from "./Verifier.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract Mixer is IncrementalMerkleTree, ReentrancyGuard {
    /*//////////////////////////////////////////////////////////////
                                VARIABLES
    //////////////////////////////////////////////////////////////*/
    IVerifier public immutable i_verifier;
    mapping(bytes32 => bool) public s_commitments; // to prevent double spending
    mapping(bytes32 => bool) public s_nullifierHashes; // to prevent double spending
    uint256 public immutable i_denomination; // fixed amount to be deposited and withdrawn
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/

    error Mixer__CommitmentAlreadyExists();
    error Mixer__InvalidDepositAmount(uint256 sent, uint256 required);
    error Mixer__UnknownRoot(bytes32 root);
    error Mixer__InvalidProof();
    error Mixer__InvalidDenomination(uint256 denomination, uint256 required);
    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/

    event Deposit(bytes32 indexed commitment, uint32 leafIndex, uint256 timestamp);
    event Withdrawal(address indexed recipient, bytes32 indexed nullifierHash);
    /*//////////////////////////////////////////////////////////////
                               CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    constructor(IVerifier _verifier, uint32 _merkleTreeDepth, Poseidon2 _hasher, uint256 _denomination)
        IncrementalMerkleTree(_merkleTreeDepth, _hasher)
    {
        i_verifier = _verifier;
        //_denomination should only allow 4 values: 0.1, 1, 10, 100 ether
        if (_denomination != 0.1 ether && _denomination != 1 ether && _denomination != 10 ether && _denomination != 100 ether) {
            revert Mixer__InvalidDenomination(_denomination, 0.1 ether);
        }
        i_denomination = _denomination;
    }
    /*//////////////////////////////////////////////////////////////
                                FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @notice Deposit Ether into the mixer
    /// @param _commitment The commitment to be added to the Merkle tree

    function deposit(bytes32 _commitment) external payable nonReentrant {
        // check that the commitment is not already in the tree
        if (s_commitments[_commitment]) {
            revert Mixer__CommitmentAlreadyExists();
        }
        // allow user to send eth and fixed amount
        if (msg.value != i_denomination) {
            revert Mixer__InvalidDepositAmount(msg.value, i_denomination);
        }
        // add the commitment to the on-chain incremental Merkle tree
        uint32 insertedIndex = _insert(_commitment);
        s_commitments[_commitment] = true;
        emit Deposit(_commitment, insertedIndex, block.timestamp);
    }

    /// @notice Withdraw Ether from the mixer
    /// @param _proof The zero-knowledge proof to validate  that the user has withdrawal rights
    /// @param _root The root of the Merkle tree at the time of the deposit
    /// @param _nullifierHash The hash of the nullifier to prevent double spending
    /// @param _recipient The address to send the withdrawn Ether to
    function withdraw(bytes memory _proof, bytes32 _root, bytes32 _nullifierHash, address _recipient)
        external
        nonReentrant
    {
        //check that the root that was used in the proof matches the root on chain
        if (!_isKnownRoot(_root)) {
            revert Mixer__UnknownRoot(_root);
        }
        // verify the proof
        // check that the nullifier has not been used before
        // mark the nullifier as
        s_nullifierHashes[_nullifierHash] = true;
        // send the fixed amount of Ether to the recipient
        bytes32[] memory publicInputs = new bytes32[](3);
        publicInputs[0] = _root;
        publicInputs[1] = _nullifierHash;
        publicInputs[2] = bytes32(uint256(uint160(_recipient)));
        if (!i_verifier.verify(_proof, publicInputs)) {
            revert Mixer__InvalidProof();
        }
        (bool success,) = payable(_recipient).call{value: i_denomination}("");
        require(success, "Transfer failed.");

        emit Withdrawal(_recipient, _nullifierHash);
    }

    receive() external payable {}
}
