# MuniVote

A decentralized voting system for municipal elections that ensures transparency, immutability, and security for local governance decisions on the Stacks blockchain.

## Overview

MuniVote is an on-chain municipal governance protocol designed to facilitate local electoral processes with complete transparency and verifiable results. Built using Clarity smart contracts on the Stacks blockchain, MuniVote enables municipalities to conduct secure, tamper-proof elections while maintaining voter privacy and preventing double-voting.

## Features

- **Decentralized Election Management**: Create and manage municipal elections entirely on-chain
- **Voter Registration System**: Pre-election voter registration to ensure eligibility
- **Multi-Candidate Support**: Support for up to 20 candidates per election
- **Double-Vote Prevention**: Cryptographic guarantees against duplicate voting
- **Time-Bound Elections**: Block-height based election windows with defined start and end times
- **Real-Time Vote Counting**: Automatic vote tallying with transparent, auditable results
- **Access Control**: Owner-only functions for election creation and management
- **Election Status Tracking**: Track elections through pending, active, and ended states
- **Immutable Vote Records**: All votes permanently recorded on the blockchain

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Smart Contract Language**: Clarity (Version 3)
- **Epoch**: Latest

### Contract Architecture

#### Data Structures

**Elections Map**
```clarity
{
  title: (string-ascii 100),
  description: (string-ascii 500),
  creator: principal,
  start-block: uint,
  end-block: uint,
  status: uint,
  total-votes: uint,
  candidate-count: uint
}
```

**Candidates Map**
```clarity
{
  name: (string-ascii 100),
  description: (string-ascii 300),
  vote-count: uint
}
```

**Voter Registration Map**
```clarity
{
  registered: bool,
  registration-block: uint
}
```

**Votes Map**
```clarity
{
  candidate-id: uint,
  vote-block: uint
}
```

#### Election Status Constants
- `STATUS-PENDING` (u0): Election created but not yet started
- `STATUS-ACTIVE` (u1): Election is currently accepting votes
- `STATUS-ENDED` (u2): Election has concluded

#### Error Codes
- `ERR-NOT-AUTHORIZED` (u100): Caller lacks required permissions
- `ERR-ELECTION-NOT-FOUND` (u101): Referenced election does not exist
- `ERR-ELECTION-NOT-ACTIVE` (u102): Election is not currently active
- `ERR-ALREADY-VOTED` (u103): Voter has already cast a vote
- `ERR-NOT-REGISTERED` (u104): Voter is not registered for this election
- `ERR-INVALID-CANDIDATE` (u105): Candidate ID does not exist
- `ERR-ELECTION-ENDED` (u106): Election voting period has ended
- `ERR-ELECTION-NOT-ENDED` (u107): Election has not reached end block
- `ERR-ALREADY-REGISTERED` (u108): Voter is already registered
- `ERR-REGISTRATION-CLOSED` (u109): Registration period has closed

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MuniVote
```

2. Install Clarinet (if not already installed):
```bash
# On macOS
brew install clarinet

# On Linux
curl -L https://github.com/hirosystems/clarinet/releases/download/v1.7.0/clarinet-linux-x64.tar.gz | tar xz
```

3. Verify installation:
```bash
cd MuniVote_contract
clarinet --version
```

4. Check the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating an Election

Only the contract owner can create elections. The election must specify a start block, end block, and list of candidates.

```clarity
(contract-call? .MuniVote create-election
  "City Council Election 2024"
  "Annual election for city council representatives in District 5"
  u1000  ;; start-block
  u2000  ;; end-block
  (list "Alice Johnson" "Bob Smith" "Carol Williams")
)
;; Returns: (ok u1) - Election ID
```

### Registering as a Voter

Voters must register before the election starts (before start-block).

```clarity
(contract-call? .MuniVote register-voter u1)
;; Returns: (ok true) if successful
```

### Casting a Vote

Registered voters can cast their vote during the active election period.

```clarity
(contract-call? .MuniVote cast-vote
  u1  ;; election-id
  u0  ;; candidate-id (Alice Johnson)
)
;; Returns: (ok true) if successful
```

### Ending an Election

Only the contract owner can end an election after the end-block has been reached.

```clarity
(contract-call? .MuniVote end-election u1)
;; Returns: (ok true) if successful
```

### Querying Election Results

Anyone can query election information and results.

```clarity
;; Get election details
(contract-call? .MuniVote get-election u1)

;; Get candidate information
(contract-call? .MuniVote get-candidate u1 u0)

;; Get election results summary
(contract-call? .MuniVote get-election-results u1)

