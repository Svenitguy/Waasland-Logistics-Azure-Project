import os
import socket
from datetime import datetime
from flask import Flask, render_template_string

app = Flask(__name__)

HTML_TEMPLATE = """
<!DOCTYPE html>
<html lang="nl">
<head>
    <meta charset="UTF-8">
    <title>WLCS - Intern Logistiek Portaal</title>
    <style>
        body { font-family: 'Segoe UI', sans-serif; background: #0f172a; color: #f8fafc; margin: 0; padding: 40px; }
        .container { max-width: 900px; margin: auto; }
        .header { background: #1e293b; padding: 25px; border-radius: 10px; border-left: 5px solid #38bdf8; }
        .grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 20px; margin-top: 25px; }
        .card { background: #1e293b; padding: 20px; border-radius: 8px; }
        .badge { background: #166534; color: #bbf7d0; padding: 4px 10px; border-radius: 12px; font-size: 12px; }
        table { width: 100%; border-collapse: collapse; margin-top: 25px; background: #1e293b; border-radius: 8px; overflow: hidden; }
        th, td { padding: 14px; text-align: left; border-bottom: 1px solid #334155; }
        th { background: #0284c7; color: white; }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>Waasland Logistics & Cloud Services (WLCS)</h1>
            <p>Intern Bedrijfsportaal &bull; Zero-Trust Private Network <span class="badge">BEVEILIGD VIA PRIVATE ENDPOINT</span></p>
        </div>

        <div class="grid">
            <div class="card">
                <h3>Omgeving</h3>
                <p>{{ env_name }}</p>
            </div>
            <div class="card">
                <h3>Server Host</h3>
                <p>{{ hostname }}</p>
            </div>
            <div class="card">
                <h3>Actieve Vrachtbrieven</h3>
                <p>142 Zendingen (Vandaag)</p>
            </div>
        </div>

        <table>
            <tr>
                <th>Vrachtbrief ID</th>
                <th>Klant / Bestemming</th>
                <th>Status</th>
                <th>Opslaglocatie</th>
            </tr>
            <tr>
                <td>WLCS-2026-8841</td>
                <td>Haven van Antwerpen - Kaai 1700</td>
                <td>Onderweg</td>
                <td>vrachtbrieven-en-pakbonnen (SMB)</td>
            </tr>
            <tr>
                <td>WLCS-2026-8842</td>
                <td>Gent-Zeehaven - Kluizendok</td>
                <td>Geladen</td>
                <td>vrachtbrieven-en-pakbonnen (SMB)</td>
            </tr>
            <tr>
                <td>WLCS-2026-8843</td>
                <td>Sint-Niklaas - Europark-Zuid</td>
                <td>Afgeleverd</td>
                <td>vrachtbrieven-en-pakbonnen (SMB)</td>
            </tr>
        </table>
    </div>
</body>
</html>
"""

@app.route("/")
def index():
    return render_template_string(
        HTML_TEMPLATE,
        env_name=os.getenv("APP_ENVIRONMENT", "WLCS-Dev"),
        hostname=socket.gethostname()
    )

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)
