_This project has been created as part of the 42 curriculum by atinoco-._

# Born2beRoot 🖥️

A deep-dive into Linux system administration by building and hardening a Debian server from scratch inside a virtual machine. No graphical interface. No shortcuts. Just the terminal, the man pages, and a growing understanding of how real servers work.

---

## Description

Born2beRoot is a 42 School project that puts you in the role of a sysadmin for the first time. You set up a headless Linux server (no GUI allowed), lock it down with strict security rules, automate monitoring, and learn to justify every technical decision you make, because during the defense, you'll be asked to explain all of it.

The deliverable isn't code. It's a running, properly configured virtual machine and a single `signature.txt` file containing the SHA-1 hash of your virtual disk: proof that what you submit is exactly what you built.

---

## Technical Choices & Why

### Debian over Rocky Linux
Debian was chosen for its stability, community documentation, and gentle learning curve for system administration beginners. Rocky Linux (an enterprise-grade Red Hat derivative) uses a more complex security model and package ecosystem (DNF/YUM vs APT) that would have added friction without adding pedagogical value at this stage.

### AppArmor over SELinux
Both are mandatory access control (MAC) systems that restrict what programs can do. The key difference is their model:
- **AppArmor** uses a **path-based** approach: *"this program can only access these specific folders."*
- **SELinux** uses a **label-based** approach: every file and process has a security label, and rules are defined by label relationships.

AppArmor comes pre-installed and active on Debian, making it the natural fit here. SELinux is the required choice on Rocky and is significantly harder to configure correctly.

### UFW over firewalld
UFW (Uncomplicated Firewall) is the standard firewall frontend on Debian-based systems. It wraps `iptables` in a clean, readable interface. `firewalld` is the equivalent tool for Rocky/Red Hat environments. Since this project runs Debian, UFW was the correct and natural choice.

---

## What Was Built & Configured

### Virtual Machine Setup
- Created a VirtualBox VM with a 15 GB dynamically allocated VDI disk
- Installed Debian with **no graphical interface** (X.org and all desktop environments forbidden)
- Disk partitioned using **LVM (Logical Volume Manager)** with full encryption: `/boot`, `/`, `/home`, `/var`, `/tmp`, and swap as separate volumes

### SSH Hardening
- SSH service configured to run on **port 4242** (not the default 22)
- **Root login via SSH disabled**: access requires a normal user account, then `sudo` for elevated commands
- Configuration file: `/etc/ssh/sshd_config`

### Firewall (UFW)
- UFW installed and enabled at boot
- Only **port 4242** open by default
- Additional ports can be opened when needed (e.g., for the bonus WordPress setup)

```bash
sudo ufw allow 4242        # open a port
sudo ufw status numbered   # view active rules
sudo ufw delete 2          # remove rule by number
```

### Strong Password Policy
Two configuration files work together to enforce this:

**`/etc/login.defs`** | Expiration rules:
```
PASS_MAX_DAYS   30     # password expires every 30 days
PASS_MIN_DAYS   2      # must wait 2 days before changing again
PASS_WARN_AGE   7      # warning sent 7 days before expiry
```

**`/etc/pam.d/common-password`** | Complexity rules via `libpam-pwquality`:
```
minlen=10        # minimum 10 characters
ucredit=-1       # at least 1 uppercase letter
lcredit=-1       # at least 1 lowercase letter
dcredit=-1       # at least 1 digit
maxrepeat=3      # no more than 3 consecutive identical characters
reject_username  # cannot contain the username
difok=7          # at least 7 characters different from old password (non-root)
```

After setting policies, all existing account passwords were updated:
```bash
sudo chage -M 30 -m 2 -W 7 username
sudo passwd username
```

### sudo Configuration
Edited via `visudo`: safe editor that validates syntax before saving:

```bash
Defaults  passwd_tries=3
Defaults  badpass_message="Wrong password! Try again carefully."
Defaults  logfile="/var/log/sudo/sudo.log"
Defaults  log_input
Defaults  log_output
Defaults  requiretty
Defaults  secure_path="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/snap/bin"
```

Key rules:
- **3 attempts max** before sudo locks out
- **Custom error message** on wrong password
- **All inputs and outputs logged** to `/var/log/sudo/sudo.log`
- **TTY required**: sudo cannot be called from non-interactive scripts (blocks some automated attacks)
- **secure_path**: sudo only searches trusted directories, preventing execution of malicious binaries placed elsewhere

