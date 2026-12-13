// SPDX-License-Identifier: MIT
pragma solidity ^0.8.39;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

/**
 * @title  A simple PrizePool contract
 * @author 14metehan53
 * @notice This contract is for creating a sample PrizePool
 * @dev    Implements Chainlink VRFv2.5
 */
contract PrizePool is VRFConsumerBaseV2Plus {
    /* Type Declarations */
    enum PrizeState {
        OPEN,
        CALCULATING
    }

    /* State Variables */
    uint16 private constant REQUEST_CONFIRMATIONS = 3;
    uint32 private constant NUM_WORDS = 1;
    uint256 private immutable i_entranceFee;
    uint256 private immutable i_interval;
    bytes32 private immutable i_keyHash;
    uint256 private immutable i_subscriptionId;
    uint32 private immutable i_callbackGasLimit;
    address payable[] private s_participants;
    uint256 private s_lastTimeStamp;
    address private s_recentWinner;
    PrizeState private s_prizeState;

    /* Events */
    event ParticipantJoined(address indexed participant);
    event WinnerSelected(address indexed winner);
    event RandomnessRequested(uint256 indexed requestId);

    /* Errors */
    error PrizePool__InsufficientTicketFee();
    error PrizePool__TransferFailed();
    error PrizePool__PrizeNotOpen();
    error PrizePool__UpkeepNotNeeded(uint256 balance, uint256 participantsLength, uint256 prizeState);

    constructor(
        uint256 entranceFee,
        uint256 interval,
        address vrfCoordinator,
        bytes32 gasLane,
        uint256 subscriptionId,
        uint32 callbackGasLimit
    ) VRFConsumerBaseV2Plus(vrfCoordinator) {
        i_entranceFee = entranceFee;
        i_interval = interval;
        i_keyHash = gasLane;
        i_subscriptionId = subscriptionId;
        i_callbackGasLimit = callbackGasLimit;

        s_lastTimeStamp = block.timestamp;
        s_prizeState = PrizeState.OPEN;
    }

    function joinPool() external payable {
        if (msg.value < i_entranceFee) {
            revert PrizePool__InsufficientTicketFee();
        }

        if (s_prizeState != PrizeState.OPEN) revert PrizePool__PrizeNotOpen();

        s_participants.push(payable(msg.sender));
        emit ParticipantJoined(msg.sender);
    }

    function checkUpkeep(
        bytes memory /* checkData */
    )
        public
        view
        returns (
            bool upkeepNeeded,
            bytes memory /* performData */
        )
    {
        bool timeHasPassed = ((block.timestamp - s_lastTimeStamp) >= i_interval);
        bool isOpen = s_prizeState == PrizeState.OPEN;
        bool hasBalance = address(this).balance > 0;
        bool hasParticipants = s_participants.length > 0;

        upkeepNeeded = timeHasPassed && isOpen && hasBalance && hasParticipants;

        return (upkeepNeeded, "");
    }

    function performUpkeep(
        bytes calldata /* performData */
    )
        external
    {
        (bool upkeepNeeded,) = checkUpkeep("");
        if (!upkeepNeeded) {
            revert PrizePool__UpkeepNotNeeded(address(this).balance, s_participants.length, uint256(s_prizeState));
        }

        s_prizeState = PrizeState.CALCULATING;

        VRFV2PlusClient.RandomWordsRequest memory request = VRFV2PlusClient.RandomWordsRequest({
            keyHash: i_keyHash,
            subId: i_subscriptionId,
            requestConfirmations: REQUEST_CONFIRMATIONS,
            callbackGasLimit: i_callbackGasLimit,
            numWords: NUM_WORDS,
            // Set nativePayment to true to pay for VRF requests with Sepolia ETH instead of LINK
            extraArgs: VRFV2PlusClient._argsToBytes(VRFV2PlusClient.ExtraArgsV1({nativePayment: false}))
        });

        uint256 requestId = s_vrfCoordinator.requestRandomWords(request);

        emit RandomnessRequested(requestId);
    }

    function fulfillRandomWords(
        uint256,
        /* requestId */
        uint256[] calldata randomWords
    )
        internal
        override
    {
        uint256 indexOfWinner = randomWords[0] % s_participants.length;
        address payable recentWinner = s_participants[indexOfWinner];
        s_recentWinner = recentWinner;

        s_prizeState = PrizeState.OPEN;

        s_participants = new address payable[](0);
        s_lastTimeStamp = block.timestamp;

        (bool success,) = payable(s_recentWinner).call{value: address(this).balance}("");
        if (!success) revert PrizePool__TransferFailed();

        emit WinnerSelected(s_recentWinner);
    }

    /**
     * Getter Functions
     */
    function getEntranceFee() external view returns (uint256) {
        return i_entranceFee;
    }

    function getPoolStatus() external view returns (PrizeState) {
        return s_prizeState;
    }

    function getParticipant(uint256 index) external view returns (address) {
        return s_participants[index];
    }

    function getLastTimeStamp() external view returns (uint256) {
        return s_lastTimeStamp;
    }

    function getRecentWinner() external view returns (address) {
        return s_recentWinner;
    }
}
