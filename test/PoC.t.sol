// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

import "forge-std/Test.sol";

// ============================================================================
// MINIMAL INTERFACES — Silo Finance V2 (Sonic)
// ============================================================================

interface ISilo {
    enum AssetType { Protected, Collateral, Debt }
    enum CollateralType { Protected, Collateral }
    enum CallType { Call, Delegatecall }

    struct UtilizationData {
        uint256 collateralAssets;
        uint256 debtAssets;
        uint64 interestRateTimestamp;
    }

    function factory() external view returns (address);
    function config() external view returns (address);
    function asset() external view returns (address);
    function totalAssets() external view returns (uint256);
    function totalSupply() external view returns (uint256);
    function decimals() external view returns (uint8);
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function balanceOf(address) external view returns (uint256);

    function utilizationData() external view returns (UtilizationData memory);
    function getLiquidity() external view returns (uint256);
    function isSolvent(address _borrower) external view returns (bool);
    function getCollateralAssets() external view returns (uint256);
    function getDebtAssets() external view returns (uint256);
    function getCollateralAndDebtTotalsStorage() external view returns (uint256, uint256);
    function getCollateralAndProtectedTotalsStorage() external view returns (uint256, uint256);
    function getSiloStorage() external view returns (uint192, uint64, uint256, uint256, uint256);
    function convertToShares(uint256 _assets, AssetType _assetType) external view returns (uint256);
    function convertToAssets(uint256 _shares, AssetType _assetType) external view returns (uint256);
    function maxBorrow(address _borrower) external view returns (uint256);
    function maxRepay(address _borrower) external view returns (uint256);

    function deposit(uint256 _assets, address _receiver, CollateralType _collateralType) external returns (uint256);
    function withdraw(uint256 _assets, address _receiver, address _owner, CollateralType _collateralType) external returns (uint256);
    function borrow(uint256 _assets, address _receiver, address _borrower) external returns (uint256);
    function repay(uint256 _assets, address _borrower) external returns (uint256);
    function accrueInterest() external returns (uint256);
    function flashLoan(address _receiver, address _token, uint256 _amount, bytes calldata _data) external returns (bool);
}

interface ISiloConfig {
    struct ConfigData {
        uint256 daoFee;
        uint256 deployerFee;
        address silo;
        address token;
        address protectedShareToken;
        address collateralShareToken;
        address debtShareToken;
        address solvencyOracle;
        address maxLtvOracle;
        address interestRateModel;
        uint256 maxLtv;
        uint256 lt;
        uint256 liquidationTargetLtv;
        uint256 liquidationFee;
        uint256 flashloanFee;
        address hookReceiver;
        bool callBeforeQuote;
    }

    function SILO_ID() external view returns (uint256);
    function getSilos() external view returns (address silo0, address silo1);
    function getAssetForSilo(address _silo) external view returns (address);
    function getConfig(address _silo) external view returns (ConfigData memory);
    function getShareTokens(address _silo) external view returns (address, address, address);
    function getFeesWithAsset(address _silo) external view returns (uint256, uint256, uint256, address);
    function borrowerCollateralSilo(address _borrower) external view returns (address);
    function getDebtSilo(address _borrower) external view returns (address);
    function hasDebtInOtherSilo(address _thisSilo, address _borrower) external view returns (bool);
}

interface ISiloFactory {
    function getNextSiloId() external view returns (uint256);
    function daoFeeReceiver() external view returns (address);
    function maxDeployerFee() external view returns (uint256);
    function maxFlashloanFee() external view returns (uint256);
    function maxLiquidationFee() external view returns (uint256);
    function isSilo(address _silo) external view returns (bool);
    function idToSiloConfig(uint256 _id) external view returns (address);
    function getFeeReceivers(address _silo) external view returns (address dao, address deployer);
    function ownerOf(uint256 tokenId) external view returns (address);
    function balanceOf(address owner) external view returns (uint256);
}

interface IInterestRateModelV2 {
    struct Config {
        int256 uopt;
        int256 ucrit;
        int256 ulow;
        int256 ki;
        int256 kcrit;
        int256 klow;
        int256 klin;
        int256 beta;
        int112 ri;
        int112 Tcrit;
    }

    function getConfig(address _silo) external view returns (Config memory);
    function overflowDetected(address _silo, uint256 _blockTimestamp) external view returns (bool);
    function calculateCurrentInterestRate(
        Config calldata _c,
        uint256 _totalDeposits,
        uint256 _totalBorrowAmount,
        uint256 _interestRateTimestamp,
        uint256 _blockTimestamp
    ) external pure returns (uint256);
}

interface IShareToken {
    function silo() external view returns (address);
    function siloConfig() external view returns (address);
    function hookReceiver() external view returns (address);
    function decimalsOffset() external view returns (uint256);
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
    function totalSupply() external view returns (uint256);
    function balanceOf(address) external view returns (uint256);
    function balanceOfAndTotalSupply(address) external view returns (uint256, uint256);
}

interface ISiloHookV1 {
    function hookReceiverConfig(address _silo) external view returns (uint24 hooksBefore, uint24 hooksAfter);
    function silo0() external view returns (address);
    function silo1() external view returns (address);
    function siloConfig() external view returns (address);
    function shareToken() external view returns (address);
}

interface ISiloRouterV2 {
    function multicall(bytes[] calldata _data) external payable returns (bytes[] memory);
}

