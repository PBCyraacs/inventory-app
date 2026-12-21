# Printed after `terraform apply`, and any time with `terraform output`.

output "app_url" {
  value = "http://${aws_eip.app.public_ip}"
}

output "ssh" {
  value = "ssh -i ~/.ssh/${var.key_name}.pem ubuntu@${aws_eip.app.public_ip}"
}

output "instance_id" {
  value = aws_instance.app.id
}
