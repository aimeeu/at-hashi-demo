# Generate a new SSH key pair for AWS
resource "tls_private_key" "ssh_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Create AWS key pair using the generated public key
resource "aws_key_pair" "key" {
  key_name   = "${var.first_name}-hashi-key"
  public_key = tls_private_key.ssh_key.public_key_openssh
}

# Store the private key in the Ansible playbook directory
resource "local_file" "private_key" {
  content         = tls_private_key.ssh_key.private_key_pem
  filename        = "../ansible_ssh_key.pem"
  file_permission = "0600"
}

# Store the public key in the Ansible playbook directory
resource "local_file" "public_key" {
  content         = tls_private_key.ssh_key.public_key_openssh
  filename        = "../ansible_ssh_key.pub"
  file_permission = "0644"
}

resource "aws_instance" "servers" {
  ami           = local.instance_ami
  instance_type = var.instance_type
  key_name      = aws_key_pair.key.key_name
  count         = var.server_count

  tags = {
    Name = "${var.first_name}-${var.server_name_prefix}${format("%02d", count.index + 1)}"
  }

  provisioner "remote-exec" {
    inline = [
      "sudo adduser --disabled-password --gecos '' ${var.hcedu_user}",
      "sudo mkdir -p /home/${var.hcedu_user}/.ssh",
      "sudo touch /home/${var.hcedu_user}/.ssh/authorized_keys",
      "sudo echo '${tls_private_key.ssh_key.public_key_openssh}' > authorized_keys",
      "sudo mv authorized_keys /home/${var.hcedu_user}/.ssh",
      "sudo chown -R ${var.hcedu_user}:${var.hcedu_user} /home/${var.hcedu_user}/.ssh",
      "sudo chmod 700 /home/${var.hcedu_user}/.ssh",
      "sudo chmod 600 /home/${var.hcedu_user}/.ssh/authorized_keys",
      "sudo usermod -aG sudo ${var.hcedu_user}",
      "sudo echo '${var.hcedu_user} ALL=(ALL) NOPASSWD:ALL' | sudo tee -a /etc/sudoers.d/90-cloud-init-users",
      "sudo hostnamectl set-hostname ${self.tags.Name}"
    ]

    connection {
      type        = "ssh"
      host        = self.public_ip
      user        = "ubuntu"
      private_key = tls_private_key.ssh_key.private_key_pem
    }
  }

}

resource "aws_instance" "clients" {
  ami           = local.instance_ami
  instance_type = var.instance_type
  key_name      = aws_key_pair.key.key_name
  count         = var.client_count

  tags = {
    Name = "${var.first_name}-${var.client_name_prefix}${format("%02d", count.index + 1)}"
  }

  provisioner "remote-exec" {
    inline = [
      "sudo adduser --disabled-password --gecos '' ${var.hcedu_user}",
      "sudo mkdir -p /home/${var.hcedu_user}/.ssh",
      "sudo touch /home/${var.hcedu_user}/.ssh/authorized_keys",
      "sudo echo '${tls_private_key.ssh_key.public_key_openssh}' > authorized_keys",
      "sudo mv authorized_keys /home/${var.hcedu_user}/.ssh",
      "sudo chown -R ${var.hcedu_user}:${var.hcedu_user} /home/${var.hcedu_user}/.ssh",
      "sudo chmod 700 /home/${var.hcedu_user}/.ssh",
      "sudo chmod 600 /home/${var.hcedu_user}/.ssh/authorized_keys",
      "sudo usermod -aG sudo ${var.hcedu_user}",
      "sudo echo '${var.hcedu_user} ALL=(ALL) NOPASSWD:ALL' | sudo tee -a /etc/sudoers.d/90-cloud-init-users",
      "sudo hostnamectl set-hostname ${self.tags.Name}"
    ]

    connection {
      type        = "ssh"
      host        = self.public_ip
      user        = "ubuntu"
      private_key = tls_private_key.ssh_key.private_key_pem
    }
  }

}
resource "local_file" "ansible_inventory" {
  content = templatefile("inventory.tmpl",
    {
      servers = tomap({
        for instance in aws_instance.servers :
        instance.tags.Name => instance.public_ip
      })
      clients = tomap({
        for instance in aws_instance.clients :
        instance.tags.Name => instance.public_ip
      })
    }
  )
  filename = "../inventory"
}
