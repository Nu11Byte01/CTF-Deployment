#!/bin/bash

# 1. יצירת משתמש ייעודי שאינו root בשם ctf [cite: 10]
# -m יוצר תיקיית בית, -s מגדיר את ה-shell ל-bash
sudo useradd -m -s /bin/bash ctf

# 2. הגדרת הרשאות sudo עבור המשתמש ctf [cite: 10]
# אנחנו מאפשרים לו להריץ את find כ-root ללא סיסמה [cite: 10]
# השורה הזו נכתבת לקובץ ייעודי בתוך /etc/sudoers.d/ כדי לשמור על סדר ומינימליזם [cite: 10]
echo "ctf ALL=(root) NOPASSWD: /usr/bin/find" | sudo tee /etc/sudoers.d/ctf

# 3. הגדרת הרשאות נכונות לקובץ ה-sudoers (חובה שיהיה 0440) [cite: 10]
sudo chmod 0440 /etc/sudoers.d/ctf

# 3.1 Set flag
echo "${flag}" > /root/flag.txt
sudo chmod 400 /root/flag.txt

# 4. שלב אימות (Verification) [cite: 10]
echo "--- Starting Verification ---"

# בדיקה שהכלל מופיע ברשימת ה-sudo של המשתמש
if sudo -l -U ctf | grep -q "/usr/bin/find"; then
    echo "[SUCCESS] Sudo rule for 'find' is correctly configured."
else
    echo "[ERROR] Sudo rule not found!"
    exit 1
fi

# וולידציה שהפקודה ניתנת להרצה (בדיקה ש-whoami מחזיר root)
RESULT=$(sudo -u ctf sudo /usr/bin/find . -exec whoami \; -quit)
if [ "$RESULT" == "root" ]; then
    echo "[SUCCESS] Vulnerability validated: 'find' can execute commands as root."
    echo "VULNERABILITY_ACTIVE" > /tmp/vuln_status.txt
else
    echo "[ERROR] Vulnerability validation failed!"
    echo "VULNERABILITY_FAILED" > /tmp/vuln_status.txt
    exit 1
fi

echo "--- Setup Complete ---"