pragma solidity ^0.8.24;

import { FHE, euint32, externalEuint32 } from "@fhevm/solidity/lib/FHE.sol";
import { ZamaEthereumConfig } from "@fhevm/solidity/config/ZamaConfig.sol";

contract MilestoneCipher is ZamaEthereumConfig {
    
    struct MilestoneData {
        string title;                    
        euint32 encryptedValue;        
        uint256 publicValue1;          
        uint256 publicValue2;          
        string description;            
        address creator;               
        uint256 timestamp;             
        uint32 decryptedValue; 
        bool isVerified; 
    }
    

    mapping(string => MilestoneData) public milestoneData;
    
    string[] public milestoneIds;
    
    event MilestoneDataCreated(string indexed milestoneId, address indexed creator);
    event DecryptionVerified(string indexed milestoneId, uint32 decryptedValue);
    
    constructor() ZamaEthereumConfig() {
    }
    
    function createMilestoneData(
        string calldata milestoneId,
        string calldata title,
        externalEuint32 encryptedValue,
        bytes calldata inputProof,
        uint256 publicValue1,
        uint256 publicValue2,
        string calldata description
    ) external {
        require(bytes(milestoneData[milestoneId].title).length == 0, "Milestone data already exists");
        
        require(FHE.isInitialized(FHE.fromExternal(encryptedValue, inputProof)), "Invalid encrypted input");
        
        milestoneData[milestoneId] = MilestoneData({
            title: title,
            encryptedValue: FHE.fromExternal(encryptedValue, inputProof),
            publicValue1: publicValue1,
            publicValue2: publicValue2,
            description: description,
            creator: msg.sender,
            timestamp: block.timestamp,
            decryptedValue: 0,
            isVerified: false
        });
        
        FHE.allowThis(milestoneData[milestoneId].encryptedValue);
        
        FHE.makePubliclyDecryptable(milestoneData[milestoneId].encryptedValue);
        
        milestoneIds.push(milestoneId);
        
        emit MilestoneDataCreated(milestoneId, msg.sender);
    }
    
    function verifyDecryption(
        string calldata milestoneId, 
        bytes memory abiEncodedClearValue,
        bytes memory decryptionProof
    ) external {
        require(bytes(milestoneData[milestoneId].title).length > 0, "Milestone data does not exist");
        require(!milestoneData[milestoneId].isVerified, "Data already verified");
        
        bytes32[] memory cts = new bytes32[](1);
        cts[0] = FHE.toBytes32(milestoneData[milestoneId].encryptedValue);
        
        FHE.checkSignatures(cts, abiEncodedClearValue, decryptionProof);
        
        uint32 decodedValue = abi.decode(abiEncodedClearValue, (uint32));
        
        milestoneData[milestoneId].decryptedValue = decodedValue;
        milestoneData[milestoneId].isVerified = true;
        
        emit DecryptionVerified(milestoneId, decodedValue);
    }
    
    function getEncryptedValue(string calldata milestoneId) external view returns (euint32) {
        require(bytes(milestoneData[milestoneId].title).length > 0, "Milestone data does not exist");
        return milestoneData[milestoneId].encryptedValue;
    }
    
    function getMilestoneData(string calldata milestoneId) external view returns (
        string memory title,
        uint256 publicValue1,
        uint256 publicValue2,
        string memory description,
        address creator,
        uint256 timestamp,
        bool isVerified,
        uint32 decryptedValue
    ) {
        require(bytes(milestoneData[milestoneId].title).length > 0, "Milestone data does not exist");
        MilestoneData storage data = milestoneData[milestoneId];
        
        return (
            data.title,
            data.publicValue1,
            data.publicValue2,
            data.description,
            data.creator,
            data.timestamp,
            data.isVerified,
            data.decryptedValue
        );
    }
    
    function getAllMilestoneIds() external view returns (string[] memory) {
        return milestoneIds;
    }
    
    function isAvailable() public pure returns (bool) {
        return true;
    }
}