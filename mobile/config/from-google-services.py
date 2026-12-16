"""Turns Firebase's google-services.json into the one config file the three apps are built with.

usage: python mobile/config/from-google-services.py <google-services.json> <out.json> [api_url]
Values already in <out.json> that Firebase does not provide (API_URL, map keys) are kept.
"""
import json
import pathlib
import sys

src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
data = json.loads(src.read_text(encoding="utf-8"))
config = json.loads(out.read_text(encoding="utf-8")) if out.exists() else {}

config["FIREBASE_PROJECT_ID"] = data["project_info"]["project_id"]
config["FIREBASE_SENDER_ID"] = data["project_info"]["project_number"]

found, web_ids, unsigned = {}, set(), []
for client in data["client"]:
    package = client["client_info"]["android_client_info"]["package_name"]
    if not package.startswith("ly.rabbish.rabbish_"):
        continue
    app = package.rsplit("_", 1)[1].upper()
    found[app] = client["client_info"]["mobilesdk_app_id"]
    config[f"FIREBASE_ANDROID_APP_ID_{app}"] = found[app]
    config["FIREBASE_API_KEY"] = client["api_key"][0]["current_key"]
    web_ids |= {o["client_id"] for o in client.get("oauth_client", []) if o["client_type"] == 3}
    if not any(o["client_type"] == 1 for o in client.get("oauth_client", [])):
        unsigned.append(app)

missing = {"CUSTOMER", "STORE", "DRIVER"} - found.keys()
if missing:
    sys.exit(f"Apps not registered in this Firebase project: {sorted(missing)}")
if len(web_ids) != 1:
    sys.exit("No single web client ID: enable Google sign-in in Firebase, then download the file again.")
if unsigned:
    sys.exit(f"No SHA-1 fingerprint for: {unsigned}. Add it in Firebase, then download the file again.")

config["GOOGLE_SERVER_CLIENT_ID"] = web_ids.pop()
if len(sys.argv) > 3:
    config["API_URL"] = sys.argv[3]
out.write_text(json.dumps(config, indent=2) + "\n", encoding="utf-8")
print("OK:", ", ".join(sorted(config)))
