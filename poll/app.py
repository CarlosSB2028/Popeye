"""Poll service: shows the ballot and pushes each vote to Redis.

Stand-in written for this portfolio copy (the school-provided application
code is not published). Run with `flask run` (see Dockerfile).
"""
import json
import os
import uuid

import redis
from flask import Flask, request

OPTIONS = {"a": "Tabs", "b": "Spaces"}
QUEUE = "votes"

app = Flask(__name__)
queue = redis.Redis(host=os.environ.get("REDIS_HOST", "localhost"),
                    port=int(os.environ.get("REDIS_PORT", "6379")),
                    socket_connect_timeout=2)

PAGE = """<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>Poll</title>
<style>
 body{{font-family:system-ui,sans-serif;max-width:28rem;margin:4rem auto;text-align:center}}
 button{{font-size:1.2rem;padding:.8rem 2rem;margin:.5rem;border-radius:.5rem;border:1px solid #888;cursor:pointer}}
 p.note{{color:#555}}
</style></head><body>
<h1>Tabs or spaces?</h1>
<form method="post">
 <input type="hidden" name="voter" value="{voter}">
 <button name="vote" value="a">{a}</button>
 <button name="vote" value="b">{b}</button>
</form>
<p class="note">{note}</p>
</body></html>"""


@app.route("/", methods=["GET", "POST"])
def index():
    voter = request.form.get("voter") or uuid.uuid4().hex
    note = ""
    if request.method == "POST":
        vote = request.form.get("vote")
        if vote not in OPTIONS:
            return "unknown option", 400
        queue.rpush(QUEUE, json.dumps({"voter_id": voter, "vote": vote}))
        note = f"Vote recorded: {OPTIONS[vote]}"
    return PAGE.format(voter=voter, note=note, **OPTIONS)


@app.route("/health")
def health():
    return "ok"
