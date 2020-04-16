cd /tmp
sudo rm combined_cert.pem

sudo docker stop $(docker ps -q --filter ancestor="letsencrypt/pebble" )