;; Check if a voter has voted
(contract-call? .MuniVote has-voted u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check if election is active
(contract-call? .MuniVote is-election-active u1)
```

## Contract Functions Documentation

### Public Functions

#### create-election
Creates a new election with specified parameters.

**Parameters:**
- `title` (string-ascii 100): Election title
- `description` (string-ascii 500): Election description
- `start-block` (uint): Block height when voting begins
- `end-block` (uint): Block height when voting ends
- `candidates-list` (list 20 (string-ascii 100)): List of candidate names

**Returns:** `(response uint uint)` - Election ID on success

**Authorization:** Contract owner only

**Example:**
```clarity
(create-election "Mayor Election" "City mayoral election" u1000 u2000
  (list "Candidate A" "Candidate B"))
```

#### register-voter
Registers a voter for a specific election.

**Parameters:**
- `election-id` (uint): ID of the election

**Returns:** `(response bool uint)` - true on success

**Requirements:**
- Must be called before election start-block
- Voter cannot already be registered

**Example:**
```clarity
(register-voter u1)
```

#### cast-vote
Allows a registered voter to cast their vote.

**Parameters:**
- `election-id` (uint): ID of the election
- `candidate-id` (uint): ID of the candidate to vote for

**Returns:** `(response bool uint)` - true on success

**Requirements:**
- Voter must be registered
- Election must be active (between start-block and end-block)
- Voter cannot have already voted
- Candidate must exist

**Example:**
```clarity
(cast-vote u1 u0)
```

#### end-election
Ends an election and finalizes results.

**Parameters:**
- `election-id` (uint): ID of the election to end

**Returns:** `(response bool uint)` - true on success

**Authorization:** Contract owner only

**Requirements:**
- Current block height must be >= end-block

**Example:**
```clarity
(end-election u1)
```

#### transfer-ownership
Transfers contract ownership to a new principal.

**Parameters:**
- `new-owner` (principal): Address of the new owner

**Returns:** `(response bool uint)` - true on success

**Authorization:** Current contract owner only

**Example:**
```clarity
(transfer-ownership 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Read-Only Functions

#### get-election
Retrieves election details.

**Parameters:**
- `election-id` (uint): ID of the election

**Returns:** `(response (optional election-data) uint)`

#### get-candidate
Retrieves candidate information.

**Parameters:**
- `election-id` (uint): ID of the election
- `candidate-id` (uint): ID of the candidate

**Returns:** `(response (optional candidate-data) uint)`

#### is-voter-registered
Checks if a voter is registered for an election.

**Parameters:**
- `election-id` (uint): ID of the election
- `voter` (principal): Address of the voter

**Returns:** `(response (optional registration-data) uint)`

#### has-voted
Checks if a voter has cast their vote.

**Parameters:**
- `election-id` (uint): ID of the election
- `voter` (principal): Address of the voter

**Returns:** `(response bool uint)`

#### get-vote
Retrieves vote details for a specific voter.

**Parameters:**
- `election-id` (uint): ID of the election
- `voter` (principal): Address of the voter

**Returns:** `(response (optional vote-data) uint)`

#### get-election-count
Returns the total number of elections created.

**Returns:** `(response uint uint)`

#### get-contract-owner
Returns the current contract owner address.

**Returns:** `(response principal uint)`

#### is-election-active
Checks if an election is currently active.

**Parameters:**
- `election-id` (uint): ID of the election

**Returns:** `(response bool uint)`

#### get-election-results
Retrieves election results summary.

**Parameters:**
- `election-id` (uint): ID of the election

**Returns:** `(response result-summary uint)`

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
cd MuniVote_contract
clarinet console
```

2. Deploy and interact with the contract:
```clarity
;; The contract is automatically deployed in the console
;; Interact using the examples above
```

### Testnet Deployment

1. Configure your testnet account:
```bash
stacks-cli generate-sk > testnet-key.txt
```

2. Get testnet STX tokens from the [Stacks Testnet Faucet](https://explorer.hiro.so/sandbox/faucet?chain=testnet)

3. Deploy the contract:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Prepare your mainnet credentials securely

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

**Warning:** Ensure thorough testing on testnet before mainnet deployment. Smart contracts on Stacks are immutable once deployed.

## Security Notes

### Security Features

1. **Access Control**: Critical functions (create-election, end-election, transfer-ownership) are restricted to the contract owner
2. **Double-Vote Prevention**: The contract enforces one vote per registered voter per election through the votes map
3. **Registration Requirements**: Voters must register before voting begins, preventing unauthorized participation
4. **Time-Lock Mechanisms**: Elections operate within defined block-height windows, preventing premature or extended voting
5. **Immutable Records**: All votes and registrations are permanently recorded on-chain

### Best Practices

1. **Owner Key Security**: Protect the contract owner's private key with hardware wallets or multi-sig solutions
2. **Election Parameters**: Carefully set start-block and end-block values with sufficient buffer time
3. **Candidate Validation**: Verify candidate lists before election creation (max 20 candidates)
4. **Block Height Monitoring**: Monitor block progression to ensure elections proceed as scheduled
5. **Testing**: Thoroughly test election workflows on testnet before mainnet deployment

### Known Limitations

1. **Maximum Candidates**: Limited to 20 candidates per election due to list constraints
2. **No Vote Modification**: Votes cannot be changed once cast
3. **Owner Dependency**: Only the contract owner can create and end elections
4. **No Vote Privacy**: Vote choices are publicly visible on-chain (by design for transparency)
5. **Registration Window**: Voters cannot register after the election start-block

### Audit Recommendations

Before production use, consider:
- Independent smart contract security audit
- Formal verification of critical functions
- Load testing with maximum parameters
- Emergency response procedures
- Regular monitoring of deployed contract activity

## Contributing

Contributions are welcome! Please ensure:
- All Clarity code passes `clarinet check`
- Functions include appropriate error handling
- Documentation is updated for new features
- Security implications are considered and documented

## License

Please refer to the LICENSE file in the repository for licensing information.

## Support

For questions, issues, or feature requests, please open an issue in the repository.

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for transparent municipal governance.
