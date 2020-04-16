sudo rm /tmp/combined_cert.pem

sudo docker stop $(docker ps -q --filter ancestor="letsencrypt/pebble" )
