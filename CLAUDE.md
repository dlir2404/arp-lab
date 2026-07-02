# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is an ARP (Address Resolution Protocol) poisoning demonstration lab for security education and testing. It creates a controlled Docker environment with three containers to demonstrate man-in-the-middle attacks via ARP spoofing.

**Purpose**: Educational security lab showing how ARP poisoning enables traffic interception in local networks, and how HTTPS/TLS protects against it.

## Repository Structure

The lab is organized into two separate demos:

- **`http/`** - Vulnerable HTTP demo showing successful credential theft
- **`https/`** - Protected HTTPS demo proving encryption defeats the attack

Each folder is self-contained with its own `docker-compose.yml` and can be run independently.

## Architecture

Three Docker containers on an isolated bridge network (10.10.0.0/24):

1. **Server** (`arp-server`, 10.10.0.10)
   - Node.js HTTP API on port 3000
   - Exposes `/api/profile` with intentionally sensitive data
   - Uses hardcoded bearer token authentication
   - Returns user data including balance and internal secrets

2. **Client** (`arp-client`, 10.10.0.20)
   - Alpine container running `client.sh`
   - Polls server `/api/profile` every 4 seconds
   - Sends Authorization header with bearer token
   - Demonstrates normal client-server communication

3. **Attacker** (`arp-attacker` or `arp-attacker-https`, 10.10.0.99)
   - Debian container with `NET_ADMIN` and `NET_RAW` capabilities
   - Used to execute ARP poisoning attacks
   - Sits idle until attack script is manually executed

## Common Commands

### HTTP Demo (Vulnerable)

Start the HTTP lab:
```bash
cd http/
docker compose up -d
```

Execute the ARP poisoning attack:
```bash
docker exec -it arp-attacker sh /attack.sh
```

Stop the lab:
```bash
docker compose down
```

### HTTPS Demo (Protected)

Start the HTTPS lab:
```bash
cd https/
docker compose up -d
```

Execute the same ARP poisoning attack:
```bash
docker exec -it arp-attacker-https sh /attack.sh
```

Stop the lab:
```bash
docker compose down
```

This will:
1. Install arpspoof and tcpdump
2. Enable IP forwarding on the attacker
3. Send spoofed ARP replies to both client and server
4. Intercept and display HTTP traffic including Authorization headers and sensitive data

### View logs from individual containers
```bash
docker logs -f arp-server   # Server API logs
docker logs -f arp-client   # Client request logs
```

### Access container shells
```bash
docker exec -it arp-server sh
docker exec -it arp-client sh
docker exec -it arp-attacker sh
```

## How the Attack Works

1. **Normal state**: Client and server communicate directly using MAC addresses learned via legitimate ARP
2. **Attack state**: Attacker sends forged ARP replies telling:
   - Client: "Server's IP (10.10.0.10) is at MY MAC address"
   - Server: "Client's IP (10.10.0.20) is at MY MAC address"
3. **Result**: All traffic flows through attacker, who forwards it (IP forwarding enabled) while capturing credentials and sensitive data

The attack demonstrates why HTTPS/TLS is critical - the HTTP traffic is completely visible to the attacker.

## Key Files

- `docker-compose.yml` - Defines the 3-container network topology
- `server.js` - Vulnerable Node.js API with hardcoded credentials
- `client.sh` - Automated client making regular authenticated requests
- `attack.sh` - Complete ARP poisoning attack script
- `Dockerfile` - Minimal Alpine image for client container

## Security Context

This is an authorized security testing environment for educational purposes. The intentionally vulnerable design includes:
- Unencrypted HTTP (demonstrates need for TLS)
- Hardcoded credentials (demonstrates credential management issues)
- Sensitive data in responses (demonstrates data exposure risks)

All attacks are contained within the isolated Docker network.
