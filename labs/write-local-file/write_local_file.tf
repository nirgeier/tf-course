# Write a greeting to a local path; the variable default is an intentional expression exercise.
# Set the local file name
variable "file_name" {
  type = string

  ###
  ### Will this line work?
  ### Chat GPT answer :-)
  ###
  default = "${path.module}/my_file.txt"
}

resource "local_file" "example" {
  content  = "Hello, World!"
  filename = var.file_name
}
