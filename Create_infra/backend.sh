#!/usr/bin/bash
sudo apt install docker.io -y
sudo systemctl enable docker
sudo systemctl start docker
sudo docker pull bedangshia/devops_backend:latest
sudo docker run -p 5000:5000 bedangshia/devops_backend:latest