### User & Group Management
```bash
sudo adduser newuser               # create a user
sudo groupadd evaluating           # create a group
sudo usermod -aG sudo newuser      # add user to sudo group
sudo usermod -aG user42 newuser    # add user to user42 group
groups newuser                     # verify memberships
getent passwd newuser              # confirm user exists
```

---

## The Monitoring Script

`monitoring.sh` is a Bash script that runs at boot and every 10 minutes, broadcasting live system information to all logged-in terminals using `wall`.

### What it displays: [monitoring.sh](monitoring.sh)

### Sample output:
```
Broadcast message from root@atinoco-42 (tty1) (Sun Apr 05 10:00:00 2026):

#Architecture: Linux atinoco-42 6.1.0-18-amd64 #1 SMP Debian 6.1.76-1 (2024-02-01) x86_64 GNU/Linux
#CPU physical: 1
#vCPU: 1
#Memory Usage: 189/1971MB (9.59%)
#Disk Usage: 1782/14Gb (13%)
#CPU load: 0.2%
#Last boot: 2026-04-05 09:45
#LVM use: yes
#Connections TCP: 1 ESTABLISHED
#User log: 1
#Network: IP 10.0.2.15 (08:00:27:4a:9b:c1)
#Sudo: 17 cmd
```

### How it's scheduled

Rather than using a traditional cron time expression, a wrapper script (`monitoring_loop.sh`) handles the timing logic:

```bash
#!/bin/bash
sleep 30                            # wait 30s after boot before first run
/usr/local/bin/monitoring.sh        # run immediately
while true; do
    sleep 600                       # wait 10 minutes
    /usr/local/bin/monitoring.sh    # run again
done
```

This wrapper is then triggered at system startup via root's crontab:
```bash
sudo crontab -e
# add:
@reboot /usr/local/bin/monitoring_loop.sh &
```

To stop the script without modifying it:
```bash
pgrep -f monitoring_loop.sh   # get the PID
sudo kill <PID>                # stop the process
```

---

## Key Concepts Learned

**Virtualization** | How VMs emulate hardware and run isolated operating systems on top of a host machine. Why `.vdi` disk files can be hashed to prove integrity.

**LVM (Logical Volume Manager)** | The three-layer model: Physical Volumes (the raw disks) → Volume Groups (the storage pool) → Logical Volumes (the flexible partitions). Why this is better than fixed partitioning for real servers.

**Disk Encryption** | How LUKS encryption makes a disk appear as random noise without the correct passphrase. The trade-off between security and convenience at boot.

**SSH protocol** | Public-key cryptography in practice. Why running SSH on a non-default port and disabling root login are standard hardening steps.

**Firewalls & ports** | The concept of 65,535 network ports and why blocking all but what's needed is the right default. How UFW abstracts iptables rules.

**PAM (Pluggable Authentication Modules)** | How Linux authentication is modular and configurable. How `pam_pwquality` hooks into the password change process.

**sudo vs su** | The principle of least privilege. Why temporary, logged, single-command elevation is safer than staying logged in as root.

**Cron & process management** | Time-based job scheduling with `@reboot`. PIDs, process trees, and how to stop a running script without touching its file.

**System calls & proc filesystem** | Reading CPU, memory, and network state directly from `/proc/cpuinfo`, `free`, `ss`, and `journalctl`.

**AppArmor & mandatory access control** | Why confining what processes can do (even if compromised) is a defense-in-depth strategy.

---

## Verification Commands

```bash
lsblk                                          # encrypted partition layout
sudo lvdisplay                                 # LVM volumes
cat /etc/os-release                            # OS version
sudo systemctl status apparmor                 # AppArmor running
hostname                                       # machine hostname
groups username                                # user group memberships
sudo ss -tunlp | grep ssh                      # SSH on port 4242
sudo ufw status                                # firewall rules
sudo chage -l username                         # password expiry settings
sudo cat /etc/sudoers                          # sudo configuration
sudo cat /var/log/sudo/sudo.log                # sudo activity log
sudo crontab -l                                # scheduled jobs
```

---

## Submission

Only one file is submitted to the Git repository: `signature.txt`, containing the SHA-1 hash of the virtual disk file. This allows evaluators to verify the VM hasn't been modified between sessions.

```bash
sha1sum atinoco-42.vdi > signature.txt
```

> ⚠️ The VM must not be started after generating the signature. Any write operation changes the hash.

---

## Visual Guide

[Born2beRoot Evaluation Walkthrough](https://www.youtube.com/watch?v=VE7X5d19svc): This video walks you through the required and optional configurations for the Born2beRoot evaluation, using clear and detailed visuals.
