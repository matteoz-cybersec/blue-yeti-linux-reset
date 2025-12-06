# Blue Yeti Reset Script

A bash script to reset the Blue Yeti USB microphone on Linux systems, with optional systemd service for automatic reset on boot.

## Features

- Reset Blue Yeti microphone via USB unbind/bind
- Interactive menu for easy operation
- Optional systemd service for automatic reset on boot
- Progress indicators for better user experience

## Installation

1. Make the script executable:
   ```bash
   chmod +x reset-blue-yeti.sh
   ```

2. Run the script:
   ```bash
   ./reset-blue-yeti.sh
   ```

3. Use the menu to:
   - Reset the microphone immediately
   - Toggle boot activation (requires sudo)

## Files

- `reset-blue-yeti.sh` - Main script with interactive menu
- `reset-blue-yeti.service` - Systemd service file template

## Requirements

- Linux system with systemd
- sudo/root access (for systemd service installation)
- Blue Yeti microphone (VID: 046d, PID: 0ab7)

## License

See LICENSE file (if applicable)

