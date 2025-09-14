#!usr/bin/bash
sudo apt install docker.io -y
sudo systemctl enable docker
sudo systemctl start docker
sudo docker pull bedangshia/devops_frontend:latest
sudo docker run -e VITE_BASE_URL=http://$1 -p 80:3000 bedangshia/devops_frontend:latest
