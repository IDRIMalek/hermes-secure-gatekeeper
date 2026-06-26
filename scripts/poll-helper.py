#!/usr/bin/env python3
"""poll-helper.py — Attend une reponse a un sondage Telegram
Usage: python3 poll-helper.py <token> <chat_id> <message_id> <timeout>

Retour: exit 0 si Oui, exit 1 si Non/Timeout
"""
import json, sys, time, urllib.request

TOKEN = sys.argv[1]
CHAT_ID = sys.argv[2]
MSG_ID = int(sys.argv[3])
TIMEOUT = int(sys.argv[4])
OFFSET = 0
START = time.time()

while True:
    elapsed = time.time() - START
    if elapsed > TIMEOUT:
        print("TIMEOUT")
        sys.exit(1)

    try:
        url = f"https://api.telegram.org/bot{TOKEN}/getUpdates?offset={OFFSET}&timeout=5"
        resp = urllib.request.urlopen(url, timeout=8)
        data = json.loads(resp.read())

        if not data.get("ok"):
            time.sleep(2)
            continue

        for update in data.get("result", []):
            pa = update.get("poll_answer", {})
            pid = pa.get("poll_id", "")
            opt = pa.get("option_ids", [])

            if pid and opt:
                if opt[0] == 0:
                    print("CONFIRME")
                    sys.exit(0)
                else:
                    print("BLOQUE")
                    sys.exit(1)

            ofs = update.get("update_id", 0) + 1
            if ofs:
                OFFSET = ofs

        time.sleep(1)

    except Exception as e:
        print(f"ERR: {e}", file=sys.stderr)
        time.sleep(2)
        continue