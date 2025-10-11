/**
 * @title PunkZ ERC20 Mixer
 * @notice This contract implements a zero-knowledge mixer using incremental Merkle trees.
 * @dev The original design and cryptographic structure are inspired by Tornado Cash:
 * https://github.com/tornadocash/tornado-core
 * @author Cosmin Marian
 * @notice Do not deploy this contract to mainnet or use for handling real funds.
 */
//SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Poseidon2, Field} from "@poseidon/src/Poseidon2.sol";
import {IncrementalMerkleTree} from "./IncrementalMerkleTree.sol";
import {IVerifier} from "./Verifier.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract ERC20Mixer is IncrementalMerkleTree, ReentrancyGuard {
    using SafeERC20 for IERC20;
    /*//////////////////////////////////////////////////////////////
                                VARIABLES
    //////////////////////////////////////////////////////////////*/

    IVerifier public immutable i_verifier;
    mapping(bytes32 => bool) public s_commitments; // to prevent double spending
    mapping(bytes32 => bool) public s_nullifierHashes; // to prevent double spending
    uint256 public immutable i_denomination; // fixed amount to be deposited and withdrawn
    IERC20 public immutable i_token; // the ERC20 token used for deposits and withdrawals
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/

    error ERC20Mixer__CommitmentAlreadyExists();
    error ERC20Mixer__InvalidDepositAmount(uint256 sent, uint256 required);
    error ERC20Mixer__UnknownRoot(bytes32 root);
    error ERC20Mixer__InvalidProof();
    error ERC20Mixer__TransferFailed();
    error ERC20Mixer__InvalidDenomination(uint256 denomination, uint256 required);
    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/

    event Deposit(bytes32 indexed commitment, uint32 leafIndex, uint256 timestamp);
    event Withdrawal(address indexed recipient, bytes32 indexed nullifierHash);
    /*//////////////////////////////////////////////////////////////
                               CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    constructor(IVerifier _verifier, uint32 _merkleTreeDepth, Poseidon2 _hasher, uint256 _denomination, address _token)
        IncrementalMerkleTree(_merkleTreeDepth, _hasher)
    {
        i_verifier = _verifier;
        //denomination checks. It should only allow 4 values: 0.1, 1, 10, 100 tokens with 18 decimals
        if (_denomination != 0.1 ether && _denomination != 1 ether && _denomination != 10 ether && _denomination != 100 ether) {
            revert ERC20Mixer__InvalidDenomination(_denomination, 0.1 ether);
        }
        i_denomination = _denomination;
        i_token = IERC20(_token);
    }
    /*//////////////////////////////////////////////////////////////
                                FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @notice Deposit tokens into the mixer
    /// @param _commitment The commitment to be added to the Merkle tree

    function deposit(bytes32 _commitment) external nonReentrant {
        // check that the commitment is not already in the tree
        if (s_commitments[_commitment]) {
            revert ERC20Mixer__CommitmentAlreadyExists();
        }
        // allow user to send eth and fixed amount
        if (i_token.balanceOf(msg.sender) < i_denomination) {
            revert ERC20Mixer__InvalidDepositAmount(i_token.balanceOf(msg.sender), i_denomination);
        }
        // transfer tokens from the sender to the mixer contract
        i_token.safeTransferFrom(msg.sender, address(this), i_denomination);
        // add the commitment to the on-chain incremental Merkle tree
        uint32 insertedIndex = _insert(_commitment);
        s_commitments[_commitment] = true;
        emit Deposit(_commitment, insertedIndex, block.timestamp);
    }
    /// @notice Withdraw tokens from the mixer
    /// @param _proof The zero-knowledge proof to validate  that the user has withdrawal rights
    /// @param _root The root of the Merkle tree at the time of withdrawal
    /// @param _nullifierHash The hash of the nullifier to prevent double spending
    /// @param _recipient The address to send the withdrawn tokens to

    function withdraw(bytes memory _proof, bytes32 _root, bytes32 _nullifierHash, address _recipient)
        external
        nonReentrant
    {
        //check that the root that was used in the proof matches the root on chain
        if (!_isKnownRoot(_root)) {
            revert ERC20Mixer__UnknownRoot(_root);
        }
        // verify the proof
        // check that the nullifier has not been used before
        if (s_nullifierHashes[_nullifierHash]) {
            revert ERC20Mixer__InvalidProof();
        }
        // mark the nullifier as used
        s_nullifierHashes[_nullifierHash] = true;
        // prepare the public inputs for the verifier
        bytes32[] memory publicInputs = new bytes32[](3);
        publicInputs[0] = bytes32(uint256(_root));
        publicInputs[1] = bytes32(uint256(_nullifierHash));
        publicInputs[2] = bytes32(uint256(uint160(_recipient)));
        if (!i_verifier.verify(_proof, publicInputs)) {
            revert ERC20Mixer__InvalidProof();
        }

        i_token.safeTransfer(_recipient, i_denomination);
        emit Withdrawal(_recipient, _nullifierHash);
    }

    receive() external payable {
        revert ERC20Mixer__TransferFailed();
    }
}
