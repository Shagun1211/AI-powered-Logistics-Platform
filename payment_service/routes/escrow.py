from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
from utils.blockchain import w3, escrow_contract, accounts
from web3.exceptions import ContractLogicError

router = APIRouter()


class LockPaymentModel(BaseModel):
    booking_id: str
    driver_address: str
    amount_eth: float 

class BookingActionModel(BaseModel):
    booking_id: str
    user_address: str


@router.post("/lock-payment")
async def lock_payment(data: LockPaymentModel):
    try:
        user_address = accounts[1]  
        amount_wei = w3.to_wei(data.amount_eth, "ether")

        tx = escrow_contract.functions.lockPayment(
            data.booking_id,
            data.driver_address
        ).transact({
            "from": user_address,
            "value": amount_wei,
            "gas": 300000
        })

        receipt = w3.eth.wait_for_transaction_receipt(tx)

        return {
            "success": True,
            "message": "Payment locked in escrow",
            "booking_id": data.booking_id,
            "amount_eth": data.amount_eth,
            "transaction_hash": receipt.transactionHash.hex()
        }

    except ContractLogicError as e:
        raise HTTPException(status_code=400, detail=str(e))
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/confirm-delivery")
async def confirm_delivery(data: BookingActionModel):
    try:
        tx = escrow_contract.functions.confirmDelivery(
            data.booking_id
        ).transact({
            "from": data.user_address,
            "gas": 300000
        })

        receipt = w3.eth.wait_for_transaction_receipt(tx)

        return {
            "success": True,
            "message": "Delivery confirmed & payment released to driver",
            "booking_id": data.booking_id,
            "transaction_hash": receipt.transactionHash.hex()
        }

    except ContractLogicError as e:
        raise HTTPException(status_code=400, detail=str(e))
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/cancel-booking")
async def cancel_booking(data: BookingActionModel):
    try:
        tx = escrow_contract.functions.cancelBooking(
            data.booking_id
        ).transact({
            "from": data.user_address,
            "gas": 300000
        })

        receipt = w3.eth.wait_for_transaction_receipt(tx)

        return {
            "success": True,
            "message": "Booking cancelled & refund processed",
            "booking_id": data.booking_id,
            "transaction_hash": receipt.transactionHash.hex()
        }

    except ContractLogicError as e:
        raise HTTPException(status_code=400, detail=str(e))
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/booking-status/{booking_id}")
async def get_booking_status(booking_id: str):
    try:
        result = escrow_contract.functions.getBooking(booking_id).call()

        return {
            "success": True,
            "booking_id": booking_id,
            "user": result[0],
            "driver": result[1],
            "amount_wei": result[2],
            "amount_eth": w3.from_wei(result[2], "ether"),
            "is_delivered": result[3],
            "is_cancelled": result[4],
            "is_paid": result[5]
        }

    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/status")
async def blockchain_status():
    try:
        connected = w3.is_connected()
        return {
            "success": True,
            "blockchain_connected": connected,
            "contract_address": escrow_contract.address,
            "latest_block": w3.eth.block_number
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))