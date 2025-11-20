use aiken/collection/dict
use aiken/collection/list
use cardano/address.{Script}
use cardano/assets.{PolicyId, from_lovelace}
use cardano/transaction.{OutputReference, Transaction} as tx

use mocktail.{mock_utxo_ref, complete, mint, mock_policy_id, mocktail_tx, mock_tx_hash, mock_script_address, mock_script_hash, tx_in}


pub type Action {
  CheckMint
  CheckBurn
}
 
validator gift_card(token_name: ByteArray, utxo_ref: OutputReference) {
  spend(_d, _r, own_ref: OutputReference, transaction: Transaction) -> Bool {
    let Transaction { mint, inputs, .. } = transaction
 
    expect Some(own_input) =
      list.find(inputs, fn(input) { input.output_reference == own_ref })
 
    expect Script(policy_id) = own_input.output.address.payment_credential
 
    expect [Pair(asset_name, amount)] =
      mint
        |> assets.tokens(policy_id)
        |> dict.to_pairs()

    amount == -1 && asset_name == token_name
  }
 
  mint(rdmr: Action, policy_id: PolicyId, transaction: Transaction) -> Bool {
    let Transaction {inputs, mint, ..} = transaction

    expect [Pair(asset_name, amount)] = mint |> assets.tokens(policy_id) |> dict.to_pairs()
    
    when rdmr is {
      CheckMint -> {
        expect True =
            list.any(
                inputs,
                fn(input) {
                    input.output_reference == utxo_ref
                }
            )
        
        amount == 1 && asset_name == token_name
      }
      CheckBurn -> amount == -1 && asset_name == token_name
    }
  }
}


// TESTING


pub fn mock_token_name() -> ByteArray {
    "test token name"
}

fn mock_gift_card_tx_mint() -> Transaction {
  mocktail_tx()
    |> tx_in(
        True, 
        mock_tx_hash(0),
        0,
        from_lovelace(10_000_000),
        mock_script_address(0, None),
    )
    |> mint(True, 1, mock_policy_id(0), mock_token_name())
    |> complete()
}

fn mock_gift_card_tx_burn() -> Transaction {
  mocktail_tx()
    |> tx_in(
        True, 
        mock_tx_hash(0),
        0,
        from_lovelace(10_000_000),
        mock_script_address(0, None),
    )
    |> mint(True, -1, mock_policy_id(0), mock_token_name())
    |> complete()
}

fn mock_gift_card_tx_spend() -> Transaction {
  mocktail_tx()
    |> tx_in(
        True, 
        mock_tx_hash(0),
        0,
        from_lovelace(10_000_000),
        mock_script_address(0, None),
    )
    |> mint(True, -1, (mock_script_hash(0)), mock_token_name())
    |> complete()
}


test check_minting() {
    let redeemer = CheckMint

    gift_card.mint(
        mock_token_name(), 
        mock_utxo_ref(0,0),
        redeemer,
        mock_policy_id(0),
        mock_gift_card_tx_mint()
    )
}


test check_burning() {
    let redeemer = CheckBurn

    gift_card.mint(
        mock_token_name(), 
        mock_utxo_ref(0,0),
        redeemer,
        mock_policy_id(0),
        mock_gift_card_tx_burn()
    )
}


test spending() {
    let datum = None
    let rdmr = Void

    gift_card.spend(
        mock_token_name(), 
        mock_utxo_ref(0,0),
        datum,
        rdmr,
        mock_utxo_ref(0,0),
        mock_gift_card_tx_spend()
    )
}