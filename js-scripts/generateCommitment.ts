import { Barretenberg, Fr } from "@aztec/bb.js"; // Barretenberg library and Field element class
import { ethers } from "ethers"; // Ethers.js for ABI encoding

export default async function generateCommitment(): Promise<string> {
  const bb = await Barretenberg.new(); // Initialize Barretenberg instance

  const nullifier = Fr.random(); // Generate a random nullifier
  const secret = Fr.random(); // Generate a random secret

  const commitment = await bb.poseidon2Hash([nullifier, secret]); // Compute the commitment
  const result = ethers.AbiCoder.defaultAbiCoder().encode(
    ["bytes32", "bytes32", "bytes32"],
    [commitment.toBuffer(), nullifier.toBuffer(), secret.toBuffer()],
  );
  return result; // Return the ABI-encoded commitment
}

(async () => {
  try {
    const commitment = await generateCommitment();
    process.stdout.write(commitment);
    process.exit(0);
  } catch (err) {
    console.error(err);
    process.exit(1);
  }
})();