interface ISiloVault {
    function DECIMALS_OFFSET() external view returns (uint8);
    function DEFAULT_LOST_THRESHOLD() external view returns (uint256);
    function owner() external view returns (address);
    function curator() external view returns (address);
    function guardian() external view returns (address);
    function fee() external view returns (uint96);
    function feeRecipient() external view returns (address);
    function timelock() external view returns (uint256);
    function lastTotalAssets() external view returns (uint256);
    function supplyQueueLength() external view returns (uint256);
    function withdrawQueueLength() external view returns (uint256);
    function supplyQueue(uint256) external view returns (address);
    function withdrawQueue(uint256) external view returns (address);
    function isAllocator(address) external view returns (bool);
    function reentrancyGuardEntered() external view returns (bool);

    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
    function asset() external view returns (address);
    function totalAssets() external view returns (uint256);
    function totalSupply() external view returns (uint256);
    function balanceOf(address) external view returns (uint256);
    function convertToShares(uint256 assets) external view returns (uint256);
    function convertToAssets(uint256 shares) external view returns (uint256);
    function maxDeposit(address) external view returns (uint256);
    function maxWithdraw(address) external view returns (uint256);
    function maxRedeem(address) external view returns (uint256);

    function deposit(uint256 assets, address receiver) external returns (uint256);
    function withdraw(uint256 assets, address receiver, address owner) external returns (uint256);
    function redeem(uint256 shares, address receiver, address owner) external returns (uint256);
    function claimRewards() external;
}

interface ISiloVaultsFactory {
    function isSiloVault(address _target) external view returns (bool);
    function VAULT_INCENTIVES_MODULE_IMPLEMENTATION() external view returns (address);
}

interface IPublicAllocator {
    struct FlowCaps {
        uint128 maxIn;
        uint128 maxOut;
    }

    struct Withdrawal {
        address market;
        uint128 amount;
    }

    function admin(address _vault) external view returns (address);
    function fee(address _vault) external view returns (uint256);
    function accruedFee(address _vault) external view returns (uint256);
    function flowCaps(address _vault, address _market) external view returns (FlowCaps memory);
}

interface IERC20 {
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
    function totalSupply() external view returns (uint256);
    function balanceOf(address) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
}

// ============================================================================
// PoC TEST CONTRACT
// ============================================================================

contract PoCTest is Test {

    // ========================================================================
    // SINGLETON CONTRACTS (direct deployments)
    // ========================================================================

    ISiloFactory       constant SILO_FACTORY        = ISiloFactory(0x4e9dE3a64c911A37f7EB2fCb06D1e68c3cBe9203);
    IInterestRateModelV2 constant IRM_V2            = IInterestRateModelV2(0x8509b92145Bb2645F47c6847Bb61A46bE61AE3F2);
    ISiloRouterV2      constant SILO_ROUTER         = ISiloRouterV2(0xff1d0359CAd3BC603584A63D852D884BF5b17A67);
    IPublicAllocator   constant PUBLIC_ALLOCATOR    = IPublicAllocator(0xC95149D52dA227cfeb0425ac6803086Db5A193b7);
    ISiloVaultsFactory constant VAULTS_FACTORY      = ISiloVaultsFactory(0x4e125E605FDcf3B07BDE441DECf8EDAd423D5DC6);

    // ========================================================================
    // IMPLEMENTATION CONTRACTS (templates used for cloning)
    // ========================================================================

    address constant SILO_IMPL                          = 0x435Ab368F5fCCcc71554f4A8ac5F5b922bC4Dc06;
    address constant SHARE_DEBT_TOKEN_IMPL              = 0xE83fDb15b5efeD3E3D3FD2a086219c33686b7231;
    address constant SHARE_PROTECTED_COLLATERAL_IMPL    = 0x1a36C81756d09950AcBd1aBDC522C0DD41363353;
    address constant SILO_HOOK_V1_IMPL                  = 0x1D9289efd4424F50c9155cf8b591944B0fba0fD0;

    // ========================================================================
    // EXAMPLE LIVE VAULT (in-scope instance on Sonic)
    // ========================================================================

    ISiloVault constant EXAMPLE_VAULT = ISiloVault(0xDED4aC8645619334186f28B8798e07ca354CFa0e);

    // ========================================================================
    // COMMON SONIC TOKENS
    // ========================================================================

    IERC20 constant WRAPPED_SONIC = IERC20(0x039e2fB66102314Ce7b64Ce5Ce3E5183bc94aD38); // wS (18 decimals)

    // ========================================================================
    // EXAMPLE SILO INSTANCES (from vault supply queue — useful for testing)
    // ========================================================================

    ISilo constant SILO_INSTANCE_0 = ISilo(0x47d8490Be37ADC7Af053322d6d779153689E13C1);
    ISilo constant SILO_INSTANCE_1 = ISilo(0x112380065A2cb73A5A429d9Ba7368cc5e8434595);

    // ========================================================================
    // SETUP
    // ========================================================================

    function setUp() public {
        // SONIC_RPC_URL env var; falls back to public RPC if not set
        try vm.envString("SONIC_RPC_URL") returns (string memory rpc) {
            vm.createSelectFork(rpc);
        } catch {
            vm.createSelectFork("https://rpc.soniclabs.com");
        }
    }

    // ========================================================================
    // PoC — fill in your exploit below
    // ========================================================================

    function test_PoC() public {
        // Your exploit code here
    }

}
