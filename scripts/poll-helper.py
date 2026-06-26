#!/usr/bin/env python3
"""poll-helper.py — Attend une réponse à un sondage Telegram
Usage: python3 poll-helper.py <token> <chat_id> <message_id> <timeout>

Fonctionnalités (P5) :
  - Timer visible dans la question du sondage
  - Rappel "Plus que Xs..." à 50% et 75% du timeout
  - Re-sondage via clavier en ligne après timeout

Retour: exit 0 si Oui, exit 1 si Non/Timeout/Annulé
"""
import json, sys, threading, time, urllib.request, urllib.parse

TOKEN = sys.argv[1]
CHAT_ID = sys.argv[2]
MSG_ID = int(sys.argv[3])
TIMEOUT = int(sys.argv[4])
OFFSET = 0
START = time.time()
DONE = threading.Event()
RESULT = [None]  # mutable for thread


def send_message(text, reply_markup=None):
    """Envoie un message Telegram (optionnellement avec clavier)."""
    payload = {
        "chat_id": CHAT_ID,
        "text": text,
        "parse_mode": "Markdown",
        "reply_to_message_id": MSG_ID,
    }
    if reply_markup:
        payload["reply_markup"] = json.dumps(reply_markup)

    data = urllib.parse.urlencode(payload).encode()
    url = f"https://api.telegram.org/bot{TOKEN}/sendMessage"
    try:
        urllib.request.urlopen(url, data=data, timeout=5)
    except Exception:
        pass


def remind_at(fraction, label):
    """Envoie un rappel à un pourcentage donné du timeout."""
    wait = TIMEOUT * fraction
    if DONE.wait(wait):
        return  # Already got answer
    remaining = int(TIMEOUT * (1 - fraction))
    send_message(f"⏳ *{label}* — plus que {remaining}s pour répondre...")


def send_retry_keyboard():
    """Envoie un clavier en ligne pour relancer ou annuler."""
    keyboard = {
        "inline_keyboard": [[
            {"text": "🔁 Relancer", "callback_data": "retry"},
            {"text": "❌ Annuler", "callback_data": "cancel"},
        ]]
    }
    send_message("⏰ *Sondage expiré*. Que faire ?", reply_markup=keyboard)


def listen_retry():
    """Écoute la réponse au clavier de re-sondage (5 minutes max)."""
    end = time.time() + 300
    local_offset = OFFSET
    while time.time() < end:
        try:
            url = f"https://api.telegram.org/bot{TOKEN}/getUpdates?offset={local_offset}&timeout=5"
            resp = urllib.request.urlopen(url, timeout=8)
            data = json.loads(resp.read())
            if not data.get("ok"):
                time.sleep(1)
                continue

            for update in data.get("result", []):
                cb = update.get("callback_query", {})
                cb_data = cb.get("data", "")
                cb_msg = cb.get("message", {})
                cb_chat = cb_msg.get("chat", {}).get("id")

                if cb_data and str(cb_chat) == str(CHAT_ID):
                    # Acknowledge the callback
                    ack_url = f"https://api.telegram.org/bot{TOKEN}/answerCallbackQuery"
                    ack_data = urllib.parse.urlencode({
                        "callback_query_id": cb["id"],
                        "text": "🔁 Relance..." if cb_data == "retry" else "❌ Annulé"
                    }).encode()
                    urllib.request.urlopen(ack_url, data=ack_data, timeout=5)

                    if cb_data == "retry":
                        return "retry"
                    else:
                        return "cancel"

                ofs = update.get("update_id", 0) + 1
                if ofs > local_offset:
                    local_offset = ofs

            time.sleep(0.5)

        except Exception:
            time.sleep(2)
            continue
    return "timeout"


# ── Lancer les rappels en arrière-plan ──
reminder_50 = threading.Thread(target=remind_at, args=(0.5, "Moitié du temps"), daemon=True)
reminder_75 = threading.Thread(target=remind_at, args=(0.75, "Presque fini"), daemon=True)
reminder_50.start()
reminder_75.start()

# ── Boucle principale : attendre la réponse au sondage ──
while True:
    elapsed = time.time() - START
    if elapsed > TIMEOUT:
        break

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
                DONE.set()
                if opt[0] == 0:
                    print("CONFIRME")
                    sys.exit(0)
                else:
                    print("BLOQUE")
                    sys.exit(1)

            ofs = update.get("update_id", 0) + 1
            if ofs > OFFSET:
                OFFSET = ofs

        time.sleep(1)

    except Exception as e:
        print(f"ERR: {e}", file=sys.stderr)
        time.sleep(2)
        continue

# ── Timeout : proposer un re-sondage ──
DONE.set()
print("TIMEOUT")
send_retry_keyboard()

# Attendre la réponse au clavier
retry_choice = listen_retry()

if retry_choice == "retry":
    # Relancer : exit avec code spécial 42 pour que send-poll.sh sache quoi faire
    print("RETRY")
    sys.exit(42)
else:
    print("CANCEL" if retry_choice == "cancel" else "TIMEOUT")
    sys.exit(1)