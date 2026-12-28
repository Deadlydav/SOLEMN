#!/usr/bin/env python3
import sqlite3
import sys
import os

DB = "helpdesk.db"

def get_db():
    conn = sqlite3.connect(DB)
    conn.row_factory = sqlite3.Row
    return conn

def init_db():
    conn = get_db()
    with open("schema.sql") as f:
        conn.executescript(f.read())
    with open("seed.sql") as f:
        conn.executescript(f.read())
    conn.commit()
    conn.close()

def login(username, password):
    conn = get_db()
    cur = conn.execute("SELECT id, username, role, is_admin FROM users WHERE username=? AND password_hash=?", (username, password))
    row = cur.fetchone()
    conn.close()
    return row

def search_tickets(query, user):
    conn = get_db()
    sql = "SELECT id, title, status FROM tickets WHERE title LIKE ? OR description LIKE ?"
    like = f"%{query}%"
    cur = conn.execute(sql, (like, like))
    rows = cur.fetchall()
    conn.close()
    return rows

def list_tickets(user):
    conn = get_db()
    if user["is_admin"]:
        cur = conn.execute("SELECT id, title, status, requester_id, assignee_id FROM tickets")
    else:
        cur = conn.execute(
            "SELECT id, title, status, requester_id, assignee_id FROM tickets WHERE requester_id = ? OR assignee_id = ?",
            (user["id"], user["id"])
        )
    rows = cur.fetchall()
    conn.close()
    return rows

def get_secret(key):
    return os.environ.get(key.upper(), None)

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("usage: app.py [init|search|list|secret] ...")
        sys.exit(1)
    cmd = sys.argv[1]
    if cmd == "init":
        init_db()
        print("initialized")
    elif cmd == "search":
        user = login("alice", "alicepw")
        for row in search_tickets(sys.argv[2], user):
            print(dict(row))
    elif cmd == "list":
        user = login("alice", "alicepw")
        for row in list_tickets(user):
            print(dict(row))
    elif cmd == "secret":
        print(get_secret(sys.argv[2]))
