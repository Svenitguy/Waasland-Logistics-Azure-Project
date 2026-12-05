import os
import struct
import socket
import pyodbc
from azure.identity import DefaultAzureCredential
from flask import Flask, render_template_string, request, redirect

app = Flask(__name__)

SQL_SERVER = os.getenv("SQL_SERVER_FQDN", "")
SQL_DB = os.getenv("SQL_DATABASE_NAME", "sqldb-wlcs-logistics-dev")

def get_db_connection():
    credential = DefaultAzureCredential()
    token_bytes = credential.get_token("https://windows.net").token.encode("UTF-16-LE")
    token_struct = struct.pack(f"<I{len(token_bytes)}s", len(token_bytes), token_bytes)
    conn_str = (
        f"Driver={{ODBC Driver 18 for SQL Server}};"
        f"Server=tcp:{SQL_SERVER},1433;"
        f"Database={SQL_DB};"
        f"Encrypt=yes;TrustServerCertificate=no;Connection Timeout=30;"
    )
    return pyodbc.connect(conn_str, attrs_before={1256: token_struct})

def init_db():
    conn = get_db_connection()
    cursor = conn.cursor()
    cursor.execute("""
        IF NOT EXISTS (SELECT * FROM sysobjects WHERE name='Vrachtbrieven' AND xtype='U')
        CREATE TABLE Vrachtbrieven (
            Id INT IDENTITY(1,1) PRIMARY KEY,
            VrachtbriefCode NVARCHAR(50),
            KlantBestemming NVARCHAR(150),
            Chauffeur NVARCHAR(100),
            Status NVARCHAR(50),
            BestandPad NVARCHAR(150)
        )
    """)
    cursor.execute("SELECT COUNT(*) FROM Vrachtbrieven")
    if cursor.fetchone()[0] == 0:
        seed_data = [
            ("WLCS-2026-8841", "Haven van Antwerpen - Kaai 1700 (Katoen Natie)", "Marc Peeters", "Onderweg", "\\\\stwlcs\\vrachtbrieven-en-pakbonnen\\8841.pdf"),
            ("WLCS-2026-8842", "Gent-Zeehaven - Kluizendok (Volvo Cars)", "Annelies De Smet", "Geladen", "\\\\stwlcs\\vrachtbrieven-en-pakbonnen\\8842.pdf"),
            ("WLCS-2026-8843", "Sint-Niklaas - Europark-Zuid", "Tom Janssens", "Afgeleverd", "\\\\stwlcs\\vrachtbrieven-en-pakbonnen\\8843.pdf"),
            ("WLCS-2026-8844", "Lokeren - Industriepark E17", "Sofie Vermeulen", "In Verwerking", "\\\\stwlcs\\vrachtbrieven-en-pakbonnen\\8844.pdf"),
            ("WLCS-2026-8845", "Waaslandhaven - Kallo Logistiek Park", "Koen Van Damme", "Afgeleverd", "\\\\stwlcs\\vrachtbrieven-en-pakbonnen\\8845.pdf"),
        ]
        cursor.executemany(
            "INSERT INTO Vrachtbrieven (VrachtbriefCode, KlantBestemming, Chauffeur, Status, BestandPad) VALUES (?, ?, ?, ?, ?)",
            seed_data
        )
    conn.commit()
    conn.close()

