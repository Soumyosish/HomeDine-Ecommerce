data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_vpc" "homedine" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "homedine-vpc"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.homedine.id
  cidr_block              = "10.20.1.0/24"
  map_public_ip_on_launch = true

  tags = {
    Name = "homedine-public-subnet"
  }
}

resource "aws_internet_gateway" "homedine" {
  vpc_id = aws_vpc.homedine.id

  tags = {
    Name = "homedine-internet-gateway"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.homedine.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.homedine.id
  }

  tags = {
    Name = "homedine-public-routes"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "homedine" {
  name        = "homedine-demo"
  description = "Access rules for the HomeDine class demo"
  vpc_id      = aws_vpc.homedine.id

  ingress {
    description = "SSH from the project administrator"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  ingress {
    description = "Nagios web interface from the project administrator"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  ingress {
    description = "HomeDine frontend demo"
    from_port   = 4173
    to_port     = 4173
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HomeDine API demo"
    from_port   = 5000
    to_port     = 5000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "homedine-demo-security-group"
  }
}

resource "aws_key_pair" "homedine" {
  key_name   = "homedine-demo"
  public_key = file(pathexpand(var.ssh_public_key_path))
}

resource "aws_instance" "homedine" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.homedine.id]
  key_name                    = aws_key_pair.homedine.key_name
  associate_public_ip_address = true

  root_block_device {
    volume_size           = 12
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  # Keep a running instance on its current AMI when the latest-image lookup changes.
  lifecycle {
    ignore_changes = [ami]
  }

  tags = {
    Name = "homedine-demo-server"
  }
}

resource "aws_eip" "homedine" {
  domain = "vpc"

  tags = {
    Name = "homedine-demo-ip"
  }
}

resource "aws_eip_association" "homedine" {
  allocation_id = aws_eip.homedine.id
  instance_id   = aws_instance.homedine.id
}
