# AD TimeSync

A Bash utility for synchronizing the system clock of Kali Linux with an Active Directory domain controller, another NTP server, or the VirtualBox host.

It is designed for authorized Active Directory penetration-testing labs where Kerberos authentication may fail because of clock skew.

> **Warning**
>
> This project is intended only for authorized security assessments, CTF environments, cybersecurity training, and personal laboratories.

## Features

- Synchronizes the local system clock with a specified IP address or hostname.
- Helps resolve Kerberos clock-skew errors in Active Directory labs.
- Restores normal Linux NTP synchronization.
- Attempts to restore VirtualBox host-time synchronization.
- Falls back to normal system NTP when VirtualBox Guest Additions is unavailable.
- Displays local time, UTC time, and `timedatectl` status.
- Supports Kali Linux installed directly on hardware or inside a virtual machine.
- Uses only Bash and standard Linux utilities.

## Requirements

- Bash
- A systemd-based Linux distribution
- Root privileges for time synchronization
- `ntpdate` for target synchronization
- Optional: VirtualBox Guest Additions for host-time synchronization

Install `ntpdate` on Kali Linux:

```bash
sudo apt update
sudo apt install ntpdate -y
```

No `requirements.txt` file is required because this project is a Bash script.

## Installation

Clone the repository:

```bash
git clone https://github.com/anthonycallirgos/AD-TimeSync.git
cd AD-TimeSync
```

Make the script executable:

```bash
chmod +x timesync.sh
```

## Usage

```text
sudo ./timesync.sh normal
sudo ./timesync.sh host
sudo ./timesync.sh target <IP_or_hostname>
./timesync.sh status
```

## Synchronize with an Active Directory Domain Controller

Using an IP address:

```bash
sudo ./timesync.sh target 10.129.46.4
```

Using a hostname:

```bash
sudo ./timesync.sh target dc01.example.local
```

The target must provide an accessible NTP service.

This mode performs the following actions:

1. Stops VirtualBox host-time synchronization if available.
2. Stops active system NTP services.
3. Synchronizes the system clock with the specified target using `ntpdate`.
4. Displays the updated local and UTC time.

## Restore Normal System Time Synchronization

```bash
sudo ./timesync.sh normal
```

The script attempts to use one of the following services:

- `systemd-timesyncd`
- `chrony`
- `chronyd`
- `ntpsec`
- `ntp`

Only one available service is started.

This mode is suitable for Kali Linux installed directly on physical hardware or running in a virtual machine.

## Restore VirtualBox Host-Time Synchronization

```bash
sudo ./timesync.sh host
```

The script attempts to start one of the following VirtualBox Guest Additions services:

- `virtualbox-guest-utils.service`
- `vboxservice.service`
- `vboxadd-service.service`

If none of these services exists, the script automatically falls back to normal system NTP synchronization.

## Display Current Time Status

```bash
./timesync.sh status
```

This displays:

- Local time
- UTC time
- Time zone
- NTP synchronization status
- `timedatectl` information

The `status` command does not require root privileges.

## Why Time Synchronization Matters

Kerberos requires the client and domain controller clocks to be closely synchronized.

A significant time difference may cause errors such as:

```text
KRB_AP_ERR_SKEW
Clock skew too great
```

Synchronizing the Kali Linux system with the domain controller can resolve these errors in authorized Active Directory testing environments.

## Network Requirements

For target synchronization:

- The target must provide an NTP service.
- UDP port `123` must be reachable.
- The hostname must resolve correctly when a DNS name is used.
- Firewalls must allow NTP traffic between the Kali system and the target.

## Validate the Script

Check the Bash syntax:

```bash
bash -n timesync.sh
```

Analyze it with ShellCheck:

```bash
sudo apt install shellcheck -y
shellcheck timesync.sh
```

## Important Considerations

- The `target` mode changes the local system clock.
- Root privileges are required for `normal`, `host`, and `target`.
- The target must expose an accessible NTP service.
- VirtualBox Guest Additions may provide features beyond time synchronization.
- Stopping the VirtualBox service may temporarily affect shared clipboard, display resizing, drag and drop, or shared folders.
- Use `normal` or `host` after finishing the laboratory activity to restore regular synchronization.

## Disclaimer

This software is provided for educational and authorized security-testing purposes only.

The author assumes no responsibility for misuse, unauthorized activity, service disruption, configuration changes, data loss, or damage caused by this project.

Users are responsible for obtaining explicit authorization and complying with all applicable laws, organizational policies, and regulations.

## License

This project is licensed under the MIT License.
