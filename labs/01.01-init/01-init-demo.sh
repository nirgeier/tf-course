#!/bin/sh

# List the playground contents; this wrapper does not call terraform init itself.

# Create the playground folder
source $(git rev-parse --show-toplevel)/scripts/createPlaygroundFodler.sh

# View the output
tree -a .
