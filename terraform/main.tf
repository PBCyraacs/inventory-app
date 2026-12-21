# The no-Docker AWS setup: one EC2 server running the app as a systemd service,
# its firewall, fixed address, database password and IAM role.
# terraform plan = show what would change   apply = make it so   destroy = delete all of it

# The newest Ubuntu 24.04 image, looked up from the list Canonical publishes in AWS.
data "aws_ssm_parameter" "ubuntu" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

# --- Database password: random, kept in Parameter Store ---

resource "random_password" "db" {
  length  = 32
  special = false # letters and numbers only, so it is safe inside SQL and the connection string
}

resource "aws_ssm_parameter" "db_password" {
  name        = "/inventory-app/db-password"
  description = "Postgres password for the inventory app on the no-Docker EC2 server"
  type        = "SecureString"
  value       = random_password.db.result
}

# --- IAM role: the server's badge, which can read only that one parameter ---

resource "aws_iam_role" "server" {
  name        = "inventory-app-nondocker-ec2"
  description = "Lets the inventory-app no-Docker EC2 server read its database password"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = "ec2.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
}

resource "aws_iam_role_policy" "read_db_password" {
  name = "read-db-password"
  role = aws_iam_role.server.id
  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Action = "ssm:GetParameter", Resource = aws_ssm_parameter.db_password.arn }]
  })
}

resource "aws_iam_instance_profile" "server" {
  name = "inventory-app-nondocker-ec2"
  role = aws_iam_role.server.name
}

# --- Firewall: web from anywhere, SSH only from your IP ---

resource "aws_security_group" "web" {
  name        = "inventory-app-nondocker-web"
  description = "inventory-app no-Docker server: HTTP from anywhere, SSH from one IP"
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.web.id
  description       = "HTTP from anywhere"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id = aws_security_group.web.id
  description       = "SSH from my laptop"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "${var.my_ip}/32"
}

resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.web.id
  description       = "Everything out (packages, GitHub, AWS APIs)"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# --- The server ---

resource "aws_instance" "app" {
  ami                    = data.aws_ssm_parameter.ubuntu.value
  instance_type          = "t3.micro"
  key_name               = var.key_name
  vpc_security_group_ids = [aws_security_group.web.id]
  iam_instance_profile   = aws_iam_instance_profile.server.name
  user_data              = file("${path.module}/../aws/ec2-user-data.sh") # first-boot setup

  metadata_options {
    http_tokens = "required" # IMDSv2 only: the safer way for the server to ask "who am I?"
  }

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
    encrypted   = true
    tags        = { Name = "inventory-app-nondocker-disk" }
  }

  tags = { Name = "inventory-app-nondocker" }

  # The first-boot script reads the password, so it must exist before the server starts.
  depends_on = [aws_iam_role_policy.read_db_password]

  lifecycle {
    # A newer Ubuntu image next month should not replace a working server.
    ignore_changes = [ami]
  }
}

# --- Fixed public address ---

resource "aws_eip" "app" {
  domain   = "vpc"
  instance = aws_instance.app.id
  tags     = { Name = "inventory-app-nondocker-ip" }
}
