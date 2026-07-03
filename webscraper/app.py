from flask import Flask, request, redirect, jsonify
from flask_apscheduler import APScheduler
import pandas as pd
import json 
import requests
from datetime import datetime
from bson.objectid import ObjectId
import psycopg2

app = Flask(__name__)

conn = psycopg2.connect(database="test",
                        host="scholarship-database",
                        user="test",
                        password="db_pass",
                        port="5432")

cursor = conn.cursor()

with open("./scholarship.json") as file:
    file_data = json.load(file)

query_sql = """
insert into table1 select * from
json_populate_record(NULL::scholarship, %s);
"""

cursor.execute(query_sql, (file_data,))

@app.route("/", methods=("GET", "POST"))
def index():
    return "Hello World"

if __name__ == "__main__":

    app.run(host="0.0.0.0", port=6000, debug=True)