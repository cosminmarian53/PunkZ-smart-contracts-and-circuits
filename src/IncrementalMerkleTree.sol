//SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract IncrementalMerkleTree {
    uint32 public immutable i_depth;

    // Custom errors for depth validation
    error IncrementalMerkleTree_DepthShouldBeGreaterThanZero();
    error IncrementalMerkleTree_DepthShouldBeLessThan32();

    constructor(uint32 _depth) {
        // Validation 1: Depth must be greater than 0
        if (_depth == 0) {
            revert IncrementalMerkleTree_DepthShouldBeGreaterThanZero();
        }

        // Validation 2: Depth should be less than 32
        if (_depth >= 32) {
            revert IncrementalMerkleTree_DepthShouldBeLessThan32();
        }

        i_depth = _depth;

        // Further initialization logic for the tree will follow here.
    }

    function _insert(bytes32 _leaf) internal {
        // ... (insertion logic)
    }
}
