import struct
import argparse
import json
import sys


CT_MARKER_TT = 0xABAD
CT_MARKER_RC = 0xABAE
CT_MARKER_PCF = 0x891D

PCF_TYPE_INTEGRATE = 0
PCF_TYPE_INTEGRATE_P = 1
PCF_TYPE_COLD_START = 2
PCF_TYPE_COLD_START_P = 3
PCF_TYPE_ASYNC = 4
PCF_TYPE_ASYNC_P = 5


def build_pcf_frame(domain, pcf_type, membership, clock_value, cycle, priority=0):
    frame = bytearray(64)
    frame[0:6] = b'\x01\x00\x5e\x00\x00\x01'
    frame[6:12] = b'\x00\x1a\xc0\x00\x00\x01'
    struct.pack_into('>H', frame, 12, CT_MARKER_PCF)
    frame[14] = (domain << 4) | (pcf_type & 0x7)
    frame[15] = priority & 0xFF
    struct.pack_into('>Q', frame, 16, clock_value)
    struct.pack_into('>Q', frame, 24, membership)
    struct.pack_into('>H', frame, 32, cycle)
    frame[34:36] = b'\x00\x00'
    frame[36:60] = b'\x00' * 24
    return bytes(frame)


def build_tt_frame(vl_id, payload, domain=0):
    frame = bytearray(14 + 4 + len(payload))
    frame[0:6] = b'\x01\x00\x5e\x00\x00\x01'
    frame[6:12] = b'\x00\x1a\xc0\x00\x00\x01'
    struct.pack_into('>H', frame, 12, CT_MARKER_TT)
    struct.pack_into('>H', frame, 14, vl_id)
    frame[16:16+len(payload)] = payload
    return bytes(frame)


def build_rc_frame(vl_id, payload, domain=0):
    frame = bytearray(14 + 4 + len(payload))
    frame[0:6] = b'\x01\x00\x5e\x00\x00\x01'
    frame[6:12] = b'\x00\x1a\xc0\x00\x00\x01'
    struct.pack_into('>H', frame, 12, CT_MARKER_RC)
    struct.pack_into('>H', frame, 14, vl_id)
    frame[16:16+len(payload)] = payload
    return bytes(frame)


def parse_schedule_file(filepath):
    with open(filepath, 'r') as f:
        data = json.load(f)

    entries = []
    for e in data.get('schedule', []):
        entries.append({
            'integration_cycle': e.get('integration_cycle', 0),
            'vl_id': e.get('vl_id', 0),
            'trigger_time_ns': e.get('trigger_time_ns', 0),
            'channel_mask': e.get('channel_mask', 1),
            'frame_type': e.get('frame_type', 0),
        })

    return {
        'num_entries': len(entries),
        'cluster_cycle_len': data.get('cluster_cycle_len', 1000),
        'entries': entries,
    }


def main():
    parser = argparse.ArgumentParser(description='TTE Frame Builder & Schedule Parser')
    sub = parser.add_subparsers(dest='command')

    pcf_parser = sub.add_parser('pcf', help='Build PCF frame')
    pcf_parser.add_argument('--domain', type=int, default=0)
    pcf_parser.add_argument('--type', type=int, default=0)
    pcf_parser.add_argument('--clock', type=int, default=0)
    pcf_parser.add_argument('--membership', type=int, default=0)
    pcf_parser.add_argument('--cycle', type=int, default=0)
    pcf_parser.add_argument('--output', '-o', default=None)

    tt_parser = sub.add_parser('tt', help='Build TT frame')
    tt_parser.add_argument('--vl-id', type=int, required=True)
    tt_parser.add_argument('--payload', type=str, default='')
    tt_parser.add_argument('--output', '-o', default=None)

    rc_parser = sub.add_parser('rc', help='Build RC frame')
    rc_parser.add_argument('--vl-id', type=int, required=True)
    rc_parser.add_argument('--payload', type=str, default='')
    rc_parser.add_argument('--output', '-o', default=None)

    sched_parser = sub.add_parser('schedule', help='Parse schedule JSON')
    sched_parser.add_argument('file', type=str)
    sched_parser.add_argument('--output', '-o', default=None)

    args = parser.parse_args()

    if args.command == 'pcf':
        frame = build_pcf_frame(args.domain, args.type, args.membership,
                                args.clock, args.cycle)
    elif args.command == 'tt':
        payload = bytes.fromhex(args.payload) if args.payload else b'\x00' * 46
        frame = build_tt_frame(args.vl_id, payload)
    elif args.command == 'rc':
        payload = bytes.fromhex(args.payload) if args.payload else b'\x00' * 46
        frame = build_rc_frame(args.vl_id, payload)
    elif args.command == 'schedule':
        result = parse_schedule_file(args.file)
        frame = None
        output = json.dumps(result, indent=2)
        if args.output:
            with open(args.output, 'w') as f:
                f.write(output)
        else:
            print(output)
        return
    else:
        parser.print_help()
        return

    if args.output:
        with open(args.output, 'wb') as f:
            f.write(frame)
        print(f"Frame written to {args.output} ({len(frame)} bytes)")
    else:
        print(frame.hex())


if __name__ == '__main__':
    main()
