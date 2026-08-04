from web3 import Web3
import json
import os

# ── Connect to Local Blockchain ──
w3 = Web3(Web3.HTTPProvider("http://127.0.0.1:8545"))

# ── Contract Address (copied from deployment) ──
CONTRACT_ADDRESS = "0x5FbDB2315678afecb367f032d93F642f64180aa3"

# ── Load Contract ABI ──
ABI_PATH = os.path.join(
    os.path.dirname(__file__),
    "../blockchain/artifacts/contracts/Escrow.sol/Escrow.json"
)

with open(ABI_PATH) as f:
    contract_json = json.load(f)
    CONTRACT_ABI = contract_json["abi"]

# ── Initialize Contract ──
escrow_contract = w3.eth.contract(
    address=CONTRACT_ADDRESS,
    abi=CONTRACT_ABI
)

# ── Test Accounts (from hardhat node) ──
# Account 0 = Platform
# Account 1 = User
# Account 2 = Driver
accounts = w3.eth.accounts

def get_connection_status():
    return w3.is_connected()

print(f"✅ Blockchain Connected: {w3.is_connected()}")
print(f"📋 Contract Address: {CONTRACT_ADDRESS}")