# Values that differ per person. Set them in terraform.tfvars (not in Git); see terraform.tfvars.example.

variable "my_ip" {
  description = "Your laptop's public IP, the only address allowed to SSH in. Find it: curl https://checkip.amazonaws.com"
  type        = string
}

variable "key_name" {
  description = "The EC2 key pair for SSH. Made by hand and shared with the docker branch's server, so not managed here."
  type        = string
  default     = "inventory-app"
}
