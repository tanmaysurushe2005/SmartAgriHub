# =============================================================
# SmartAgriHub — db.py
# Database connection helper for MySQL
# =============================================================
# Usage:
#   from db import get_connection
#   conn = get_connection()
#   cursor = conn.cursor(dictionary=True)
#   cursor.execute("SELECT * FROM Farmers")
#   rows = cursor.fetchall()
#   cursor.close()
#   conn.close()
# =============================================================

import mysql.connector
from mysql.connector import Error

# ── Database configuration ──────────────────────────────────
DB_CONFIG = {
    'host':     'localhost',
    'user':     'root',           # Change to your MySQL username
    'password': 'root',                  # Change to your MySQL password
    'database': 'smartagrihub',
    'port':     3306,
    'autocommit': True,
}

def get_connection():
    """
    Returns a new MySQL connection using the config above.
    Each request gets its own connection (simple & safe).
    Call conn.close() when done.
    """
    try:
        conn = mysql.connector.connect(**DB_CONFIG)
        if conn.is_connected():
            return conn
    except Error as e:
        print(f"[DB ERROR] Could not connect to MySQL: {e}")
        raise e
