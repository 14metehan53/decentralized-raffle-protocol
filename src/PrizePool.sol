// SPDX-License-Identifier: MIT
pragma solidity ^0.8.39;

/**
 * @title  A simple PrizePool contract
 * @author 14metehan53
 * @notice This contract is for creating a sample PrizePool
 * @dev    Implements Chainlink VRFv2.5
 */
contract PrizePool {
    /* Errors */
    error PrizePool__InsufficientTicketFee();

    uint256 private immutable i_entranceFee;
    address payable[] private s_participants;

    /* Events */
    event ParticipantJoined(address indexed participant);

    constructor(uint256 entranceFee) {
        i_entranceFee = entranceFee;
    }

    function joinPool() public payable {
        if(msg.value < i_entranceFee) {
            revert PrizePool__InsufficientTicketFee();
        }
        s_participants.push(payable(msg.sender));
        emit ParticipantJoined(msg.sender);
    }

    function pickWinner() public {}

    /**
     * Getter Functions
     */
    function getEntranceFee() external view returns(uint256) {
        return i_entranceFee;
    }
}