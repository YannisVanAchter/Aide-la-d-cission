from .init import download_database, DB_PATH
import sqlite3


def load():
    conn = sqlite3.connect(DB_PATH)
    
    download_database(conn)
    
    conn.close()

load()