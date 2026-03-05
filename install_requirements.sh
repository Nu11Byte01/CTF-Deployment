#!/bin/bash

# פונקציה לבדיקת התקנה של כלי
check_and_install() {
    COMMAND=$1
    INSTALL_CMD=$2
    if ! command -v $COMMAND &> /dev/null; then
        echo "[INFO] $COMMAND not found. Installing..."
        eval $INSTALL_CMD
    else
        echo "[OK] $COMMAND is already installed."
    fi
}

echo "--- Starting Requirements Installation ---"

# 1. התקנת Terraform (עבור ניהול התשתית)
check_and_install "terraform" "
    sudo apt-get update && sudo apt-get install -y gnupg software-properties-common
    wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg
    echo \"deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com \$(lsb_release -cs) main\" | sudo tee /etc/apt/sources.list.d/hashicorp.list
    sudo apt-get update && sudo apt-get install terraform
"

# 2. התקנת Docker (עבור הרצת ה-CTFd) [cite: 41, 43]
check_and_install "docker" "sudo apt-get update && sudo apt-get install -y docker.io docker-compose"

# 3. התקנת AWS CLI (כדי ש-Terraform יוכל לדבר עם הענן)
check_and_install "aws" "sudo apt-get update && sudo apt-get install -y awscli"

# 4. התקנת Python ודרישות עבור הפלאגין [cite: 46, 77]
sudo apt-get install -y python3 python3-pip
if [ -f "requirements.txt" ]; then
    pip3 install -r requirements.txt
fi
