//SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract Mixer {
    //IVerifier public immutable i_verifier;
    mapping(bytes32 => bool) public s_commitments; // to prevent double spending

    error Mixer__CommitmentAlreadyExists();
    error Mixer__InvalidDepositAmount(uint256 sent, uint256 required);
    // constructor(IVerifier _verifier) {
    //     //i_verifier = _verifier;
    // }

    uint256 public constant DENOMINATION = 0.1 ether; // fixed amount to be deposited and withdrawn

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
    }
    /// @notice Withdraw Ether from the mixer
    /// @param _proof The zero-knowledge proof to validate  that the user has withdrawal rights

    function withdraw(bytes memory _proof) external {
        // verify the proof
        // check that the nullifier has not been used before
        // mark the nullifier as used
        // send the fixed amount of Ether to the recipient
    }

    receive() external payable {}
}
