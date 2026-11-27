variable "aws_region" {
  description = "AWS region where the demo server will be created."
  type        = string
  default     = "us-east-1"
}

variable "admin_cidr" {
  description = "Your public IP in CIDR form; only this address can use SSH and Nagios."
  type        = string

  validation {
    condition     = can(cidrhost(var.admin_cidr, 0))
    error_message = "Set admin_cidr to a valid CIDR, for example 203.0.113.10/32."
  }
}

variable "ssh_public_key_path" {
  description = "Path to the public half of the SSH key used to access the EC2 instance."
  type        = string
  default     = "~/.ssh/homedine.pub"
}

variable "instance_type" {
  description = "EC2 instance type for the student demo."
  type        = string
  default     = "t3.micro"
}
