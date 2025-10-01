# ZK Mixer Project

- **Deposit**: Users can deposit ETH into the mixer to break the connection between depositor and withdrawer.
- **Withdraw**: Users will withdraw using a ZK proof (Noir – generated off-chain) of knowledge of their deposit.
- We will only allow users to deposit a fixed amount of ETH (0.001 ETH).

## The Anatomy of a Privacy-Preserving Withdrawal Proof

To enable a user to withdraw their Ether (ETH) from the ZK-mixer, they must generate a ZK proof. This proof, typically created off-chain using a framework like Noir, serves as evidence that they legitimately deposited funds. Specifically, the proof must convincingly establish two key facts:

1.  **Knowledge of a Secret**: The user possesses a unique secret that corresponds to a commitment (a leaf node) present within the Merkle tree that records all deposits made to the mixer.
2.  **Unique Nullifier Revelation**: The user is revealing a unique nullifier, also tied to their secret. This nullifier is used to prevent the same deposit from being withdrawn multiple times (double-spending).

Let's break down how these requirements translate into concrete inputs for our ZK circuit.

### Calculating the Commitment: The Foundation of Privacy

At the heart of the deposit is a **commitment**. This commitment is a cryptographic hash derived from two pieces of information supplied by the depositor:

-   A **secret**: A random, private value known only to the depositor.
-   A **nullifier**: Another random, private value, also chosen by the depositor.

The formula is essentially: `commitment = hash(secret, nullifier)`.

This calculated commitment is what gets inserted as a leaf into the mixer's Merkle tree of deposits.

### Proving Merkle Tree Membership: Is the Deposit Real?

The ZK proof must demonstrate that the commitment calculated from the user's private `secret` and `nullifier` actually exists within the deposit Merkle tree. This involves several components:

-   **Proposed Root (Public Input)**: The verifier (the smart contract) knows the current Merkle root of the deposit tree. The ZK proof must show that the user's commitment is part of a Merkle tree that correctly hashes up to this known `proposed_root`.
-   **Merkle Proof / Path (Private Input)**: To reconstruct the path from the user's commitment (a leaf) up to the Merkle root, the circuit needs the sibling hashes at each level of the tree. This collection of sibling hashes is known as the **Merkle proof** or **Merkle path**.
-   **Path Indices / Directions (Private Input)**: When reconstructing the Merkle root, the order of hashing matters (`hash(A, B)` vs. `hash(B, A)`). We provide this directional information as an array of booleans, indicating if the current node is a left child (e.g., has an even index).

### Nullifier Verification: Preventing Double Spending

To ensure a deposit cannot be withdrawn multiple times, we use the nullifier.

-   **Nullifier (Private Input)**: The `nullifier` itself is a private value used in calculating the commitment.
-   **Nullifier Hash (Public Input)**: When a user withdraws, a hash of their nullifier (the `nullifier_hash`) is made public and recorded by the smart contract. The ZK circuit must prove that the private `nullifier` it used correctly hashes to this publicly declared `nullifier_hash`. The smart contract will check its list of revealed `nullifier_hash` values to ensure this one hasn't been used before.

### Summarizing the Circuit Inputs

Based on this derivation, we can now clearly define the inputs to our ZK-SNARK circuit:

#### Private Inputs (Known only to the Prover)

-   `secret`: The unique, private value chosen by the depositor.
-   `nullifier`: The second unique, private value chosen by the depositor.
-   `merkle_proof`: The set of sibling hashes from the Merkle tree required to reconstruct the path to the root.
-   `path_indices`: An array of booleans indicating the hashing order at each level of the Merkle proof reconstruction.

#### Public Inputs (Known to both Prover and Verifier)

-   `proposed_root`: The Merkle root of the deposit tree against which the proof is verified.
-   `nullifier_hash`: The publicly revealed hash of the user's private `nullifier`, used to mark the deposit as spent.
