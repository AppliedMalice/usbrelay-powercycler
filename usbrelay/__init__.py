"""usbrelay — control a USB-HID power relay for autonomous power-cycling."""
from .cli import (
    RELAY_VID, RELAY_PID, CMD_COIL_ON, CMD_COIL_OFF,
    detect_node, device_power, power_cycle, coil, send, main,
)

__version__ = "0.1.0"

__all__ = [
    "RELAY_VID", "RELAY_PID", "CMD_COIL_ON", "CMD_COIL_OFF",
    "detect_node", "device_power", "power_cycle", "coil", "send", "main",
    "__version__",
]
