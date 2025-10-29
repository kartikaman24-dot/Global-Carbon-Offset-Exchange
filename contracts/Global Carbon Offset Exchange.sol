// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/**
 * @title Global Carbon Offset Exchange
 * @dev A decentralized platform for trading verified carbon offset credits
 */
contract Project {
    
    // Struct to represent a carbon credit
    struct CarbonCredit {
        uint256 id;
        address issuer;
        uint256 amount; // in tons of CO2
        uint256 pricePerTon; // in wei
        bool isVerified;
        bool isActive;
        string projectName;
        string location;
    }
    
    // Struct to represent a purchase
    struct Purchase {
        uint256 creditId;
        address buyer;
        uint256 amount;
        uint256 totalPrice;
        uint256 timestamp;
    }
    
    // State variables
    mapping(uint256 => CarbonCredit) public carbonCredits;
    mapping(address => uint256) public offsetBalance; // Track offset tons per address
    mapping(uint256 => Purchase[]) public creditPurchases;
    
    uint256 public creditCounter;
    uint256 public totalOffsetsTraded;
    address public admin;
    
    // Events
    event CreditListed(
        uint256 indexed creditId,
        address indexed issuer,
        uint256 amount,
        uint256 pricePerTon,
        string projectName
    );
    
    event CreditPurchased(
        uint256 indexed creditId,
        address indexed buyer,
        uint256 amount,
        uint256 totalPrice
    );
    
    event CreditVerified(uint256 indexed creditId, address indexed verifier);
    
    // Modifiers
    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin can perform this action");
        _;
    }
    
    modifier creditExists(uint256 _creditId) {
        require(_creditId < creditCounter, "Credit does not exist");
        _;
    }
    
    constructor() {
        admin = msg.sender;
        creditCounter = 0;
        totalOffsetsTraded = 0;
    }
    
    /**
     * @dev Core Function 1: List carbon credits for sale
     * @param _amount Amount of carbon credits in tons
     * @param _pricePerTon Price per ton in wei
     * @param _projectName Name of the carbon offset project
     * @param _location Geographic location of the project
     */
    function listCarbonCredit(
        uint256 _amount,
        uint256 _pricePerTon,
        string memory _projectName,
        string memory _location
    ) public returns (uint256) {
        require(_amount > 0, "Amount must be greater than 0");
        require(_pricePerTon > 0, "Price must be greater than 0");
        require(bytes(_projectName).length > 0, "Project name required");
        
        uint256 creditId = creditCounter;
        
        carbonCredits[creditId] = CarbonCredit({
            id: creditId,
            issuer: msg.sender,
            amount: _amount,
            pricePerTon: _pricePerTon,
            isVerified: false,
            isActive: true,
            projectName: _projectName,
            location: _location
        });
        
        creditCounter++;
        
        emit CreditListed(creditId, msg.sender, _amount, _pricePerTon, _projectName);
        
        return creditId;
    }
    
    /**
     * @dev Core Function 2: Purchase carbon credits
     * @param _creditId ID of the carbon credit to purchase
     * @param _amount Amount of tons to purchase
     */
    function purchaseCarbonCredit(uint256 _creditId, uint256 _amount) 
        public 
        payable 
        creditExists(_creditId) 
    {
        CarbonCredit storage credit = carbonCredits[_creditId];
        
        require(credit.isActive, "Credit is not active");
        require(credit.isVerified, "Credit is not verified");
        require(_amount > 0 && _amount <= credit.amount, "Invalid amount");
        
        uint256 totalPrice = _amount * credit.pricePerTon;
        require(msg.value >= totalPrice, "Insufficient payment");
        
        // Update credit amount
        credit.amount -= _amount;
        if (credit.amount == 0) {
            credit.isActive = false;
        }
        
        // Update buyer's offset balance
        offsetBalance[msg.sender] += _amount;
        
        // Update total offsets traded
        totalOffsetsTraded += _amount;
        
        // Record purchase
        creditPurchases[_creditId].push(Purchase({
            creditId: _creditId,
            buyer: msg.sender,
            amount: _amount,
            totalPrice: totalPrice,
            timestamp: block.timestamp
        }));
        
        // Transfer payment to issuer
        payable(credit.issuer).transfer(totalPrice);
        
        // Refund excess payment
        if (msg.value > totalPrice) {
            payable(msg.sender).transfer(msg.value - totalPrice);
        }
        
        emit CreditPurchased(_creditId, msg.sender, _amount, totalPrice);
    }
    
    /**
     * @dev Core Function 3: Verify carbon credits (admin only)
     * @param _creditId ID of the carbon credit to verify
     */
    function verifyCarbonCredit(uint256 _creditId) 
        public 
        onlyAdmin 
        creditExists(_creditId) 
    {
        CarbonCredit storage credit = carbonCredits[_creditId];
        require(!credit.isVerified, "Credit already verified");
        require(credit.isActive, "Credit is not active");
        
        credit.isVerified = true;
        
        emit CreditVerified(_creditId, msg.sender);
    }
    
    // Additional utility functions
    
    /**
     * @dev Get carbon credit details
     */
    function getCarbonCredit(uint256 _creditId) 
        public 
        view 
        creditExists(_creditId) 
        returns (
            address issuer,
            uint256 amount,
            uint256 pricePerTon,
            bool isVerified,
            bool isActive,
            string memory projectName,
            string memory location
        ) 
    {
        CarbonCredit memory credit = carbonCredits[_creditId];
        return (
            credit.issuer,
            credit.amount,
            credit.pricePerTon,
            credit.isVerified,
            credit.isActive,
            credit.projectName,
            credit.location
        );
    }
    
    /**
     * @dev Get user's total carbon offset
     */
    function getMyOffset() public view returns (uint256) {
        return offsetBalance[msg.sender];
    }
    
    /**
     * @dev Get purchase history for a credit
     */
    function getPurchaseHistory(uint256 _creditId) 
        public 
        view 
        creditExists(_creditId) 
        returns (Purchase[] memory) 
    {
        return creditPurchases[_creditId];
    }
    
    /**
     * @dev Get total marketplace statistics
     */
    function getMarketplaceStats() 
        public 
        view 
        returns (
            uint256 totalCredits,
            uint256 totalOffsets
        ) 
    {
        return (creditCounter, totalOffsetsTraded);
    }
}
