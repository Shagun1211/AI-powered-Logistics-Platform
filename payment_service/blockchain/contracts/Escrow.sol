// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract Escrow {
    
    // ── State Variables ──
    address public platform;
    uint256 public platformFeePercent = 15;

    // ── Booking Structure ──
    struct Booking {
        address payable user;
        address payable driver;
        uint256 amount;
        bool isDelivered;
        bool isCancelled;
        bool isPaid;
    }

    // ── Storage ──
    mapping(string => Booking) public bookings;

    // ── Events ──
    event PaymentLocked(string bookingId, address user, uint256 amount);
    event PaymentReleased(string bookingId, address driver, uint256 amount);
    event BookingCancelled(string bookingId, address user, uint256 refund);

    // ── Constructor ──
    constructor() {
        platform = msg.sender;
    }

    // ── 1. Lock Payment ──
    function lockPayment(
        string memory bookingId,
        address payable driver
    ) external payable {
        require(msg.value > 0, "Amount must be greater than 0");
        require(bookings[bookingId].amount == 0, "Booking already exists");

        bookings[bookingId] = Booking({
            user: payable(msg.sender),
            driver: driver,
            amount: msg.value,
            isDelivered: false,
            isCancelled: false,
            isPaid: false
        });

        emit PaymentLocked(bookingId, msg.sender, msg.value);
    }

    // ── 2. Confirm Delivery & Release Payment ──
    function confirmDelivery(string memory bookingId) external {
        Booking storage booking = bookings[bookingId];

        require(msg.sender == booking.user, "Only user can confirm delivery");
        require(!booking.isDelivered, "Already delivered");
        require(!booking.isCancelled, "Booking cancelled");

        booking.isDelivered = true;
        booking.isPaid = true;

        // Calculate fees
        uint256 platformFee = (booking.amount * platformFeePercent) / 100;
        uint256 driverAmount = booking.amount - platformFee;

        // Transfer to driver
        booking.driver.transfer(driverAmount);

        // Transfer platform fee
        payable(platform).transfer(platformFee);

        emit PaymentReleased(bookingId, booking.driver, driverAmount);
    }

    // ── 3. Cancel Booking & Refund ──
    function cancelBooking(string memory bookingId) external {
        Booking storage booking = bookings[bookingId];

        require(msg.sender == booking.user, "Only user can cancel");
        require(!booking.isDelivered, "Already delivered");
        require(!booking.isCancelled, "Already cancelled");

        booking.isCancelled = true;

        // Refund user
        booking.user.transfer(booking.amount);

        emit BookingCancelled(bookingId, booking.user, booking.amount);
    }

    // ── 4. Get Booking Details ──
    function getBooking(string memory bookingId) external view returns (
        address user,
        address driver,
        uint256 amount,
        bool isDelivered,
        bool isCancelled,
        bool isPaid
    ) {
        Booking storage b = bookings[bookingId];
        return (
            b.user,
            b.driver,
            b.amount,
            b.isDelivered,
            b.isCancelled,
            b.isPaid
        );
    }
}