#!/usr/bin/env python3
"""
Extract SMS JSON from Android Device
====================================
Helper script to pull the SMS JSON file from Android device via ADB.

Prerequisites:
- ADB (Android Debug Bridge) installed
- Phone connected via USB
- USB Debugging enabled on phone
"""

import subprocess
import sys
from pathlib import Path


def run_adb_command(command: list) -> tuple[bool, str]:
    """Run ADB command and return success status and output"""
    try:
        result = subprocess.run(
            ['adb'] + command,
            capture_output=True,
            text=True,
            timeout=30
        )
        return result.returncode == 0, result.stdout + result.stderr
    except FileNotFoundError:
        return False, "ADB not found. Install Android SDK Platform Tools."
    except subprocess.TimeoutExpired:
        return False, "ADB command timed out"
    except Exception as e:
        return False, str(e)


def main():
    print("📱 Android SMS JSON Extractor")
    print("=" * 60)

    # Check ADB
    print("\n1. Checking ADB...")
    success, output = run_adb_command(['version'])
    if not success:
        print(f"❌ {output}")
        sys.exit(1)
    print("✓ ADB found")

    # Check devices
    print("\n2. Checking connected devices...")
    success, output = run_adb_command(['devices'])
    if not success or 'offline' in output:
        print(f"❌ {output}")
        print("\n⚠️  No devices found. Check:")
        print("  - USB cable connected")
        print("  - USB Debugging enabled on phone")
        print("  - Phone authorized this PC")
        sys.exit(1)
    print(output)

    # Pull JSON file
    print("\n3. Pulling SMS JSON from device...")
    remote_path = "/data/user/0/com.kishore.expense_tracker/app_flutter/sms_data/sms_storage.json"
    local_path = "backend/sms_storage.json"

    success, output = run_adb_command(['pull', remote_path, local_path])
    if not success:
        print(f"❌ Failed to pull file: {output}")
        print("\n⚠️  Make sure:")
        print("  - App is installed on device")
        print("  - App has run at least once and created the JSON file")
        print("  - Device is connected and debuggable")
        sys.exit(1)

    print(f"✓ Successfully pulled: {local_path}")
    print(f"  From device: {remote_path}")

    # Verify file
    file_path = Path(local_path)
    if file_path.exists():
        file_size = file_path.stat().st_size
        print(f"\n✓ File size: {file_size} bytes")
        print(f"\n✓ You can now run:")
        print(f"  python backend/fetch_sms_json.py {local_path}")
    else:
        print(f"\n❌ File not created")


if __name__ == '__main__':
    main()
