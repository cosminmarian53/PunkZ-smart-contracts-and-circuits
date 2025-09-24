//SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract Mixer {
    /// @notice Deposit Ether into the mixer
    /// @param _commitment The commitment to be added to the Merkle tree
    function deposit(bytes32 _commitment) external payable {
        // check that the commitment is not already in the tree
        // allow user to send eth and fixed amount
        // add the commitment to the Merkle tree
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
