sudo docker pull letsencrypt/pebble

sudo docker run --name pebble -d -e "PEBBLE_VA_NOSLEEP=1" -p 5002:5002 -p 14000:14000 -p 15000:15000 -p 8055:8055 letsencrypt/pebble

sudo docker logs pebble
