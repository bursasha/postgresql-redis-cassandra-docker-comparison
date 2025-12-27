#!/bin/bash

###

# Exit immediately if any command returns non-zero code
set -e

###

# Print a message indicating the stop of the server
echo -e "Stopping PostgreSQL server..."

# Stop and remove containers, networks, images, volumes, orphans
docker compose down --remove-orphans --rmi all --volumes

# Print a success message indicating full cleanup
echo -e "PostgreSQL server has been stopped and all resources were removed successfully!"
