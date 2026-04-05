#!/bin/bash

# Architecture and kernel version (prints system architecture + kernel version + hostname)
arch=$(uname -a)

# Physical processors (counts how many physical CPUs exist)
pcpu=$(grep "physical id" /proc/cpuinfo | sort | uniq | wc -l)

# Virtual processors (counts how many vCPU threads the machine has)
vcpu=$(grep "^processor" /proc/cpuinfo | wc -l)

# RAM usage
ram_total=$(free -m | awk '$1 == "Mem:" {print $2}')
ram_used=$(free -m | awk '$1 == "Mem:" {print $3}')
ram_percent=$(free | awk '$1 == "Mem:" {printf("%.2f"), $3/$2*100}')

# Disk usage
disk_total=$(df -BG | grep '^/dev/' | grep -v '/boot$' | awk '{ft += $2} END {print ft}')
disk_used=$(df -BM | grep '^/dev/' | grep -v '/boot$' | awk '{ut += $3} END {print ut}')
disk_percent=$(df -BM | grep '^/dev/' | | awk '{ut += $3} {ft+= $2} END {printf("%d"), ut/ft*100}')

# CPU load
cpu_load=$(top -bn1 | grep '^%Cpu' | cut -c 9- | xargs | awk '{printf("%.1f%%"), $1 + $3}')

# Last boot
last_boot=$(who -b | awk '$1 == "system" {print $3 " " $4}')

# LVM use
lvm_use=$(if [ $(lsblk | grep "lvm" | wc -l) -eq 0 ]; then echo no; else echo yes; fi)

# TCP connections
tcp_conn=$(ss -neopt state established | wc -l)

# User log
user_log=$(users | wc -w)

# Network IP and MAC
ip=$(hostname -I)
mac=$(ip link show | grep "link/ether" | awk '{print $2}')

# Total sudo commands
sudo_cmd=$(journalctl _COMM=sudo | grep COMMAND | wc -l)

wall "	#Architecture: $arch
	#CPU physical: $pcpu
	#vCPU: $vcpu
	#Memory Usage: $ram_used/${ram_total}MB ($ram_percent%)
	#Disk Usage: $disk_used/${disk_total}Gb ($disk_percent%)
	#CPU load: $cpu_load
	#Last boot: $last_boot
	#LVM use: $lvm_use
	#Connections TCP: $tcp_conn ESTABLISHED
	#User log: $user_log
	#Network: IP $ip($mac)
	#Sudo: $sudo_cmd cmd"
