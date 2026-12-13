// SPDX-License-Identifier: MIT
pragma solidity ^0.8.39;

import {Test} from "forge-std/Test.sol";
import {DeployPrizePool} from "script/DeployPrizePool.s.sol";
import {PrizePool} from "src/PrizePool.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";
import {Vm} from "forge-std/Vm.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";

contract testPrizePool is Test {
    PrizePool public prizePool;
    HelperConfig public helperConfig;

    uint256 entranceFee;
    uint256 interval;
    address vrfCoordinator;
    bytes32 gasLane;
    uint256 subscriptionId;
    uint32 callbackGasLimit;

    address public USER = makeAddr("user");
    uint256 public constant STARTING_BALANCE = 10 ether;

    event ParticipantJoined(address indexed participant);
    event WinnerSelected(address indexed winner);

    modifier poolJoined() {
        vm.prank(USER);
        prizePool.joinPool{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        _;
    }

    modifier skipFork() {
        if (block.chainid != 31337) {
            return;
        }
        _;
    }

    function setUp() external {
        DeployPrizePool deployer = new DeployPrizePool();
        (prizePool, helperConfig) = deployer.deployPrizePool();

        HelperConfig.NetworkConfig memory config = helperConfig.getConfig();

        entranceFee = config.entranceFee;
        interval = config.interval;
        vrfCoordinator = config.vrfCoordinator;
        gasLane = config.gasLane;
        subscriptionId = config.subscriptionId;
        callbackGasLimit = config.callbackGasLimit;

        vm.deal(USER, STARTING_BALANCE);
    }

    function testPoolInitializesInActiveState() public view {
        assertEq(uint256(prizePool.getPoolStatus()), uint256(PrizePool.PrizeState.OPEN));
    }

    function testJoinPoolRevertsWhenFeeIsInsufficient() public {
        vm.prank(USER);
        vm.expectRevert(PrizePool.PrizePool__InsufficientTicketFee.selector);
        prizePool.joinPool();
    }

    function testJoinPoolRecordsParticipant() public {
        vm.prank(USER);
        prizePool.joinPool{value: entranceFee}();

        address userRecorded = prizePool.getParticipant(0);
        assertEq(userRecorded, USER);
    }

    function testEmitsParticipantJoinedEvent() public {
        vm.prank(USER);

        vm.expectEmit(true, false, false, false, address(prizePool));
        emit ParticipantJoined(USER);

        prizePool.joinPool{value: entranceFee}();
    }

    function testRevertsWhenJoiningDuringDraw() public {
        vm.prank(USER);
        prizePool.joinPool{value: entranceFee}();

        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);

        prizePool.performUpkeep("");
        vm.expectRevert(PrizePool.PrizePool__PrizeNotOpen.selector);

        vm.prank(USER);
        prizePool.joinPool{value: entranceFee}();
    }

    /*//////////////////////////////////////////////////////////////
                              CHECK UPKEEP
    //////////////////////////////////////////////////////////////*/
    function testCheckUpkeepReturnsFalseWhenPoolIsEmpty() public {
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);

        (bool upkeepNeeded,) = prizePool.checkUpkeep("");

        assert(!upkeepNeeded);
    }

    function testCheckUpkeepReturnsFalseWhenPoolIsNotActive() public {
        vm.prank(USER);
        prizePool.joinPool{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        prizePool.performUpkeep("");

        (bool upkeepNeeded,) = prizePool.checkUpkeep("");

        assert(!upkeepNeeded);
    }

    function testCheckUpkeepReturnsFalseIfEnoughTimeHasntPassed() public {
        vm.prank(USER);
        prizePool.joinPool{value: entranceFee}();

        (bool upkeepNeeded,) = prizePool.checkUpkeep("");

        assert(!upkeepNeeded);
    }

    function testCheckUpkeepReturnsTrueWhenParametersGood() public {
        vm.prank(USER);
        prizePool.joinPool{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);

        (bool upkeepNeeded,) = prizePool.checkUpkeep("");

        assert(upkeepNeeded);
    }

    /*//////////////////////////////////////////////////////////////
                             PERFORM UPKEEP
    //////////////////////////////////////////////////////////////*/
    function testPerformUpkeepExecutesOnlyWhenUpkeepNeeded() public {
        vm.prank(USER);
        prizePool.joinPool{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);

        prizePool.performUpkeep("");
    }

    function testPerformUpkeepRevertsWhenUpkeepNotNeeded() public {
        uint256 currentBalance = 0;
        uint256 numParticipants = 0;
        PrizePool.PrizeState pState = prizePool.getPoolStatus();

        vm.prank(USER);
        prizePool.joinPool{value: entranceFee}();
        currentBalance = currentBalance + entranceFee;
        numParticipants = 1;

        vm.expectRevert(
            abi.encodeWithSelector(
                PrizePool.PrizePool__UpkeepNotNeeded.selector, currentBalance, numParticipants, pState
            )
        );
        prizePool.performUpkeep("");
    }

    function testPerformUpkeepSetsDrawingStatusAndEmitsRequestId() public poolJoined {
        vm.recordLogs();
        prizePool.performUpkeep("");

        Vm.Log[] memory entries = vm.getRecordedLogs();
        bytes32 requestId = entries[1].topics[1];

        PrizePool.PrizeState prizeState = prizePool.getPoolStatus();
        assert(uint256(requestId) > 0);
        assert(prizeState == PrizePool.PrizeState.CALCULATING);
    }

    /*//////////////////////////////////////////////////////////////
                           FULFILLRANDOMWORDS
    //////////////////////////////////////////////////////////////*/
    function testFulfillRandomWordsRevertsWithoutPriorUpkeep(uint256 randomRequestId) public poolJoined skipFork {
        vm.expectRevert(VRFCoordinatorV2_5Mock.InvalidRequest.selector);
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(randomRequestId, address(prizePool));
    }

    function testFulfillRandomWordsSelectsWinnerResetsPoolAndTransfersPrize() public poolJoined {
        uint256 additionalEntrants = 3;
        uint256 startingIndex = 1;
        address expectedWinner = address(1);

        for (uint256 i = startingIndex; i < startingIndex + additionalEntrants; i++) {
            address newParticipant = address(uint160(i));
            hoax(newParticipant, 1 ether);
            prizePool.joinPool{value: entranceFee}();
        }
        uint256 startingTimeStamp = prizePool.getLastTimeStamp();
        uint256 winnerStartingBalance = expectedWinner.balance;

        vm.recordLogs();
        prizePool.performUpkeep("");
        Vm.Log[] memory entries = vm.getRecordedLogs();
        bytes32 requestId = entries[1].topics[1];
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(uint256(requestId), address(prizePool));

        address recentWinner = prizePool.getRecentWinner();
        PrizePool.PrizeState prizeState = prizePool.getPoolStatus();
        uint256 winnerBalance = recentWinner.balance;
        uint256 endingTimeStamp = prizePool.getLastTimeStamp();
        uint256 prize = entranceFee * (additionalEntrants + 1);

        assert(recentWinner == expectedWinner);
        assert(prizeState == PrizePool.PrizeState.OPEN);
        assert(winnerBalance == winnerStartingBalance + prize);
        assert(endingTimeStamp > startingTimeStamp);
    }
}
