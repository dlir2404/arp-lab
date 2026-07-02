# ARP Poisoning Lab

Educational demonstration of ARP (Address Resolution Protocol) poisoning attacks in a controlled Docker environment. This lab shows how man-in-the-middle attacks work at the network layer and why encryption is critical.

## ⚠️ Disclaimer

This is an **educational security lab** for authorized testing only. All attacks are contained within an isolated Docker network. Do not use these techniques on networks you don't own or have explicit permission to test.

## What is ARP Poisoning?

ARP poisoning (ARP spoofing) is a network attack where an attacker sends forged ARP messages to associate their MAC address with another host's IP address. This causes traffic intended for that IP to be sent to the attacker instead, enabling a man-in-the-middle attack.

**How it works:**
1. Normal state: Client and server communicate directly using legitimate MAC addresses
2. Attack: Attacker sends fake ARP replies claiming to be both the client and server
3. Result: All traffic flows through the attacker, who can intercept, read, and modify it

## Architecture

Three Docker containers on an isolated network (10.10.0.0/24):

- **Server** (10.10.0.10) - Node.js HTTP API with intentionally vulnerable endpoints
- **Client** (10.10.0.20) - Continuously polls the API every 4 seconds with bearer token authentication
- **Attacker** (10.10.0.99) - Debian container with ARP poisoning tools (arpspoof, tcpdump)

## Prerequisites

- Docker and Docker Compose
- Basic understanding of networking concepts (IP, MAC addresses, ARP)

## Repository Structure

The lab is organized into two separate demos:

- **`http/`** - Vulnerable HTTP demo showing successful attack
- **`https/`** - Protected HTTPS demo showing encryption defense

Each folder is self-contained with its own `docker-compose.yml` and can be run independently.

## Quick Start - HTTP Demo (Vulnerable)

### 1. Start the HTTP Lab Environment

```bash
cd http/
docker compose up -d
```

This starts all three containers. You should see the client making regular API requests:

```
arp-client  | ── 04:47:41 ──────────────────────
arp-server  | [2026-07-02T04:47:41.791Z] GET /api/profile  auth="Bearer api-key-larry-2024"
arp-client  | HTTP/1.1 200 OK
arp-client  | {"user":"larry","role":"admin","token":"api-key-larry-2024","balance":99000000,"secret":"internal-signing-key-do-not-share"}
```

### 2. Observe Normal ARP Tables (Before Attack)

Check the ARP cache on both server and client to see their legitimate MAC addresses:

**Server's view:**
```bash
docker exec -it arp-server sh -c "arp -n"
```
Output:
```
? (10.10.0.20) at 92:02:95:7c:29:87 [ether]  on eth0
```

**Client's view:**
```bash
docker exec -it arp-client sh -c "arp -n"
```
Output:
```
? (10.10.0.10) at d6:d8:bb:da:f4:08 [ether]  on eth0
```

Each has the correct MAC address for the other.

### 3. Execute the ARP Poisoning Attack

```bash
docker exec -it arp-attacker sh /attack.sh
```

The attack script will:
1. Install required tools (arpspoof, tcpdump)
2. Check IP forwarding status (enabled via docker-compose)
3. Send forged ARP replies to both client and server
4. Display intercepted HTTP traffic in real-time

### 4. Observe the Attack in Action

Once the attack is running, you'll see the attacker intercepting all traffic:

```
GET /api/profile HTTP/1.1
Authorization: Bearer api-key-larry-2024

HTTP/1.1 200 OK
{"user":"larry","role":"admin","token":"api-key-larry-2024","balance":99000000,"secret":"internal-signing-key-do-not-share"}
```

**The attacker can now see:**
- Authorization headers (bearer tokens)
- API responses with sensitive data
- User credentials, account balances, and internal secrets

### 5. Verify ARP Cache Poisoning

While the attack is running, check the ARP tables again:

**Server's view:**
```bash
docker exec -it arp-server sh -c "arp -n"
```
Output:
```
? (10.10.0.20) at 02:f3:1d:a5:20:ff [ether]  on eth0
? (10.10.0.99) at 02:f3:1d:a5:20:ff [ether]  on eth0
```

**Client's view:**
```bash
docker exec -it arp-client sh -c "arp -n"
```
Output:
```
? (10.10.0.99) at 02:f3:1d:a5:20:ff [ether]  on eth0
? (10.10.0.10) at 02:f3:1d:a5:20:ff [ether]  on eth0
```

Notice that **both the client and server now think each other's IP is at the same MAC address** (`02:f3:1d:a5:20:ff`) - the attacker's MAC. All traffic now flows through the attacker.

### 6. Stop the Lab

Press `Ctrl+C` to stop the attack, then shut down the environment:

```bash
docker compose down
```

## Proving HTTPS/TLS Protection

Now let's demonstrate that HTTPS encryption protects against the same ARP poisoning attack.

### 1. Start the HTTPS Lab Environment

```bash
cd ../https/
docker compose up -d
```

The HTTPS server runs on port 3443 with TLS encryption. The client communicates over HTTPS.

### 2. Execute the Same ARP Poisoning Attack

```bash
docker exec -it arp-attacker-https sh /attack.sh
```

