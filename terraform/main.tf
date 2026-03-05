provider "aws" {
  region = var.region
}

# --- חיפוש AMI אוטומטי לניידות מלאה ---
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical (מפתחת Ubuntu)

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

# תשתית רשת בסיסית
resource "aws_vpc" "ctf_vpc" {
  cidr_block = "10.0.0.0/16"
  tags       = { Name = "ctf-vpc" }
}

resource "aws_subnet" "ctf_subnet" {
  vpc_id                  = aws_vpc.ctf_vpc.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.ctf_vpc.id
}

resource "aws_route_table" "rt" {
  vpc_id = aws_vpc.ctf_vpc.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
}

resource "aws_route_table_association" "a" {
  subnet_id      = aws_subnet.ctf_subnet.id
  route_table_id = aws_route_table.rt.id
}

# יצירת מחרוזת אקראית שתשמש כדגל
resource "random_string" "ctf_flag" {
  length  = 16
  special = false
}

# קבוצת אבטחה המאפשרת SSH, HTTP ו-Ping
resource "aws_security_group" "ctf_sg" {
  name        = "ctf_sg"
  description = "Allow SSH and CTFd traffic"
  vpc_id      = aws_vpc.ctf_vpc.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# שרת ה-Ubuntu הפגיע
resource "aws_instance" "vulnerable_node" {
  ami           = data.aws_ami.ubuntu.id # שימוש ב-AMI הדינמי שמצאנו
  instance_type = "t3.micro"
  key_name      = var.key_name

  subnet_id              = aws_subnet.ctf_subnet.id
  vpc_security_group_ids = [aws_security_group.ctf_sg.id]

  # --- סקריפט הקמת המכונה והגדרת החולשה ---
  user_data = <<-EOT
    #!/bin/bash

    # 1. יצירת משתמש האתגר
    sudo useradd -m -s /bin/bash ctf

    # 2. הגדרת חולשת ה-Privilege Escalation (sudo find)
    echo "ctf ALL=(root) NOPASSWD: /usr/bin/find" | sudo tee /etc/sudoers.d/ctf
    sudo chmod 0440 /etc/sudoers.d/ctf

    # 3. הגדרת הדגל שהתקבל מ-Terraform
    echo "CTF{${random_string.ctf_flag.result}}" > /root/flag.txt
    sudo chmod 400 /root/flag.txt

    # 4. וולידציה פנימית של החולשה וכתיבת סטטוס עבור ג'נקינס
    RESULT=$(sudo -u ctf sudo /usr/bin/find . -exec whoami \; -quit)
    if [ "$RESULT" == "root" ]; then
        echo "VULNERABILITY_ACTIVE" > /tmp/vuln_status.txt
    else
        echo "VULNERABILITY_FAILED" > /tmp/vuln_status.txt
    fi
  EOT

  tags = { Name = "Vulnerable-Target" }
}

# --- הגדרת פלטים (Outputs) לשימוש ב-Jenkins ---
output "vulnerable_instance_public_ip" {
  value = aws_instance.vulnerable_node.public_ip
}

output "generated_flag" {
  value = "CTF{${random_string.ctf_flag.result}}"
}