HTML_TEMPLATE = """
<!DOCTYPE html>
<html lang="nl">
<head>
    <meta charset="UTF-8">
    <title>WLCS - Intern Logistiek Portaal (Live SQL)</title>
    <style>
        body { font-family: 'Segoe UI', sans-serif; background: #0f172a; color: #f8fafc; margin: 0; padding: 30px; }
        .container { max-width: 1050px; margin: auto; }
        .header { background: #1e293b; padding: 25px; border-radius: 10px; border-left: 5px solid #38bdf8; }
        .badge { background: #166534; color: #bbf7d0; padding: 4px 10px; border-radius: 12px; font-size: 12px; }
        .badge-err { background: #991b1b; color: #fecaca; padding: 4px 10px; border-radius: 12px; font-size: 12px; }
        .grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 15px; margin-top: 20px; }
        .card { background: #1e293b; padding: 18px; border-radius: 8px; }
        form { background: #1e293b; padding: 20px; border-radius: 8px; margin-top: 20px; display: flex; gap: 10px; }
        input, select { padding: 10px; border-radius: 6px; border: 1px solid #334155; background: #0f172a; color: white; flex: 1; }
        button { padding: 10px 20px; background: #0284c7; color: white; border: none; border-radius: 6px; cursor: pointer; font-weight: bold; }
        table { width: 100%; border-collapse: collapse; margin-top: 20px; background: #1e293b; border-radius: 8px; overflow: hidden; }
        th, td { padding: 12px; text-align: left; border-bottom: 1px solid #334155; font-size: 14px; }
        th { background: #0284c7; color: white; }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>Waasland Logistics & Cloud Services (WLCS)</h1>
            <p>Intern Vrachtbrieven &amp; Vlootbeheer &bull;
            {% if db_connected %}
                <span class="badge">LIVE VERBONDEN MET AZURE SQL (MANAGED IDENTITY + PRIVATE LINK)</span>
            {% else %}
                <span class="badge-err">SQL STATUS: {{ error_msg }}</span>
            {% endif %}
            </p>
        </div>

        <div class="grid">
            <div class="card"><strong>Database Server:</strong><br>{{ sql_server }}</div>
            <div class="card"><strong>App Host (VNet):</strong><br>{{ hostname }}</div>
            <div class="card"><strong>Aantal Zendingen in SQL:</strong><br>{{ rows|length }} actieve dossiers</div>
        </div>

        <form method="POST" action="/add">
            <input type="text" name="code" placeholder="Code (bv. WLCS-2026-8846)" required>
            <input type="text" name="bestemming" placeholder="Klant & Bestemming" required>
            <input type="text" name="chauffeur" placeholder="Chauffeur" required>
            <select name="status">
                <option value="In Verwerking">In Verwerking</option>
                <option value="Geladen">Geladen</option>
                <option value="Onderweg">Onderweg</option>
                <option value="Afgeleverd">Afgeleverd</option>
            </select>
            <button type="submit">+ Zending Opslaan in SQL</button>
        </form>

        <table>
            <tr>
                <th>Vrachtbrief</th>
                <th>Klant / Bestemming</th>
                <th>Chauffeur</th>
                <th>Status</th>
                <th>SMB Pakbon Locatie</th>
            </tr>
            {% for r in rows %}
            <tr>
                <td><strong>{{ r.VrachtbriefCode }}</strong></td>
                <td>{{ r.KlantBestemming }}</td>
                <td>{{ r.Chauffeur }}</td>
                <td>{{ r.Status }}</td>
                <td><code>{{ r.BestandPad }}</code></td>
            </tr>
            {% endfor %}
        </table>
    </div>
</body>
</html>
"""

@app.route("/")
def index():
    try:
        init_db()
        conn = get_db_connection()
        cursor = conn.cursor()
        cursor.execute("SELECT VrachtbriefCode, KlantBestemming, Chauffeur, Status, BestandPad FROM Vrachtbrieven ORDER BY Id DESC")
        rows = cursor.fetchall()
        conn.close()
        return render_template_string(HTML_TEMPLATE, db_connected=True, rows=rows, sql_server=SQL_SERVER, hostname=socket.gethostname())
    except Exception as e:
        return render_template_string(HTML_TEMPLATE, db_connected=False, error_msg=str(e), rows=[], sql_server=SQL_SERVER, hostname=socket.gethostname())

@app.route("/add", methods=["POST"])
def add():
    code = request.form["code"]
    bestemming = request.form["bestemming"]
    chauffeur = request.form["chauffeur"]
    status = request.form["status"]
    pad = f"\\\\stwlcs\\vrachtbrieven-en-pakbonnen\\{code.split('-')[-1]}.pdf"
    conn = get_db_connection()
    cursor = conn.cursor()
    cursor.execute(
        "INSERT INTO Vrachtbrieven (VrachtbriefCode, KlantBestemming, Chauffeur, Status, BestandPad) VALUES (?, ?, ?, ?, ?)",
        (code, bestemming, chauffeur, status, pad)
    )
    conn.commit()
    conn.close()
    return redirect("/")

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)