The attack succeeds at the network layer - ARP tables are still poisoned and traffic flows through the attacker. However, observe what the attacker sees now:

```
...+.....+......+...E..4.@.@..E.
.0W.*u9WGET /api/profile HTTP/1.1
..........5J........r.....K..|.(.h...+./...
,+.0...<...	........
.(..).h..$..B....5..(.....4.P...K........
..T.FS......c..Y.T.a..*i.+..n..'(...x.6.
*u9Y.0W.HTTP/1.1 200 OK
..+.y.V..../.....(..).F.$..j..@.#.......
.D.k....Nf.>.........d.~................
```

**Key observation**: The attacker can see:
- The HTTP method and path in the TLS handshake metadata
- Encrypted binary data (`..T.FS......c..Y.T.a`)
- **Cannot see Authorization headers**
- **Cannot see API response data**
- **Cannot read the bearer token or secrets**

### 3. Compare: HTTP vs HTTPS Under Attack

**HTTP (Vulnerable):**
```
Authorization: Bearer api-key-larry-2024
{"user":"larry","role":"admin","token":"api-key-larry-2024","balance":99000000,"secret":"internal-signing-key-do-not-share"}
```
✗ All credentials and data visible in plaintext

**HTTPS (Protected):**
```
..+.y.V..../.....(..).F.$..j..@.#.......
.D.k....Nf.>.........d.~................
```
✓ All data encrypted - attacker sees only binary garbage

### The Bottom Line

- **ARP poisoning still succeeds** - MAC addresses are poisoned, traffic flows through attacker
- **But TLS encryption makes the attack useless** - sensitive data remains protected
- **This is why HTTPS is critical** on any untrusted network (public WiFi, shared networks, etc.)

Even with complete control over the network layer (Layer 2), the attacker cannot break the encryption at the application layer (Layer 7).

## What This Demonstrates

### Vulnerabilities Exposed

1. **Unencrypted HTTP** - All traffic is visible in plaintext
2. **Bearer token in headers** - Credentials are exposed to anyone on the network path
3. **Sensitive data in responses** - Account balances, secrets, and PII transmitted without encryption
4. **No mutual authentication** - Client and server don't verify each other's identity at the network layer

### Why ARP Poisoning Works

- ARP has no built-in authentication mechanism
- Hosts trust ARP replies without verification
- The protocol was designed for trusted local networks, not hostile environments
- MAC address verification is typically not performed by applications

## Real-World Impact

This attack is particularly dangerous on:
- Public WiFi (coffee shops, airports, hotels)
- Shared corporate networks without proper segmentation
- Compromised home networks
- Any untrusted local network

An attacker on the same local network can:
- Steal credentials and session tokens
- Read sensitive data in transit
- Modify traffic (inject malicious content, redirect requests)
- Impersonate users on web services

## Protection Strategies

### For Users

1. **Use HTTPS everywhere** - Even if ARP poisoned, encrypted traffic remains protected
2. **Use a VPN on untrusted networks** - Encrypts all traffic from your device to VPN server
3. **Avoid sensitive operations on public WiFi** - Use cellular data for banking, passwords, etc.
4. **Verify SSL/TLS certificates** - Watch for certificate warnings (potential MITM attack)

### For Network Administrators

1. **Implement Dynamic ARP Inspection (DAI)** - Validates ARP packets on managed switches
2. **Enable port security** - Limit MAC addresses per switch port
3. **Use 802.1X authentication** - Authenticate devices before network access
4. **Network segmentation** - Isolate sensitive systems from general-use networks
5. **Monitor for ARP anomalies** - Detect suspicious ARP traffic patterns

### For Developers

1. **Enforce HTTPS/TLS** - Never transmit credentials or sensitive data over HTTP
2. **Use HSTS headers** - Prevent downgrade attacks to HTTP
3. **Implement certificate pinning** - Validate server certificates in applications
4. **Use end-to-end encryption** - Protect data even if transport layer is compromised

## Technical Details

### API Endpoints

- `GET /api/profile` - Returns user profile data (requires Authorization header)
- `GET /health` - Health check endpoint (no authentication)

### Hardcoded Credentials (Intentionally Vulnerable)

```javascript
'Bearer api-key-larry-2024': { name: 'larry', role: 'admin' }
'Bearer api-key-guest-001':  { name: 'guest', role: 'viewer' }
```

### Attack Tools Used

- **arpspoof** (from dsniff package) - Sends forged ARP replies
- **tcpdump** - Packet capture and analysis
- **IP forwarding** - Allows attacker to relay traffic while intercepting

## Educational Resources

To learn more about network security and ARP poisoning:

- [OWASP Man-in-the-Middle Attack](https://owasp.org/www-community/attacks/Manipulator-in-the-middle_attack)
- [RFC 826 - ARP Protocol Specification](https://tools.ietf.org/html/rfc826)
- [Wireshark ARP Analysis](https://wiki.wireshark.org/AddressResolutionProtocol)

## License

This educational lab is provided as-is for learning purposes. Use responsibly and only in authorized environments.

## Contributing

Suggestions for improving this educational lab are welcome. Please ensure all contributions maintain the educational focus and include appropriate security disclaimers.
