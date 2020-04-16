cd /tmp
rm combined_cert.pem

docker stop $(docker ps -q --filter ancestor="letsencrypt/pebble" )
