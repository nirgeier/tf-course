# Render a loop template; the example's empty argument map does not supply the required ids input.
resource "local_file" "template-demo" {
  content  = templatefile("template.tftpl", {})
  filename = "${path.module}/output.txt"
}
