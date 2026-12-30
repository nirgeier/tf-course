# Name the file and its content from terraform.workspace, independently of the env variable.
resource "local_file" "demo1" {

  content  = "${terraform.workspace}-workspace"
  filename = "${path.cwd}/${terraform.workspace}.txt"

}
