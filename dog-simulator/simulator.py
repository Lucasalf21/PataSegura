import json
import time
import ssl
import pandas as pd
import paho.mqtt.client as mqtt
from datetime import datetime

# =========================
# Load config
# =========================
with open("appsettings.json") as f:
    config = json.load(f)

aws = config["AWSIoT"]
sim = config["Simulation"]

# =========================
# MQTT Setup
# =========================

client = mqtt.Client(client_id=aws["ClientId"], protocol=mqtt.MQTTv311)

client.tls_set(
    ca_certs=aws["RootCAPath"],
    certfile=aws["CertificatePath"],
    keyfile=aws["PrivateKeyPath"]
)
client.connect(aws["Endpoint"], aws["Port"])

client.loop_start()

# =========================
# Load Excel
# =========================
df = pd.read_excel(sim["ExcelFile"])

# =========================
# Extract dog IDs dynamically
# =========================
columns = df.columns.tolist()

dog_ids = sorted(set(col.split("_")[1] for col in columns if col.startswith("DOG_")))

# =========================
# Simulation loop
# =========================
print("🚀 Simulator started...\n")

for index, row in df.iterrows():

    timestamp = row["Timestamp"]

    for dog in dog_ids:
        prefix = f"DOG_{dog}"

        payload = {
            "timestamp": str(timestamp),
            "dogId": prefix,
            "latitude": row[f"{prefix}_Latitude"],
            "longitude": row[f"{prefix}_Longitude"],
            "heartRate": int(row[f"{prefix}_HeartRate"]),
            "temperature": float(row[f"{prefix}_Temperature"]),
            "activity": row[f"{prefix}_Activity"]
        }

        topic = f"/dogs/{prefix}/telemetry"

        client.publish(topic, json.dumps(payload))

        print(f"Sent → {topic} | {payload}")

    # Wait real time (5 minutes)
    time.sleep(sim["IntervalSeconds"])

print("✅ Simulation finished")