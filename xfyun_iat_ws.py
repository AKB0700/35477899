#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
xfyun_iat_ws.py (Windows-friendly)
From previous content: reads env vars and uploads audio chunks via WebSocket to iFlyTek iat service.
"""
from pathlib import Path
from dotenv import load_dotenv
import os
import base64
import json
import threading
import time
import wave
import sys
from websocket import WebSocketApp

# Load .env if present (python-dotenv, optional)
BASE_DIR = Path(__file__).parent
load_dotenv(dotenv_path=BASE_DIR / '.env', override=False)

WS_URL = os.getenv("XFYUN_WS_URL", "wss://itrans.xfyun.cn/v1/ai/service/v1/iat")
APPID = os.getenv("XFYUN_APPID", "你的APPID")
AUDIO_FILE = os.getenv("XFYUN_AUDIO_FILE", "sample_16k_mono.wav")
CHUNK_SIZE_BYTES = int(os.getenv("XFYUN_CHUNK_SIZE", "3200"))
BUSINESS = {
    "from": os.getenv("XFYUN_FROM", "ja"),
    "to": os.getenv("XFYUN_TO", "cn"),
    "ent": os.getenv("XFYUN_ENT", "intp65"),
    "aac": os.getenv("XFYUN_AAC", "audio/L16;rate=16000")
}
LOG_FILE = os.getenv("XFYUN_LOG", "xfyun.log")

def log(*args, **kwargs):
    txt = " ".join(str(a) for a in args)
    print(txt, **kwargs)
    try:
        with open(LOG_FILE, "a", encoding="utf-8") as f:
            f.write(txt + "\n")
    except Exception:
        pass

def create_frame_dict(status, audio_b64):
    return {
        "common": {"app_id": APPID},
        "business": BUSINESS,
        "data": {
            "status": status,
            "audio": audio_b64
        }
    }

def send_audio(ws: WebSocketApp, filename: str):
    try:
        wf = wave.open(filename, "rb")
    except FileNotFoundError:
        log("找不到音檔：", filename)
        ws.close()
        return

    channels = wf.getnchannels()
    sampwidth = wf.getsampwidth()
    framerate = wf.getframerate()
    log(f"音檔資訊 channels={channels}, sampwidth={sampwidth}, framerate={framerate}")
    if framerate != 16000 or channels != 1 or sampwidth != 2:
        log("警告：音檔格式非 16kHz, mono, 16-bit。請先轉檔或確認 Business.aac 與 chunk size。")

    status = 0
    while True:
        chunk = wf.readframes(CHUNK_SIZE_BYTES // sampwidth)
        if not chunk:
            frame = create_frame_dict(2, "")
            ws.send(json.dumps(frame))
            log("[SENT] status=2 (end frame)")
            break

        audio_b64 = base64.b64encode(chunk).decode("utf-8")
        frame = create_frame_dict(status, audio_b64)
        ws.send(json.dumps(frame))
        log(f"[SENT] status={status} chunk_bytes={len(chunk)} base64_len={len(audio_b64)}")

        if status == 0:
            status = 1
        time.sleep(0.04)

    wf.close()

def on_message(ws, message):
    try:
        data = json.loads(message)
    except Exception:
        log("[RECV] 非 JSON 回應：", message)
        return
    pretty = json.dumps(data, ensure_ascii=False, indent=2)
    log("[RECV]", pretty)

def on_error(ws, error):
    log("[ERROR]", error)

def on_close(ws, close_status_code, close_msg):
    log("[CLOSED] status:", close_status_code, "msg:", close_msg)

def on_open(ws):
    log("[OPEN] WebSocket established. Start sending audio in background thread.")

    def run():
        try:
            send_audio(ws, AUDIO_FILE)
        except Exception as e:
            log("送檔失敗：", e)
        finally:
            time.sleep(1.0)
            log("關閉 websocket 連線")
            ws.close()

    threading.Thread(target=run, daemon=True).start()

def main():
    if APPID in ("", "你的APPID"):
        log("警告：APPID 未設定或仍為預設，請設置 XFYUN_APPID 或在 .env 中填入。")
    log("Connecting to", WS_URL)
    wsapp = WebSocketApp(WS_URL,
                         on_open=on_open,
                         on_message=on_message,
                         on_error=on_error,
                         on_close=on_close)
    wsapp.run_forever()

if __name__ == "__main__":
    main()
