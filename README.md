# Pentest-Bootstrap

> Automated offensive security workstation bootstrapper for Kali Linux, Ubuntu, and Debian.

<p align="center">
  <img src="https://img.shields.io/badge/platform-kali%20%7C%20ubuntu%20%7C%20debian-blue?style=for-the-badge">
  <img src="https://img.shields.io/badge/bash-automation-green?style=for-the-badge">
  <img src="https://img.shields.io/badge/license-MIT-red?style=for-the-badge">
  <img src="https://img.shields.io/badge/status-active-success?style=for-the-badge">
</p>

---

## Overview

`Pentest-Bootstrap` is a professional cybersecurity environment provisioning script designed to automate the setup of a complete offensive security workstation.

The project installs and configures:

* Reconnaissance tooling
* Web application pentesting tools
* Active Directory tooling
* Mobile security tooling
* Wireless security utilities
* Dockerized security labs
* Wordlists and automation frameworks
* Modern Go-based reconnaissance ecosystem

Designed for:

* Ethical hackers
* Bug bounty hunters
* Red teamers
* Cybersecurity students
* Security researchers
* Lab environments

---

# Features

## Fully Automated Setup

* One-command installation workflow
* Automatic dependency handling
* Tool verification after installation
* Checkpoint-based progress tracking

## Offensive Security Toolkit

Installs:

* Recon tools
* Web exploitation tooling
* Password attack tooling
* Active Directory tooling
* Mobile pentesting utilities
* Wireless assessment tools
* OSINT utilities

## Modern Security Ecosystem

Includes:

* ProjectDiscovery tooling
* Docker integration
* Python virtual environments
* Go environment setup
* Ruby tooling support

## Operational Enhancements

* Logging support
* PATH auto-configuration
* Docker group configuration
* Wireshark permissions setup
* Workspace directory generation

---

# Supported Operating Systems

| Distribution | Supported |
| ------------ | --------- |
| Kali Linux   | ✅         |
| Ubuntu       | ✅         |
| Debian       | ✅         |

> Debian-based systems only.

---

# Installed Tool Categories

## Recon & Enumeration

* subfinder
* amass
* httpx
* naabu
* dnsx
* katana
* uncover
* assetfinder
* gau
* waybackurls
* chaos

---

## Web Application Pentesting

* ffuf
* nuclei
* sqlmap
* dalfox
* gobuster
* feroxbuster
* wfuzz
* dirsearch
* whatweb
* wpscan

---

## Active Directory & Internal

* impacket
* responder
* enum4linux
* smbclient
* evil-winrm
* kerbrute
* crackmapexec

---

## Network & Infrastructure

* nmap
* masscan
* RustScan
* bettercap
* wireshark
* testssl.sh

---

## Password Attacks

* hashcat
* john

---

## Mobile Security

* MobSF
* adb
* Frida
* objection

---

## Wireless Security

* aircrack-ng

---

## OSINT & Automation

* recon-ng
* theHarvester
* EyeWitness

---

## Wordlists

* SecLists
* PayloadsAllTheThings
* fuzzdb

---

# Installation

## Clone Repository

```bash
git clone https://github.com/YOUR_USERNAME/pentest-bootstrap.git
cd pentest-bootstrap
```

---

## Run Installer

```bash
sudo bash tool-installer.sh
```

---

# Usage Modes

| Flag           | Description                 |
| -------------- | --------------------------- |
| `--full`       | Full installation (default) |
| `--minimal`    | Minimal environment         |
| `--recon-only` | Reconnaissance tooling only |
| `--web-only`   | Web pentesting tooling only |

Example:

```bash
sudo bash tool-installer.sh --recon-only
```

> Current implementation defaults to full installation behavior. Selective module execution is planned in future releases.

---

# Workspace Structure

The installer automatically creates:

```bash
~/tools
~/labs
~/loot
~/reports
~/screenshots
~/notes
~/targets
```

---

# Logging

Installation logs are stored at:

```bash
/var/log/cybertoolbox-install.log
```

---

# Python Virtual Environment

The installer creates a dedicated Python environment:

```bash
/opt/pentest-venv
```

Activate it using:

```bash
source /opt/pentest-venv/bin/activate
```

---

# MobSF Usage

Run MobSF with Docker:

```bash
docker run -it -p 8000:8000 opensecurity/mobile-security-framework-mobsf:latest
```

---

# Roadmap

## Planned Improvements

* [ ] Modular installer architecture
* [ ] Parallel installation engine
* [ ] YAML configuration support
* [ ] Tool profile system
* [ ] TUI installer
* [ ] Dockerized lab deployment
* [ ] Cloud security tooling profiles
* [ ] Update & rollback functionality
* [ ] Dry-run mode
* [ ] Uninstaller support

---

# Screenshots

> Screenshots and installation demos coming soon.

Recommended additions:

* terminal installation screenshots
* workflow GIFs
* demo videos
* tool verification screenshots

---

# Disclaimer

This project is intended strictly for:

* educational purposes,
* authorized penetration testing,
* lab environments,
* and legal security research.

You are responsible for complying with all applicable laws and regulations.

Unauthorized use against systems you do not own or have permission to test is prohibited.

---

# License

MIT License

---

# Contributing

Pull requests, improvements, and feature suggestions are welcome.

If you'd like to contribute:

1. Fork the repository
2. Create a feature branch
3. Submit a pull request

---

# Author

Built for the cybersecurity community by Ashish.

---

# GitHub Topics

```text
cybersecurity
pentesting
kali-linux
ethical-hacking
redteam
offsec
bugbounty
linux
bash
automation
security-tools
recon
web-security
active-directory
mobile-security
docker
```
