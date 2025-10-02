use poseidon::poseidon2::Poseidon2;

pub fn compute_merkle_root(leaf: Field, merkle_proof: [Field; 20], is_even: [bool; 20]) -> Field {
    //store 
    let mut current_hash: Field = leaf;
    //increment through the levels
    for i in 0..20 {
        let(left,right) = if is_even[i] {
            (current_hash, merkle_proof[i])
        } else {
            (merkle_proof[i], current_hash)
        };
        current_hash = Poseidon2::hash([left, right], 2);
    }
    current_hash
}
