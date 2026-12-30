# Load this in Lab 05's default-deny agent, not the discovery capstone.
# The trailing slash limits access to the course/ key namespace.
key_prefix "course/" {
  policy = "write"
}
