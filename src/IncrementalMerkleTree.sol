//SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Poseidon2, Field} from "@poseidon/src/Poseidon2.sol";

contract IncrementalMerkleTree {
    uint256 public constant FIELD_SIZE = 21888242871839275222246405745257275088548364400416034343698204186575808495617;
    // the "zero" element is the default value for the Merkle tree, it is used to fill in empty nodes keccak256("punkz") % FIELD_SIZE
    bytes32 public constant ZERO_ELEMENT = bytes32(0x0d823319708ab99ec915efd4f7e03d11ca1790918e8f04cd14100aceca2aa9ff);
    Poseidon2 public immutable i_hasher;
    uint32 public immutable i_depth;
    mapping(uint32 => bytes32) public s_root;
    uint32 public constant ROOT_HISTORY_SIZE = 30;
    uint32 public s_currentRootIndex = 0;

    uint32 public s_nextLeafIndex = 0; // the index of the next leaf to be inserted
    mapping(uint32 => bytes32) public s_cachedSubtrees; // mapping of subtree roots at each level
    // Custom errors for depth validation

    error IncrementalMerkleTree_DepthShouldBeGreaterThanZero();
    error IncrementalMerkleTree_DepthShouldBeLessThan32();
    error IncrementalMerkleTree_LevelOutOfBounds();
    error IncrementalMerkleTree_MerkleTreeFull();

    constructor(uint32 _depth, Poseidon2 _hasher) {
        // Validation 1: Depth must be greater than 0
        if (_depth == 0) {
            revert IncrementalMerkleTree_DepthShouldBeGreaterThanZero();
        }

        // Validation 2: Depth should be less than 32
        if (_depth >= 32) {
            revert IncrementalMerkleTree_DepthShouldBeLessThan32();
        }

        i_depth = _depth;
        i_hasher = _hasher;
        // Further initialization logic for the tree will follow here.
        s_root[0] = zeros(_depth);
    }

    function _insert(bytes32 _leaf) internal returns (uint32) {
        // add the leaf to the incremental merkle tree
        uint32 index = s_nextLeafIndex;
        if (index == 2 ** i_depth) {
            revert IncrementalMerkleTree_MerkleTreeFull();
        }
        //check the index of the leaf is within the depth of the tree
        // check index parity
        // if even, the leaf is on the left
        // store the result as a cached subtree
        // if odd, the leaf is on the right
        //do this all the way up the tree
        uint32 currentIndex = index;
        bytes32 currentHash = _leaf;
        bytes32 left;
        bytes32 right;
        for (uint32 i = 0; i < i_depth; i++) {
            if (index % 2 == 0) {
                //left
                left = currentHash;
                right = zeros(i);
                s_cachedSubtrees[i] = currentHash;
            } else {
                //right
                left = s_cachedSubtrees[i];
                right = currentHash;
            }
            currentHash = Field.toBytes32(i_hasher.hash_2(Field.toField(left), Field.toField(right)));
            currentIndex = currentIndex / 2;
        }
        //store the root in storage
        uint32 newRootIndex = (s_currentRootIndex + 1) % ROOT_HISTORY_SIZE;
        s_currentRootIndex = newRootIndex;
        s_root[newRootIndex] = currentHash;
        //increment the next leaf index
        s_nextLeafIndex = index + 1;
        return index;
    }

    function _isKnownRoot(bytes32 _root) internal view returns (bool) {
        if (_root == bytes32(0)) {
            return false;
        }
        uint32 _currentRootIndex = s_currentRootIndex;
        uint32 counter = _currentRootIndex;
        //check if the root is in the history of roots
        do {
            if (s_root[counter] == _root) {
                return true;
            }
            if (counter == 0) {
                counter = ROOT_HISTORY_SIZE;
            }
            counter--;
        } while (counter != _currentRootIndex);
        return false;
    }

    function zeros(uint32 i) public pure returns (bytes32) {
        if (i == 0) return ZERO_ELEMENT;
        else if (i == 1) return bytes32(0x0c349720f0f33bd3371e99f124177cc0ad58608c9af408f6d1f9f891959a6c10);
        else if (i == 2) return bytes32(0x07a1011621f2fe8c6dcb1fea094cb11872f95008de85169ea5027d7248a9cd02);
        else if (i == 3) return bytes32(0x18bfaa431eb59542d3957eafd0c13686668027dd1084cdd9e25b00b256221971);
        else if (i == 4) return bytes32(0x182462beecffe2c2922057ffee02eb9f727249c2908d102d2560ecf016bf8b1e);
        else if (i == 5) return bytes32(0x02ef5153424c41447abdb899223d37c5249064b250c4a5f4ed43ccddfb77d94c);
        else if (i == 6) return bytes32(0x12cd8cda99625d25a85f9c729a1dc179511b0bd3ad99e5407cc4ef2e58eda1f0);
        else if (i == 7) return bytes32(0x19e4702ab237f22b9ce27721d64b3ef18c0e63dc55b45d74a44c1fd62ce7c461);
        else if (i == 8) return bytes32(0x0774d590ab05916dca1a0c04b905d9a80a6c4d71573f40347aba8f7ef74a79a6);
        else if (i == 9) return bytes32(0x2be54b98cd313d1cd0320dace593e5e83561b8fc1733ca04882ec4b2f2120372);
        else if (i == 10) return bytes32(0x1221edee263f0e74e541d32e8d762c45bc039d3bc8791c049a2c015acbd6a5bf);
        else if (i == 11) return bytes32(0x121aed3fa488f6fc55baa363ba3d31356b769160404eee7098be849a142dc391);
        else if (i == 12) return bytes32(0x1575aa216f6b4bf325013d9fb573cf3e53dcfc48451e236c707ba22266e1de8e);
        else if (i == 13) return bytes32(0x128691973e0b5ad3f9f0fb16610c24b54bd0c52e58fbf1b35d17e19f6dbbe8eb);
        else if (i == 14) return bytes32(0x2cdb20790414e34f926c9f9c8ffc952c9e644a275c40168322f2e76e484752d6);
        else if (i == 15) return bytes32(0x2f83a28faa3ec355a6472319a1071f654586572e9ffc7c3465c2f9ca040f789f);
        else if (i == 17) return bytes32(0x065bc33c5b32141c87cdb3415b1b62cd6f3568e18989250d3f6b3b665b0fbb07);
        else if (i == 18) return bytes32(0x0901cf7f50544d20ae95e7b3968b985ecc899e97ac9a65ba0f47caf233e29694);
        else if (i == 19) return bytes32(0x0547c3d5bed2aa1e305e94e168a21994af11ec7a6c6ea18e76434874868cc0ac);
        else if (i == 20) return bytes32(0x11c5a126cb722ddecc2936cba638e935caef1a391d60edd1cda3b62a09a8098f);
        else if (i == 21) return bytes32(0x2a90b21b1bd634d54f753db8612d3b05ad680424fbb32b346ae4fbca37b8aa5e);
        else if (i == 22) return bytes32(0x2c72833140957d3f0511957ac30aadb3013210d4ff3e4510ee2f403b5855b3c0);
        else if (i == 23) return bytes32(0x0f26b8b13b2aff8fd4e8e4c745cecbff3c7c4ae8a404d04ca1404461e154a795);
        else if (i == 24) return bytes32(0x0b9d9d87fbabdd43660ab40dcdc52fc087973f04c507c970ddb09beed7ddf749);
        else if (i == 25) return bytes32(0x2cedf864a8d7184f59ba5d65209397f98968f261f7b817b3a01e6e9e81fb0856);
        else if (i == 26) return bytes32(0x11150742d0b0e5277a05cd30ab00f9076e2c48c91797a3055a6e45d35d335a1b);
        else if (i == 27) return bytes32(0x2a94d0163719a66cdf16e1c86daf1e173c01e3b5929e7903be77c7d4e233df7c);
        else if (i == 28) return bytes32(0x149c1891fe0053ba55ee054fae909b364fb82c3af584910e46014b4c41340f9f);
        else if (i == 29) return bytes32(0x2351335e46ae980325e2b0ab0dedada86f81efd3e6c99f4b4635821a814e24ec);
        else if (i == 30) return bytes32(0x15424714f305b9087e692d818136b1f3235fdedc8103727421d13f45c1fadb02);
        else if (i == 31) return bytes32(0x2dbd23917535b34089c08d60a8f60224a79dba7536c56f88b86ec8fa11c1605b);
        else revert IncrementalMerkleTree_LevelOutOfBounds();
    }
    //bytes32(uint256(keccak256("punkz")) % 21888242871839275222246405745277275088548364400416034343698204186575808495617)
}
