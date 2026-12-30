# Resource-block excerpt: copy app.conf from the Terraform runner to a connected host.
provisioner "file" {
  source      = "./app.conf"
  destination = "/etc/app.conf"
}


