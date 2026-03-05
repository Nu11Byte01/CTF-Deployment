import os
import json
import subprocess
from flask import jsonify, Blueprint
from CTFd.utils.decorators import admins_only

# חובה: הגדרת האובייקט reachability לפני השימוש בו בדקורטורים
reachability = Blueprint('reachability', __name__)

@reachability.route('/admin/reachability/check', methods=['GET'])
@admins_only
def check_reachability():
    # נתיב לקובץ ה-JSON באותה תיקייה
    config_path = os.path.join(os.path.dirname(__file__), 'target_config.json')

    if not os.path.exists(config_path):
        return jsonify({"status": "error", "message": "Config file not found"}), 404

    try:
        with open(config_path, 'r') as f:
            config = json.load(f)
    except Exception as e:
        return jsonify({"status": "error", "message": f"Failed to read JSON: {str(e)}"}), 500

    target_ip = config.get('target_ip')
    target_flag = config.get('target_flag')
    vuln_status = config.get('vulnerability', 'Unknown')

    # בדיקת פינג מהירה
    ping_check = subprocess.run(['ping', '-c', '1', target_ip], capture_output=True, text=True)

    return jsonify({
        "Ping_status": "Online" if ping_check.returncode == 0 else "Offline",
        "target_ip": target_ip,
        "vulnerability_check": vuln_status,
        "flag_for_admin": target_flag
    })