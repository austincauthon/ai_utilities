terraform {
  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = "~> 2.0"
    }
  }
}

variable "do_token" {
  description = "DigitalOcean API Token"
  type        = string
  sensitive   = true 
}

variable "ssh_fingerprint" { 
  description = "SSH Fingerprint"
  type        = string
  sensitive   = true
}
provider "digitalocean" {
  token = var.do_token
}



# Create a Droplet from scratch (run first time)
# resource "digitalocean_droplet" "openclaw_vm" {
#  image = "openclaw"
#  name   = "openclaw-active"
#  region = "nyc3"
#  size   = "s-2vcpu-4gb" 
#  ssh_keys = [
#    var.ssh_fingerprint
#  ]
# }

data "digitalocean_droplet_snapshot" "openclaw_snapshot" {
  name_regex  = "openclaw-auto" 
  region      = "nyc3"           
  most_recent = true
}

# Create a Droplet from that snapshot ( run second time and after)
  resource "digitalocean_droplet" "openclaw_vm" {
  image  = data.digitalocean_droplet_snapshot.openclaw_snapshot.id
  name   = "openclaw-active"
  region = "nyc3"
  size   = "s-2vcpu-4gb" 
  ssh_keys = [
    var.ssh_fingerprint
  ]
}


# IP address will be different because you are recreating resource, so 
# you need to know where to go. 
output "droplet_ip" {
  value = try(digitalocean_droplet.openclaw_vm.ipv4_address, "droplet offline")
}