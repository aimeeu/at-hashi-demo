data "aws_ami" "ubuntu" {
  filter {
    name   = "name"
    values = ["hc-base-ubuntu-2404-amd64-*"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }  
  filter {
    name   = "state"
    values = ["available"]
  }

  owners      = ["888995627335"] # ami-prod account
  most_recent = true

}
