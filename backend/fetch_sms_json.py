#!/usr/bin/env python3
"""
Fetch and Verify SMS Data from JSON Storage
============================================
This script reads SMS data saved by the Flutter app and verifies the JSON structure.

JSON File Location (on Android device):
/data/user/0/com.kishore.expense_tracker/app_flutter/sms_data/sms_storage.json

How to get the JSON file to your PC:
1. Connect phone via USB
2. adb pull /data/user/0/com.kishore.expense_tracker/app_flutter/sms_data/sms_storage.json
3. Run this script with that path

Usage:
    python3 fetch_sms_json.py <path_to_sms_storage.json>
    python3 fetch_sms_json.py --status pending    # Get only pending messages
    python3 fetch_sms_json.py --sender INDBNK     # Get messages from specific sender
"""

import json
import sys
from pathlib import Path
from datetime import datetime
from typing import List, Dict, Any


class SMSDataVerifier:
    """Verify and analyze SMS data from JSON storage"""

    def __init__(self, json_file_path: str):
        self.json_file_path = Path(json_file_path)
        self.messages = []
        self.errors = []

    def load_json(self) -> bool:
        """Load and parse JSON file"""
        try:
            if not self.json_file_path.exists():
                self.errors.append(f"❌ File not found: {self.json_file_path}")
                return False

            with open(self.json_file_path, 'r', encoding='utf-8') as f:
                self.messages = json.load(f)

            if not isinstance(self.messages, list):
                self.errors.append("❌ JSON root is not a list")
                return False

            print(f"✓ Successfully loaded JSON: {self.json_file_path}")
            return True

        except json.JSONDecodeError as e:
            self.errors.append(f"❌ JSON decode error: {e}")
            return False
        except Exception as e:
            self.errors.append(f"❌ Error reading file: {e}")
            return False

    def verify_structure(self) -> bool:
        """Verify JSON structure and required fields"""
        required_fields = {'id', 'sender', 'body', 'timestamp', 'saved_at', 'status'}
        
        print("\n📋 Verifying JSON Structure...")
        print(f"Total messages: {len(self.messages)}")

        for idx, msg in enumerate(self.messages, 1):
            if not isinstance(msg, dict):
                self.errors.append(f"Message {idx}: Not a dictionary")
                continue

            missing_fields = required_fields - set(msg.keys())
            if missing_fields:
                self.errors.append(
                    f"Message {idx}: Missing fields {missing_fields}"
                )

        if self.errors:
            print(f"⚠️  Found {len(self.errors)} errors:")
            for error in self.errors:
                print(f"  {error}")
            return False

        print("✓ JSON structure is valid!")
        return True

    def get_statistics(self) -> Dict[str, Any]:
        """Calculate statistics from messages"""
        if not self.messages:
            return {}

        stats = {
            'total_messages': len(self.messages),
            'pending_messages': 0,
            'processed_messages': 0,
            'unique_senders': set(),
            'date_range': {
                'first_message': None,
                'last_message': None,
            }
        }

        timestamps = []

        for msg in self.messages:
            status = msg.get('status', 'unknown')
            if status == 'pending':
                stats['pending_messages'] += 1
            elif status == 'processed':
                stats['processed_messages'] += 1

            sender = msg.get('sender', 'Unknown')
            stats['unique_senders'].add(sender)

            timestamp = msg.get('timestamp')
            if timestamp:
                try:
                    timestamps.append(int(timestamp))
                except (ValueError, TypeError):
                    pass

        if timestamps:
            timestamps.sort()
            stats['date_range']['first_message'] = self.ms_to_datetime(timestamps[0])
            stats['date_range']['last_message'] = self.ms_to_datetime(timestamps[-1])

        stats['unique_senders'] = list(stats['unique_senders'])
        return stats

    @staticmethod
    def ms_to_datetime(timestamp_ms) -> str:
        """Convert milliseconds to readable datetime"""
        try:
            # Handle both string and int timestamps
            ts = int(timestamp_ms) if isinstance(timestamp_ms, str) else timestamp_ms
            dt = datetime.fromtimestamp(ts / 1000)
            return dt.strftime('%Y-%m-%d %H:%M:%S')
        except (ValueError, OSError, TypeError):
            return 'Invalid timestamp'

    def display_statistics(self) -> None:
        """Display statistics in readable format"""
        stats = self.get_statistics()

        if not stats:
            print("No statistics available")
            return

        print("\n📊 Statistics")
        print("=" * 60)
        print(f"Total Messages:      {stats['total_messages']}")
        print(f"Pending:             {stats['pending_messages']}")
        print(f"Processed:           {stats['processed_messages']}")
        print(f"Unique Senders:      {len(stats['unique_senders'])}")
        print(f"  Senders: {', '.join(stats['unique_senders'])}")

        if stats['date_range']['first_message']:
            print(f"\nDate Range:")
            print(f"  First Message:   {stats['date_range']['first_message']}")
            print(f"  Last Message:    {stats['date_range']['last_message']}")

    def display_messages(self, status: str = None, sender: str = None, limit: int = 10) -> None:
        """Display messages with optional filtering"""
        filtered = self.messages

        if status:
            filtered = [m for m in filtered if m.get('status') == status]
        if sender:
            filtered = [m for m in filtered if sender.upper() in m.get('sender', '').upper()]

        print(f"\n📨 Messages (showing {min(limit, len(filtered))} of {len(filtered)})")
        print("=" * 60)

        for idx, msg in enumerate(filtered[:limit], 1):
            print(f"\n[{idx}] {msg.get('sender', 'Unknown')}")
            print(f"    Status: {msg.get('status', 'unknown')}")
            print(f"    Time: {self.ms_to_datetime(msg.get('timestamp', 0))}")
            body = msg.get('body', '')
            if len(body) > 80:
                print(f"    Body: {body[:77]}...")
            else:
                print(f"    Body: {body}")
            print(f"    ID: {msg.get('id', 'N/A')}")

        if len(filtered) > limit:
            print(f"\n... and {len(filtered) - limit} more messages")

    def save_to_csv(self, output_path: str = 'sms_export.csv') -> None:
        """Export messages to CSV"""
        try:
            import csv
            output_path = Path(output_path)
            
            with open(output_path, 'w', newline='', encoding='utf-8') as f:
                if not self.messages:
                    print("No messages to export")
                    return

                writer = csv.DictWriter(
                    f,
                    fieldnames=['id', 'sender', 'body', 'timestamp', 'datetime', 'status', 'saved_at']
                )
                writer.writeheader()

                for msg in self.messages:
                    row = msg.copy()
                    row['datetime'] = self.ms_to_datetime(msg.get('timestamp', 0))
                    writer.writerow(row)

            print(f"✓ Exported {len(self.messages)} messages to {output_path}")
        except Exception as e:
            print(f"❌ Error exporting to CSV: {e}")


def main():
    """Main entry point"""
    # Parse command line arguments
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)

    json_file = sys.argv[1]
    status_filter = None
    sender_filter = None

    # Check for additional filters
    for i, arg in enumerate(sys.argv[2:], start=2):
        if arg == '--status' and i + 1 < len(sys.argv):
            status_filter = sys.argv[i + 1]
        elif arg == '--sender' and i + 1 < len(sys.argv):
            sender_filter = sys.argv[i + 1]

    # Initialize verifier
    verifier = SMSDataVerifier(json_file)

    # Load and verify
    if not verifier.load_json():
        print("\n❌ Failed to load JSON file")
        for error in verifier.errors:
            print(f"  {error}")
        sys.exit(1)

    # Verify structure
    if not verifier.verify_structure():
        sys.exit(1)

    # Display results
    verifier.display_statistics()
    verifier.display_messages(status=status_filter, sender=sender_filter, limit=10)

    # Export to CSV
    verifier.save_to_csv()

    print("\n✓ Verification complete!")


if __name__ == '__main__':
    main()
