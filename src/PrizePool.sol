// SPDX-License-Identifier: MIT
pragma solidity ^0.8.39;

/**
 * @title  A simple PrizePool contract
 * @author 14metehan53
 * @notice This contract is for creating a sample PrizePool
 * @dev    Implements Chainlink VRFv2.5
 */
contract PrizePool {
    uint256 private immutable i_entranceFee;

    constructor(uint256 entranceFee) {
        i_entranceFee = entranceFee;
    }

    function joinPool() public payable {}

    function pickWinner() public {}

    /**
     * Getter Functions
     */
    function getEntranceFee() external view returns(uint256) {
        return i_entranceFee;
    }
}