variable "region" {
  description = "AWS region to deploy in"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

# הסרנו את ami_id כי הוספנו חיפוש אוטומטי ב-main.tf לטובת ניידות

variable "key_name" {
  description = "The name of your AWS Key Pair (without .pem)"
  type        = string
  default     = "global2"
}