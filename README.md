This repo bundles **two focused projects** into one cohesive toolkit you can demo on GitHub or run locally:

1. **SSL Capture** — launch Chrome with an `SSLKEYLOGFILE`, capture HTTPS traffic with `tcpdump`, and decrypt traffic in Wireshark. (script: `watchdog.sh`)

2. **SSH Watch** — monitor all interfaces (or loopback) for SSH (port 22) activity, rotate small proof captures, and collect evidence files. (script: `checkspy.sh`)

This project demonstrates hands-on skills with packet capture, TLS key logging, traffic rotation, shell scripting, Chrome environment management, and Wireshark analysis — everything a SOC/help-desk/systems role recruiter likes to see.

---

## Requirements

- Debian/Ubuntu (or similar Linux) with sudo access

- `tcpdump` installed and reachable (e.g. `/usr/sbin/tcpdump` or in `$PATH`)

- `google-chrome` or `chromium` (for SSL mode) — or use a browser build that supports `SSLKEYLOGFILE`

- Wireshark (or `tshark`) for analysis (optional but recommended)

- `bash` (scripts are shell-based)

Install common packages:

`sudo apt update sudo apt install tcpdump wireshark openssh-server`

---

## Quick setup (one-liners)

Make the scripts executable:

`chmod +x watchdog.sh checkspy.sh mkdir -p captures docs/screenshots`

---

## SSL Capture (watchdog.sh)

Purpose: start Chrome with `SSLKEYLOGFILE`, capture traffic for a target host with `tcpdump`, rotate files, and produce a `capture.pcap` you can decrypt in Wireshark.

### Key points

- `SSLKEYLOGFILE` must be exported in the same shell that launches Chrome.

- Chrome must be launched from that shell and **no other Chrome session** should be running (Chrome will hand off to an existing session and ignore the environment var).

- If Chrome was installed as a Snap, it may be confined — prefer the non-snap binary or keep the sslkey path under your home directory.

### Example usage

export SSLKEYLOGFILE="$HOME/Documents/Github/Projects/TCPDump_Logging_Tool/sslkey"
pkill chrome
google-chrome --profile-directory="Default" --new-window https://apod.nasa.gov &
sleep 5
sudo tcpdump host apod.nasa.gov -w captures/capture.pcap -G 600 -C 1

# When done: Ctrl+C; Chrome will keep running (close manually if desired)`

Or use the bundled wrapper (if it exists):

`./watchdog.sh`

### Verify SSL key logging

Tail the keyfile while browsing:

`tail -f "$SSLKEYLOGFILE" # You should see lines starting with CLIENT_TRAFFIC_SECRET, SERVER_TRAFFIC_SECRET, etc. # Example (truncated): # CLIENT_TRAFFIC_SECRET  <session id> <secret...>`

### Decrypt in Wireshark

1. Open Wireshark → `Edit` → `Preferences` → `Protocols` → `TLS`.

2. Set **(Pre)-Master-Secret log filename** to your SSL key log path (e.g. `captures/sslkeys`).

3. Reload the pcap; TLS streams that occurred while Chrome wrote keys will decrypt.

---

## SSH Watch (checkspy.sh)

Purpose: capture SSH traffic (port 22), rotating files so each is ≤ 2 MB and ≤ 10 minutes in duration, producing `proof-*.pcap` files you can examine.

### Script behavior

- Uses `tcpdump -i any` by default to capture traffic across all interfaces.

- For **local testing** (e.g. `ssh localhost`) prefer `-i lo` (loopback) because local traffic stays on loopback and may not show up as expected on `any` on all kernels/tcpdump versions.

- Rotates using `-G` (time) and `-C` (size). Use a timestamp pattern for `-w` to avoid filename collisions.

### Example working command (local test)

Open terminal A to run the capture:

`sudo tcpdump -i lo port 22 -G 600 -C 2 -w "captures/proof-%Y%m%d-%H%M%S.pcap"`

Open terminal B and generate traffic:

`ssh localhost # Even failed auth attempts generate packets that will be captured.`

### Example wrapper (checkspy.sh)

A typical `checkspy.sh` might be:

`#!/bin/bash # Capture SSH on loopback for local testing sudo tcpdump -i lo port 22 -G 600 -C 2 -w "captures/proof-%Y%m%d-%H%M%S.pcap"`

---

## Common gotchas & troubleshooting

### Chrome ignores SSLKEYLOGFILE / "Opening in existing browser session."

- Solution: `pkill chrome` before starting Chrome from the shell where you `export SSLKEYLOGFILE`. Chrome only reads that env var at process start.

### `any` interface warning: “That device doesn't support promiscuous mode”

- This is informational. `any` is a pseudo-interface and promiscuous mode is meaningless there.

- For local testing use `-i lo` to avoid the warning and guarantee loopback captures.

### Empty pcap files

- Ensure `tcpdump` is running when you generate traffic.

- For localhost tests, `ssh localhost` requires `sshd` (OpenSSH server). Install and start:
  
  `sudo apt install openssh-server sudo systemctl enable --now ssh`

- Use timestamped `-w` patterns when combining `-G` and `-C` to avoid name collisions:
  
  `-w "captures/proof-%Y%m%d-%H%M%S.pcap"`

### Sudo prompts block scripts

- If you run `sudo tcpdump` inside a script, the script may pause at the password prompt.

- Options:
  
  - Run the script from a terminal and type your password when prompted.
  
  - Add a sudoers rule for tcpdump (use `visudo`) to allow passwordless runs **only** for tcpdump:
    
    `alex ALL=(root) NOPASSWD: /usr/sbin/tcpdump`
    
    Replace `alex` and path as needed. Be careful editing sudoers.

### Snap-confinement for Chrome

- If Chrome is a snap package, it may be prevented from writing `SSLKEYLOGFILE` to arbitrary paths. Use a home directory path or install Chrome from the official .deb.

---

## Output & naming convention

- SSL key log: `captures/sslkeys-<timestamp>.log`

- SSL pcaps: `captures/<host>.pcap`, `captures/<host>.pcap1`, ...

- SSH proof files: `captures/proof-YYYYMMDD-HHMMSS.pcap`, rotated by size/time.

---

## Analysis tips

- Open the pcap in Wireshark and use display filters:
  
  - SSH traffic: `tcp.port == 22`
  
  - HTTPS (after decryption): `http` or `http.request`

- Use `tshark` to automate extraction (e.g. list unique source IPs hitting port 22):
  
  `tshark -r captures/proof-*.pcap -Y "tcp.port==22" -T fields -e ip.src | sort | uniq -c | sort -nr`

---

## Ethics & legal notice

This toolkit is for **authorized testing and learning only**. Do not capture traffic on networks you do not own or have permission to monitor. Recording or intercepting other people's traffic without explicit consent may be illegal. 

---

## License

Use MIT (copy into `LICENSE`) unless you prefer something else.

`MIT License  Copyright (c) 2025 Alex Permission is hereby granted, free of charge...`
